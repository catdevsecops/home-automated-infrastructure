# Terraform - Infraestrutura como Código

Este diretório contém toda a configuração de infraestrutura como código (IaC) para o projeto, organizado em três grandes áreas de provisionamento.

## 📁 Estrutura

### `/bootstrap` - Provisionamento Inicial e Cluster Kubernetes

Responsável pela implantação inicial da infraestrutura e manutenção contínua do cluster Kubernetes.

#### `/bootstrap/cluster`

Configuração do **Talos Linux** (sistema operacional imutável) para o cluster Kubernetes rodando em 4 Raspberry Pi 4B:

- **Cluster:** `skynet`
- **Nós de controle:** `athos`, `porthos`, `aramis` (3 nós)
- **Nós de trabalho:** `dartagnan` (1 nó)
- **Geração de imagens:** Factory Schematic do Talos com extensões customizadas (ECR credential provider)
- **Arquitetura:** ARM64 otimizada para Raspberry Pi Generic

#### `/bootstrap/machines`

Provisionamento e configuração das máquinas físicas:

- Definição de nós (control plane e workers)
- Configurações de rede e endereços IP
- Variáveis e saídas (outputs) do estado das máquinas

#### `/bootstrap/state`

Gerenciamento do estado do Terraform em modo remoto:

- **Backend:** S3 na AWS (altamente disponível e seguro)
- **Versionamento:** Habilitado para controle de histórico
- **Criptografia:** KMS da AWS para proteção em repouso

#### `/bootstrap/argocd`

Deploy e configuração do **ArgoCD** no cluster:

- Sincronização automática de manifestos Kubernetes
- Gerenciamento de aplicações via GitOps
- Integração com o repositório Git
- Login SSO via OIDC: `configs.cm."oidc.config"` aponta para o App Client Cognito (`terraform/us-east-2/cognito-auth`), federado com Google Workspace. `clientID`/`clientSecret` são lidos do próprio `argocd-secret` (via a sintaxe `$key` do argo-helm, sem prefixo de nome — o `ExternalSecret` da stack `ssm/argocd` faz merge dessas chaves no secret que o Helm já gerencia); `issuer` é lido como valor literal via `data.terraform_remote_state` porque o Dex resolve esse campo sozinho via HTTP, sem passar pela indireção de secret

#### `/bootstrap/argocd-applicationset`

Configuração de **ApplicationSets** para o ArgoCD:

- Deploy automático de múltiplas aplicações
- Roteamento de aplicações por namespace
- Sincronização em tempo real com o repositório

### `/global` - Recursos Globais

Recursos provisionados globalmente via **Cloudflare**.

#### `/global/roles`

Definição de roles (papéis) e controle de acesso:

- Roles para diferentes níveis de acesso
- Políticas de permissão

#### `/global/service-account`

Contas de serviço para integração com sistemas externos:

- Credenciais para acesso programático
- Políticas de segurança e permissões

### `/us-east-1` - Recursos na AWS (Região N. Virginia)

#### `/us-east-1/acm-cognito-auth`

Certificado ACM para `auth.cavaleiro.in`, usado pelo domínio customizado do Cognito Hosted UI:

- O Cognito Hosted UI exige que o certificado do domínio customizado exista em `us-east-1`, independente da região onde o User Pool foi criado
- Output `certificate_arn` é consumido pela stack `us-east-2/cognito-auth` via `terraform_remote_state`

### `/us-east-2` - Recursos na AWS (Região Ohio)

Recursos provisionados na região `us-east-2` da AWS para suporte à infraestrutura.

#### `/us-east-2/cognito-auth`

**Amazon Cognito User Pool** (`skynet-corp-auth`) que faz a ponte entre o SAML do Google Workspace e OIDC genérico:

