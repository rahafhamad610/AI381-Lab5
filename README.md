# AI381 Lab 5 · Churn prediction on Kubernetes

Based on the AI381 Lab 5 starter by Dr. Tariq Al-Omari. The FastAPI service predicts customer churn. GitHub Actions tests and publishes a commit-tagged image to GHCR, then updates the image in Git. Argo CD syncs [deploy/](deploy/) to minikube.

## Lab files

| Component | Files |
|---|---|
| Delivery | [CI workflow](.github/workflows/ci.yml) · [Argo CD application](gitops/application.yaml) |
| Kubernetes | [Deployment and probes](deploy/deployment.yaml) · [Service, Gateway and HTTPRoute](deploy/network.yaml) · [HPA](deploy/hpa.yaml) |
| Monitoring | [Grafana dashboard](deploy/dashboard.json) · [Prometheus rules](deploy/monitoring.yaml) · [Latency SLO](monitoring/SLO.md) |
| Load and recovery | [k6 test](loadtest/churn.js) · [Failed rollout script](scripts/bad-release.sh) |
| Data drift | [Evidently HTML report](drift/report.html) · [Results and interpretation](drift/README.md) |
| AKS | [Monthly cost estimate](COST.md) |

## Run on minikube

Use Ubuntu or WSL2 with Docker running. The script selects 2 or 4 CPUs and 4 or 6 GiB for minikube based on Docker capacity. Allow at least 5 GiB for WSL2 to leave space for system overhead. Prefer 4 CPUs and 8 GiB for WSL2 when available. Run these commands from the repository root. The installer targets x86-64 Linux.

```bash
bash scripts/install-tools.sh
export PATH="$HOME/.local/bin:$PATH"
git pull --ff-only
bash scripts/cluster.sh
kubectl config use-context lab5
kubectl -n argocd get applications
kubectl -n churn get pods,svc,hpa,gateway,httproute
```

Run each port-forward in a separate terminal.

```bash
kubectl -n edge port-forward svc/traefik 8080:80
kubectl -n monitoring port-forward svc/monitoring-grafana 3000:80
kubectl -n monitoring port-forward svc/monitoring-kube-prometheus-prometheus 9090:9090
kubectl -n argocd port-forward svc/argocd-server 8443:443
```

Check the API and generate traffic. Watch `kubectl -n churn get hpa -w` in another terminal and open **AI381 · Churn under load** in Grafana.

```bash
curl -fsS http://localhost:8080/health
curl -fsS -H 'Content-Type: application/json' -d @sample_request.json http://localhost:8080/predict
k6 run loadtest/churn.js
```

## Rollback

On the lab cluster only, run `bash scripts/bad-release.sh` on a clean main branch. Review, commit and push the readiness path change. After Argo syncs, check the new pod's readiness failure with `kubectl -n churn describe pods`. The old pod should still serve requests. Revert that exact commit with `git revert --no-edit <bad-commit-sha>`, push, and verify recovery with `kubectl -n churn rollout status deployment/churn` after Argo syncs the revert.

## Local tests and drift report

Use Python 3.12. To regenerate the report, keep the Gateway port-forward running.

```bash
python3.12 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements-dev.txt -r drift/requirements.txt
python -m src.train.train
pytest -q tests
python -m drift.generate --base-url http://127.0.0.1:8080
```
