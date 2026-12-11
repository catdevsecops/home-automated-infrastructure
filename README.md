# Home Automated Infrastructure

Uma infraestrutura de código aberto que automatiza completamente o controle de uma casa residencial usando GitOps, Kubernetes em edge computing e home automation.

![datacenter](./datacenter.jpg)

## 📁 Estrutura de Pastas

```
home-automated-infrastructure/
├── k8s/                          # Manifests Kubernetes (GitOps - ArgoCD)
│   ├── home-assistant/           # Central de automação residencial
│   ├── hermes/                   # Agente de automação (Claude Code) self-hosted
│   ├── traefik/                  # Ingress controller e balanceador de rotas
│   ├── prometheus/               # kube-prometheus-stack (Prometheus + Grafana) e oauth2-proxy
│   ├── external-secrets/         # Integração com AWS SSM
│   ├── postgres/                 # Operador de banco de dados relacional
│   ├── default/                  # IngressRoutes e Middlewares genéricos do Traefik
│   ├── cloudflare/               # Cloudflare Tunnel
│   ├── arc-systems/              # GitHub Actions Runners self-hosted (ARC)
│   └── kube-system/              # cert-manager, local-storage, metrics-server
│
├── terraform/                    # Infraestrutura como Código
│   ├── bootstrap/                # Provisionamento inicial do cluster
│   │   ├── state/                # Backend S3 para estado do Terraform
│   │   ├── cluster/              # Configuração do Talos Linux
│   │   ├── machines/             # Init-data e boot das máquinas
│   │   ├── argocd/               # Deploy do ArgoCD (inclui login SSO via OIDC)
│   │   └── argocd-applicationset/# Sincronização automática com /k8s/
│   ├── global/                   # Recursos globais (Cloudflare)
│   │   ├── roles/                # Definição de roles de acesso
│   │   └── service-account/      # Contas de serviço
│   ├── us-east-1/                # Recursos na AWS (N. Virginia)
│   │   └── acm-cognito-auth/     # Certificado ACM para o domínio do Cognito Hosted UI
│   └── us-east-2/                # Recursos na AWS (Ohio)
│       ├── cognito-auth/         # User Pool Cognito, federação SAML com Google Workspace
│       ├── secret-store-ssm/     # ClusterSecretStore (External Secrets ⇄ AWS SSM)
│       └── ssm/                  # Um parâmetro SecureString por aplicação consumidora
│
└── README.md                     # Este arquivo
```

## 📋 Estrutura do Projeto

### `/k8s` - Kubernetes com GitOps (ArgoCD)

Manifests Kubernetes organizados por namespace e aplicação, gerenciados automaticamente pelo ArgoCD.

**Estrutura de taxonomia:** `namespace/nome-aplicação/helm-chart/`

Principais componentes:

- **home-assistant** - Central de automação residencial
- **hermes** - Agente de automação (Claude Code) self-hosted, com dashboard protegido por OIDC
- **traefik** - Ingress controller com balanceamento de carga e certificados TLS via Cloudflare DNS-01
- **prometheus** - `kube-prometheus-stack` (Prometheus + Grafana) e `oauth2-proxy` protegendo o Prometheus
- **external-secrets** - Integração com AWS SSM Parameter Store
- **postgres** - Operador de banco de dados relacional (Zalando Postgres Operator)
- **kube-system** - cert-manager, local-storage (StorageClass dos nós), metrics-server
- **default** - IngressRoutes e Middlewares do Traefik para todos os domínios `*.cavaleiro.in`
- **cloudflare** - Cloudflare Tunnel
- **arc-systems** - GitHub Actions Runners self-hosted (Actions Runner Controller)

### `/terraform` - Infraestrutura como Código

Infraestrutura provisionada com Terraform, gerenciada pelo Terrateam para execução automática em PRs.

#### `/terraform/bootstrap`

Implantação inicial do cluster e manutenção via Terrateam:

- Configuração do Talos Linux (sistema operacional imutável)
- Provisionamento do cluster Kubernetes
- Deploy do ArgoCD, incluindo login SSO via OIDC (Google Workspace, através do Cognito)
- Estados do Terraform armazenados em S3 da AWS

#### `/terraform/bootstrap/cluster`

Configuração específica do cluster Talos Linux em 4 Raspberry Pi 4B:

- Sistema operacional imutável e à prova de falhas
- Configurações de rede e boot

#### `/terraform/global`

Recursos globais provisionados via Cloudflare:

- DNS records
- Configurações de rede pública

#### `/terraform/us-east-1`

Recursos provisionados na região `us-east-1` (N. Virginia) — necessária para o certificado ACM usado pelo Cognito Hosted UI.

#### `/terraform/us-east-2`

Recursos provisionados na região `us-east-2` (Ohio) da AWS para suporte à infraestrutura.

#### `/us-east-2/cognito-auth`

**Amazon Cognito User Pool** que faz a ponte (broker) entre SAML do Google Workspace e OIDC genérico:

- Federação SAML com o Google Workspace corporativo
- Hosted UI em `auth.cavaleiro.in`
- Um App Client por aplicação consumidora (ArgoCD, Grafana, Hermes, oauth2-proxy do Prometheus, ...)
- Permite SSO corporativo em qualquer app que só fale OIDC, sem reimplementar a federação SAML em cada uma

#### `/us-east-2/ssm`

**AWS Systems Manager Parameter Store** para gerenciamento de segredos — um parâmetro `SecureString` por aplicação (ex.: `/k8s/hermes`, `/k8s/argocd`, `/k8s/grafana`):

- Armazenamento centralizado de credenciais
- Criptografia com KMS
- Versionamento automático
- Auditoria de acesso via CloudTrail
- Cada stack também declara o `ExternalSecret` correspondente que sincroniza o parâmetro para dentro do cluster

#### `/us-east-2/secret-store-ssm`

Integração entre **External Secrets Operator** (Kubernetes) e AWS SSM:

- Sincronização automática de segredos para o cluster
- Atualização em tempo real quando segredos mudam
- Sem armazenamento de credenciais no Git

## 🏗️ Características da Infraestrutura

### Home Automation

- **Home Assistant** como central de controle inteligente
- Replicação gerenciada via Home Assistant Cloud
- Controle completo de dispositivos residenciais

### Computação

- **Kubernetes** implantado em cluster edge com 4 Raspberry Pi 4B
- **Talos Linux** - sistema operacional imutável, seguro e à prova de falhas
- Controle de hardware Ubiquiti para mesh WiFi e segurança perimetral
- **Hermes** - agente de automação (Claude Code) self-hosted no cluster

### Observabilidade

- **Prometheus** - coleta de métricas de infraestrutura e aplicações
- **Grafana** - dashboards e visualizações de dados em tempo real

### Rede & Segurança

- **Traefik** - reverse proxy com balanceamento de carga
- Certificados válidos para uso dentro da rede interna
- **GitHub Actions Runners** self-hosted para CI/CD seguro
- **External Secrets** com AWS SSM Parameter Store para gerenciamento seguro de credenciais
- **SSO corporativo (OIDC/SAML)** via Amazon Cognito federado com Google Workspace, protegendo ArgoCD, Grafana, Hermes e Prometheus (via `oauth2-proxy` + Traefik `ForwardAuth`)

### Automação & CI/CD

- **ArgoCD** - GitOps para sincronização automática do Kubernetes
- **Terrateam** - automação de Terraform via GitHub PR
- **GitHub Actions** - runners próprios rodando na infraestrutura
- Eliminação de necessidade de credenciais em plataformas terceirizadas

### Segurança

- Todos os segredos gerenciados via AWS SSM Parameter Store
- Criptografia em repouso (KMS da AWS)
- Sem credenciais armazenadas no repositório
- Execução de pipelines dentro da própria infraestrutura
- Login único (SSO) corporativo nas ferramentas internas, autenticado contra o Google Workspace

## 🚀 Como Usar

### Pré-requisitos

- Acesso ao repositório Git
- Conhecimento básico de Kubernetes, Terraform e GitOps
- Acesso à AWS (para SSM Parameter Store e Cognito)
- Acesso ao Cloudflare (para gerenciamento de DNS)

### Deploy de Alterações

**Para aplicações Kubernetes:**

1. Modifique os manifests em `/k8s`
2. Faça commit na branch `main`
3. ArgoCD sincronizará automaticamente as mudanças

**Para infraestrutura:**

1. Modifique os arquivos Terraform em `/terraform`
2. Crie um Pull Request
3. Terrateam executará o `terrateam plan`
4. Após aprovação, Terrateam executará o `terrateam apply`

**Para adicionar SSO (OIDC) a uma nova aplicação interna:**

1. Crie um novo `aws_cognito_user_pool_client` em `terraform/us-east-2/cognito-auth`
2. Crie uma stack em `terraform/us-east-2/ssm/<app>` com o `SecureString` e o `ExternalSecret` correspondente
3. Preencha manualmente o parâmetro SSM com `client_id`/`client_secret` reais após o apply da stack do Cognito (outputs sensíveis não fluem automaticamente por desenho)
4. Configure a aplicação para consumir o secret sincronizado — nativamente via OIDC (ArgoCD, Grafana, Hermes) ou via `oauth2-proxy` + Traefik `ForwardAuth` quando a aplicação não fala OIDC (Prometheus)

## 📝 Documentação Adicional

Consulte o arquivo `terraform/README.md` para detalhes específicos sobre a configuração do Terraform.

## 🔐 Segurança

- Nenhum segredo é versionado no repositório
- Todos os segredos utilizam AWS SSM Parameter Store com criptografia
- Certificados SSL válidos para comunicação interna
- Execução de workflows dentro da própria infraestrutura
- Acesso controlado via Home Assistant Cloud
- SSO corporativo via Google Workspace (SAML) federado através de Amazon Cognito, protegendo ArgoCD, Grafana, Hermes e Prometheus

## 📄 Licença

Este projeto está aberto para consulta e aprendizado. Consulte o repositório para informações de licença específicas.