- `aws_cognito_identity_provider` federa com o Google Workspace via metadata SAML (armazenado em SSM pela stack `ssm/cognito-google-saml`)
- Hosted UI em domínio customizado `auth.cavaleiro.in` (certificado da stack `us-east-1/acm-cognito-auth`)
- Um `aws_cognito_user_pool_client` por aplicação consumidora: `hermes`, `argocd`, `grafana`, `prometheus` (usado pelo `oauth2-proxy` em frente ao Prometheus) — cada um com seu próprio par client id/secret e callback/logout URLs
- Outputs expõem `oidc_issuer` (comum a todos, não sensível) e `<app>_client_id`/`<app>_client_secret` (sensível) por client

**Padrão para adicionar uma nova aplicação ao SSO:**
1. Novo `aws_cognito_user_pool_client` aqui, com `generate_secret = true` e `supported_identity_providers = [aws_cognito_identity_provider.google_workspace.provider_name]`
2. Novas variáveis `<app>_callback_urls`/`<app>_logout_urls` e outputs `<app>_client_id`/`<app>_client_secret`
3. Nova stack em `us-east-2/ssm/<app>` (ver abaixo) para levar o client id/secret até o cluster

#### `/us-east-2/ssm`

**AWS Systems Manager Parameter Store** para gerenciamento de segredos — uma subpasta/stack por aplicação (ex.: `ssm/hermes`, `ssm/argocd`, `ssm/grafana`, `ssm/prometheus-oauth2-proxy`, `ssm/traefik`, `ssm/cloudflared`, `ssm/home-assistant`, `ssm/arc-systems-arc-runner-set`, `ssm/cognito-google-saml`):

- Cada stack cria um `aws_ssm_parameter` do tipo `SecureString` (geralmente um único parâmetro JSON com várias chaves) com valor placeholder (`"secure"`) e `lifecycle.ignore_changes = [value]`, para que o Terraform nunca sobrescreva o valor real preenchido manualmente após o apply
- Cada stack também declara o `kubernetes_manifest` do `ExternalSecret` (ou deixa isso para o chart Helm da aplicação, dependendo se o chart já expõe esse hook) que sincroniza o parâmetro para dentro do cluster
- Exceção: `ssm/prometheus-oauth2-proxy` gera o `cookie_secret` sozinho via `random_password`, já que esse valor não vem do Cognito — só `oidc_client_id`/`oidc_client_secret` precisam de preenchimento manual
- Criptografia com KMS, versionamento automático e auditoria de acesso via CloudTrail

#### `/us-east-2/secret-store-ssm`

Integração entre **External Secrets Operator** (Kubernetes) e AWS SSM:

- Sincronização automática de segredos para o cluster
- Atualização em tempo real quando segredos mudam
- Sem armazenamento de credenciais no Git

## 🚀 Como Usar

### Pré-requisitos

- Terraform >= 1.0
- Acesso à AWS (credenciais configuradas)
- Acesso ao Cloudflare (API token)
- Talos CLI (para gerenciamento do sistema operacional)
- kubectl configurado para o cluster `skynet`

### Estrutura de Execução

O Terrateam automatiza a execução de planos e aplicação de mudanças via GitHub:

1. **Criar um Pull Request** com mudanças no Terraform
2. **Terrateam executa** `terrateam plan` automaticamente
3. **Revisar** o plano nos comentários da PR
4. **Merge** aprova a aplicação
5. **Terrateam executa** `terrateam apply` automaticamente

### 🔧 Bootstrap Detalhado

O processo de inicialização da infraestrutura deve ser realizado na seguinte ordem:

#### 1️⃣ `bootstrap/state` - Criar Persistência do Estado

**Objetivo:** Estabelecer o backend remoto em S3 para armazenar o estado do Terraform de forma segura e distribuída.

**O que configura:**
- Bucket S3 para armazenamento do estado
- Criptografia KMS em repouso
- Versionamento do estado para auditoria
- Lock table no DynamoDB para evitar conflitos
- Acesso controlado via IAM policies

