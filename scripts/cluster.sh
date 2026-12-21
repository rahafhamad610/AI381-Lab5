#!/usr/bin/env bash
# Installs the lab infrastructure. Only Argo CD applies deploy/.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="$HOME/.local/bin:$PATH"
for tool in docker kubectl helm minikube; do command -v "$tool"; done
# minikube 1.39 can report DRV_UNSUPPORTED_OS when its Docker probe times out.
if ! info=$(timeout 45s docker info --format '{{.OSType}} {{.NCPU}} {{.MemTotal}}'); then
  echo "Docker is unavailable. Start Docker Desktop and check Ubuntu WSL integration." >&2
  exit 1
fi
read -r os available_cpus ram_bytes <<< "$info"
ram_mib=$((ram_bytes / 1024 / 1024))
echo "Docker server: $os, $available_cpus CPUs, $ram_mib MiB"
if [[ $os != linux ]]; then
  echo "Switch Docker Desktop to Linux containers and enable WSL2 integration for Ubuntu." >&2
  exit 1
fi

cpus=${LAB_CPUS:-$((available_cpus >= 4 ? 4 : 2))}
memory=${LAB_MEMORY:-$((ram_mib >= 7168 ? 6144 : 4096))}
if (( cpus > available_cpus || memory > ram_mib )); then
  echo "Requested $cpus CPUs and $memory MiB. Docker has $available_cpus CPUs and $ram_mib MiB." >&2
  echo "Increase the WSL2 allocation, restart WSL and Docker Desktop, then retry." >&2
  exit 1
fi
# Warm up Docker Desktop and test the same full query used by the driver.
if ! timeout 15s docker system info --format '{{json .}}' >/dev/null; then
  echo "Docker status failed or took too long. Restart Docker Desktop and check Ubuntu WSL integration." >&2
  exit 1
fi
if ! grep -Eq 'image: ghcr.io/rahafhamad610/ai381-lab5:[0-9a-f]{40}$' deploy/deployment.yaml; then
  echo "Wait for CI to commit a released tag, then git pull --ff-only." >&2
  exit 1
fi

minikube start -p lab5 --driver=docker --kubernetes-version=v1.37.0 \
  --cpus="$cpus" --memory="$memory" --addons=metrics-server
k() { kubectl --context lab5 "$@"; }
k wait --for=condition=Ready nodes --all --timeout=180s
k -n kube-system rollout status deployment/metrics-server --timeout=180s

# Standard Gateway API resources and a controller listening on web :8000.
k apply --server-side -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.7.1/standard-install.yaml
k wait --for=condition=Established crd/gateways.gateway.networking.k8s.io crd/httproutes.gateway.networking.k8s.io --timeout=90s
helm repo add traefik https://traefik.github.io/charts --force-update
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts --force-update
helm repo update traefik prometheus-community
helm upgrade --install traefik traefik/traefik --version 43.3.1 --kube-context lab5 \
  -n edge --create-namespace --set providers.kubernetesGateway.enabled=true \
  --set gateway.enabled=false --set gatewayClass.enabled=false --set service.spec.type=ClusterIP \
  --set providers.kubernetesGateway.statusAddress.service.enabled=false --wait --timeout 8m
k apply -f gitops/gateway-class.yaml
k wait --for=condition=Accepted gatewayclass/traefik --timeout=120s

# Install monitoring CRDs before Argo attempts to sync ServiceMonitor and PrometheusRule.
helm upgrade --install monitoring prometheus-community/kube-prometheus-stack \
  --version 96.9.1 --kube-context lab5 -n monitoring --create-namespace \
  -f monitoring/values.yaml --wait --timeout 12m

k create namespace argocd --dry-run=client -o yaml | k apply -f -
k apply -n argocd --server-side -f https://raw.githubusercontent.com/argoproj/argo-cd/v3.6.7/manifests/install.yaml
k -n argocd rollout status deployment/argocd-server --timeout=8m
k -n argocd rollout status statefulset/argocd-application-controller --timeout=8m
k -n argocd rollout status deployment/argocd-repo-server --timeout=8m
k apply -f gitops/application.yaml
k -n argocd wait --for=jsonpath='{.status.sync.status}'=Synced application/churn --timeout=6m
k -n churn rollout status deployment/churn --timeout=5m
k -n churn get pods,svc,hpa,gateway,httproute
k -n churn get httproute churn -o jsonpath='{.status.parents[*].conditions}'
echo
k top nodes
echo "Grafana access instructions"
echo "Codespaces terminal: kubectl -n monitoring port-forward deployment/monitoring-grafana 3000:3000"
echo "Windows PowerShell: gh codespace ports forward 3000:3000"
echo "Open http://localhost:3000"