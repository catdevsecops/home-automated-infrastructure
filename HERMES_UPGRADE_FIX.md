# Fix para Erro de Upgrade do Hermes (v1.35.0 → v1.1.0)

## Problema

```
StatefulSet.apps "hermes" is invalid: spec: Forbidden:
updates to statefulset spec for fields other than 'replicas', 'ordinals', 'template',
'updateStrategy', 'revisionHistoryLimit', 'persistentVolumeClaimRetentionPolicy'
and 'minReadySeconds' are forbidden.
```

Kubernetes não permite fazer update em certos campos imutáveis do StatefulSet (como selector).

## Solução

Como você tem `persistence.enabled: true`, os dados estão em PVCs (Persistent Volume Claims)
e são seguros para operação.

### Opção 1: Deletar StatefulSet e deixar ArgoCD recriar (Recomendado)

```bash
# 1. Deletar o StatefulSet mas manter os PVCs/Pods/dados
kubectl delete statefulset hermes -n default --cascade=orphan

# 2. ArgoCD detectará a mudança e recriará automaticamente com spec novo
# Pode levar alguns segundos

# 3. Aguardar rollout
kubectl rollout status statefulset/hermes -n default

# 4. Verificar que a nova versão está rodando
kubectl get pod hermes-0 -n default
kubectl logs hermes-0 -n default | grep "hermes.*v1.1.0"
```

### Opção 2: Usar ArgoCD UI

1. Abrir ArgoCD UI (https://argocd.cavaleiro.in)
2. Encontrar aplicação "hermes"
3. Clicar em "DELETE" → selecionar "cascade=orphan"
4. Aguardar sincronização automática
5. StatefulSet será recriado com spec novo

### Opção 3: Hard Sync via ArgoCD CLI

```bash
argocd app delete hermes --cascade=orphan
# Aguardar poucos segundos
argocd app sync hermes
```

## Por que isso funciona?

- **PVCs são preservados**: dados em `/opt/data` não são perdidos
- **StatefulSet é deletado e recriado**: permite aplicar spec novo
- **Rolling restart**: pods são criados em ordem, mantendo quórum
- **ArgoCD auto-sync**: detecta a mudança e aplica automaticamente

## Validação pós-fix

```bash
# Verificar versão da imagem
kubectl get pod hermes-0 -n default -o jsonpath='{.spec.containers[0].image}'
# Output: nousresearch/hermes-agent:v1.1.0

# Verificar Helm chart version
helm list -n default | grep hermes
# Output: hermes  default  1  <date>  ...  hermes-agent-1.35.0

# Verificar status
kubectl get statefulset hermes -n default
kubectl describe statefulset hermes -n default | grep Image
```

## Se tudo falhar

Revert para versão anterior:
```bash
git revert HEAD
git push origin main
# ArgoCD detecta e volta para 1.32.0 + v1.0.8
```
