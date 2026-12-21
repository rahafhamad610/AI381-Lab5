# AI381 Lab 5 · Churn prediction on Kubernetes

This project uses the course **AI381 Lab 5 starter** by Dr. Tariq Al-Omari. It trains a logistic regression model, serves FastAPI predictions and deploys to a local minikube cluster using GitOps. The previous Azure Container Apps workflow is preserved under `examples/lab3` and is inactive.

**Start with [WINDOWS.md](WINDOWS.md)** for setup, commands, troubleshooting, rollback and the recording checklist. Use [VIDEO.md](VIDEO.md) to rehearse the checkpoints.

## What runs where

1. [GitHub Actions](.github/workflows/ci.yml) lints, trains, tests, builds, smoke-tests and scans the image. A successful main-branch build pushes a full commit SHA tag to GHCR. A separate job commits the new tag in [deployment.yaml](deploy/deployment.yaml). The initial `bootstrap` placeholder must be replaced by CI before cluster setup.
2. [Argo CD](gitops/application.yaml) follows `main:deploy/`. Kustomize packages the [dashboard JSON](deploy/dashboard.json) as a ConfigMap. Argo restores the desired configuration but leaves the replica count to the [HPA](deploy/hpa.yaml).
3. Traefik routes [HTTPRoute → Service](deploy/network.yaml) → ready pods. Only health and prediction are routed externally. Prometheus scrapes each pod's metrics through a [ServiceMonitor](deploy/monitoring.yaml).
4. [k6](loadtest/churn.js) sends varied customers. Grafana shows throughput, p95, error fraction and the distribution of predictions. The [latency objective](monitoring/SLO.md) and alert use a five-minute window.
5. [Evidently report](drift/report.html) · [drift interpretation](drift/README.md) · [numeric results](drift/summary.json) · [AKS cost estimate](COST.md).

## Local development with Python 3.12

Run from this directory in Bash. The API loads a model on startup, so train first.

```bash
python3.12 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements-dev.txt -r requirements-mlops.txt
ruff check .
python -m src.train.train
pytest -q tests
uvicorn src.app.main:app --host 127.0.0.1 --port 8000
```

In another shell, use the same virtual environment.

```bash
source .venv/bin/activate
curl -fsS http://127.0.0.1:8000/health
curl -fsS -H 'Content-Type: application/json' -d @sample_request.json http://127.0.0.1:8000/predict
curl -fsS http://127.0.0.1:8000/metrics | grep -E '^(http_requests_total|churn_prediction_probability_count)'
python -m drift.generate
```

Optional checks with kubectl, promtool and Docker installed:

```bash
kubectl kustomize deploy
python monitoring/check.py
docker build --build-arg GIT_SHA="$(git rev-parse HEAD)" -t churn-api:local .
docker run --rm --read-only --tmpfs /tmp --cap-drop ALL --security-opt=no-new-privileges -p 127.0.0.1:18000:8000 churn-api:local
```

## Evidence and limits

The bundled local run scored ROC AUC 0.783 against the 0.70 gate. A short three-user Docker smoke test completed 547 valid predictions in 12 seconds. The drift experiment used a separate 300-request batch. These are local checks. Verify CI publication, synchronization, the failed revision, recovery, live dashboard, HPA and alert on your cluster before recording.