**Execução:**
```bash
cd terraform/bootstrap/state
terraform init
terraform plan
terraform apply
```

**Resultado esperado:** Backend S3 pronto para armazenar estado dos próximos passos.

---

#### 2️⃣ `bootstrap/cluster` - Otimizar Talos e Criar Referências

**Objetivo:** Configurar o Talos Linux como cluster Kubernetes e gerar referências para os nós que serão customizados.

**O que configura:**
- Factory Schematic do Talos Linux (geração de imagem customizada)
- Extensões Talos (ECR credential provider para Raspberry Pi)
- Certificados de cluster e kubeconfig
- Endpoint do cluster (`skynet.cavaleiro.in:6443`)
- Configuração de control plane e workers
- Overlays do Talos para otimizações de hardware (ARM64)

**Execução:**
```bash
cd terraform/bootstrap/cluster
terraform init -backend-config="bucket=<seu-bucket>" -backend-config="region=us-east-2"
terraform plan
terraform apply
```

**Resultado esperado:** Imagens Talos otimizadas geradas, certificados e kubeconfig criados para referência dos nós.

---

#### 3️⃣ `bootstrap/machines` - Controle da Imagem e Init-Data

**Objetivo:** Provisionar as máquinas físicas com a imagem Talos e configurar dados de inicialização (init-data) para boot correto.

**O que configura:**
- Download e cópia da imagem Talos para cada Raspberry Pi
- Init-data (configuração YAML do Talos) para cada nó:
  - Dados de control plane (`athos`, `porthos`, `aramis`)
  - Dados de worker (`dartagnan`)
- Regras de boot e rede (hostname, IP, gateway, DNS)
- Certificados de máquina para TLS
- Configuração de armazenamento em disco

**Variáveis críticas em `terraform.tfvars`:**
```hcl
cluster_name       = "skynet"
cluster_endpoint   = "https://skynet.cavaleiro.in:6443"
controlplane_nodes = { "athos" : "10.10.15.9", "porthos" : "10.10.15.10", "aramis" : "10.10.15.11" }
worker_nodes       = { "dartagnan" : "10.10.15.12" }
```

**Execução:**
```bash
cd terraform/bootstrap/machines
terraform init
terraform plan
terraform apply
```

**Resultado esperado:** Init-data gerado para cada nó, pronto para boot. Máquinas iniciarão com Talos e aderirião ao cluster automaticamente.

---

#### 4️⃣ `bootstrap/argocd` - Provisionar ArgoCD para GitOps

**Objetivo:** Implantar ArgoCD no cluster Kubernetes para gerenciar aplicações via GitOps.

**O que configura:**
- Deployment do ArgoCD no namespace `argocd`
- Credenciais de acesso ao repositório Git
- Configuração de sincronização automática
- TLS/HTTPS para interface web
- RBAC para controle de acesso

**Dependências:**
- Cluster Kubernetes deve estar ativo e acessível
- kubeconfig configurado e válido
- Acesso ao repositório Git (SSH key ou token)

**Execução:**
```bash
cd terraform/bootstrap/argocd
terraform init
terraform plan
terraform apply
```

**Resultado esperado:** ArgoCD implantado e pronto para gerenciar aplicações. Interface web acessível em `https://argocd.skynet.cavaleiro.in`.

---

#### 5️⃣ `bootstrap/argocd-applicationset` - Sincronização com `/k8s`

**Objetivo:** Criar ApplicationSet no ArgoCD para sincronizar automaticamente todos os manifests em `/k8s/`.

**O que configura:**
- Objeto `ApplicationSet` que monitora o repositório
- Roteamento automático de aplicações por namespace
- Sincronização em tempo real
- Políticas de atualização automática
- Monitoramento de saúde das aplicações

**Estrutura de leitura:**
ArgoCD lerá automaticamente as pastas dentro de `/k8s/`:
```
k8s/
├── home-assistant/
├── hermes/
├── traefik/
├── prometheus/           # kube-prometheus-stack + oauth2-proxy
├── external-secrets/
├── postgres/
├── default/              # IngressRoutes/Middlewares
├── cloudflare/
├── arc-systems/
├── kube-system/
└── ... (outras aplicações)
```

**Execução:**
```bash
cd terraform/bootstrap/argocd-applicationset
terraform init
terraform plan
terraform apply
```

**Resultado esperado:** ApplicationSet criado no ArgoCD. Todas as aplicações em `/k8s/` serão sincronizadas automaticamente no cluster conforme mudanças no repositório.

---

### 📋 Ordem Completa de Execução

```
1. bootstrap/state                    (backend S3)
   ↓
2. bootstrap/cluster                  (Talos + Kubernetes)
   ↓
3. bootstrap/machines                 (init-data + boot)
   ↓
4. bootstrap/argocd                   (GitOps engine)
   ↓
5. bootstrap/argocd-applicationset    (auto-sync com /k8s/)
   ↓
✅ Infraestrutura pronta para deploy de aplicações
```

**⚠️ IMPORTANTE:** Respeite esta ordem. Cada passo depende dos anteriores.

### Executar Localmente (Desenvolvimento)

```bash
# Navegar para o diretório desejado
cd terraform/bootstrap/cluster

# Inicializar Terraform (baixa providers e configura backend)
terraform init

# Validar configuração
terraform validate

# Ver plano de execução
terraform plan

# Aplicar mudanças (requer aprovação)
terraform apply
```

### Variáveis Importantes

- `cluster_name`: Nome do cluster Kubernetes (`skynet`)
- `cluster_endpoint`: URL do cluster (`https://skynet.cavaleiro.in:6443`)
- `talos_version`: Versão do Talos Linux (ex: `v1.12.6`)
- `controlplane_nodes`: Mapa de nós de controle com IPs
- `worker_nodes`: Mapa de nós de trabalho com IPs

### Backend Remoto (S3)

O estado do Terraform é armazenado em S3 para:

- ✅ Evitar sincronização de estado local
- ✅ Segurança com criptografia KMS
- ✅ Auditoria de mudanças via CloudTrail
- ✅ Lock distribuído para evitar conflitos

**IMPORTANTE:** Nunca commit arquivos `terraform.tfstate` no repositório.

## 🔐 Segurança

### Credenciais e Segredos

- Todos os segredos devem ser armazenados em **AWS SSM Parameter Store**
- Sincronizados para o Kubernetes via **External Secrets Operator**
- Nunca armazene credenciais em variáveis `.tfvars` ou no Git
- Outputs sensíveis do Terraform (client secrets do Cognito, etc.) não fluem automaticamente para o SSM — são copiados manualmente após o `apply` da stack que os gera (`terraform output -raw <nome>` + `aws ssm put-parameter --overwrite`), já que o próprio `ignore_changes` da stack `ssm/<app>` impede que um plan futuro os sobrescreva

### Princípio do Menor Privilégio

- IAM roles restritas ao mínimo necessário
- Separação de responsabilidades por conta AWS
- Acesso auditado via CloudTrail

### Criptografia

- Estado do Terraform: criptografado em repouso (KMS)
- Segredos em SSM: criptografados (KMS)
- Comunicação: HTTPS/TLS

## 📚 Documentação Relacionada

- [Talos Linux Documentation](https://www.talos.dev/)
- [ArgoCD Documentation](https://argo-cd.readthedocs.io/)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest)
- [Terraform Kubernetes Provider](https://registry.terraform.io/providers/hashicorp/kubernetes/latest)

## ⚠️ Cuidados

- **Backup:** Sempre faça backup do estado antes de atualizações maiores
- **Testing:** Valide mudanças em ambiente de desenvolvimento primeiro
- **Approval:** Todas as mudanças em `us-east-2` e `bootstrap` requerem code review
- **Documentação:** Documente mudanças complexas nos commits e PRs
