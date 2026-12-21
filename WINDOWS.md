# Run Lab 5 on Windows with WSL2

Use an x86-64 Windows 10/11 laptop. Commands marked PowerShell run in Windows. All other commands run inside **Ubuntu**, from the cloned repository. Leave Docker Desktop running. Use a separate Ubuntu tab for each long-running command. The first setup downloads several GB. Allow time before recording.

## 1. Enable Ubuntu and Docker

Open PowerShell as Administrator. If Ubuntu is already installed, skip the first command.

```powershell
wsl --install -d Ubuntu
wsl --update
wsl --list --verbose
```

Restart Windows if prompted. Open Ubuntu and create its local username and password. Check that the VERSION column shows 2. For an existing version 1 installation use `wsl --set-version Ubuntu 2` with the distro name shown by the list command.

Install [Docker Desktop for Windows](https://docs.docker.com/desktop/setup/install/windows-install/). Select Linux containers, enable **Settings → General → Use the WSL 2 based engine**, then **Resources → WSL integration → Ubuntu → Apply & restart**. Do not install a second Docker daemon in Ubuntu.

The lab recommends 4 CPUs and 6 GiB for minikube. Allow Docker at least 4 CPUs and preferably 8 GiB plus memory for Windows. If needed, adjust WSL Settings or merge these settings into `%UserProfile%\.wslconfig` on a laptop with sufficient RAM. Preserve existing settings.

```ini
[wsl2]
memory=8GB
processors=4
```

After changing limits, save work in WSL, quit Docker Desktop, run `wsl --shutdown` in PowerShell, then reopen Docker Desktop and Ubuntu. On a small laptop the course minimum of 2 CPUs and 4 GiB may struggle to run all monitoring components.

## 2. Get the code and command-line tools

In Ubuntu:

```bash
sudo apt update
sudo apt install -y git curl ca-certificates tar gzip gh
docker version
docker info --format 'CPUs {{.NCPU}}, RAM {{.MemTotal}} bytes'
gh auth login --hostname github.com --git-protocol https --web
gh auth setup-git
cd ~
git clone https://github.com/rahafhamad610/AI381-Lab5.git
cd ~/AI381-Lab5
bash scripts/install-tools.sh
export PATH="$HOME/.local/bin:$PATH"
```

Check that Docker showed both Client and Server. If you have already cloned, use `cd ~/AI381-Lab5 && git pull --ff-only` instead of cloning again. Work in the Linux home directory to avoid Windows line endings. The tool script verifies checksums and installs kubectl, minikube, Helm and k6 in `~/.local/bin`. Repeat the PATH export in each tab if needed. Configure your Git name and GitHub email locally before your first commit if Git requests them.

## 3. Wait for a real image

Open [Actions → ci](https://github.com/rahafhamad610/AI381-Lab5/actions/workflows/ci.yml). Confirm **test → build → promote** are green. If necessary select **Run workflow → main**. The build pushes the image. Promote writes the full SHA tag back to Git. Do not start the cluster with the bootstrap tag.

The walkthrough assumes the repo is readable by Argo CD and the image is anonymously pullable. Check the repo in a signed-out browser. For a course repo you are permitted to share, GitHub → your profile → Packages → ai381-lab5 → Package settings → Change visibility → Public makes the **image** pullable. Package and repository visibility are independent. Check course sharing rules before making anything public. For a private repo/image, use the private setup notes below.

```bash
git switch main
git pull --ff-only
git log -3 --oneline
grep 'image:' deploy/deployment.yaml
```

Look for `ghcr.io/rahafhamad610/ai381-lab5:` followed by 40 hex characters. If the build failed, open the first failed step. Resolve a failing test or fixable critical vulnerability before retrying. If promote is denied, check Actions policy for contents write access and main branch rules. If direct bot pushes are prohibited, submit the exact published tag as a reviewed change to deployment.yaml. If another commit landed during the build, rerun ci on current main.

## 4. Start the cluster and install the controllers

```bash
cd ~/AI381-Lab5
bash scripts/cluster.sh
kubectl config use-context lab5
kubectl top nodes
kubectl -n argocd get applications
kubectl -n churn get pods,svc,hpa,gateway,httproute
kubectl -n churn describe deployment churn
kubectl -n churn describe httproute churn
```

The script uses the dedicated **lab5** profile, Kubernetes 1.37, the Docker driver, metrics-server, Gateway API CRDs, Traefik, kube-prometheus-stack and Argo CD. It applies the Argo Application last. Argo owns all resources under deploy/. The script can be rerun after fixing a failed step. If constrained, try `LAB_CPUS=2 LAB_MEMORY=4096 bash scripts/cluster.sh` on first creation. Prefer the recommended resources.

Check for node CPU readings, Argo **Synced / Healthy**, ready pods **1/1**, and HTTPRoute **Accepted=True** and **ResolvedRefs=True**. Metrics can need a minute to appear. Check the current context is lab5 before using the remaining commands.

## 5. Open the service and dashboards

Start each of these in **a different Ubuntu tab** and leave it running. Port-forwarding keeps the demo on your laptop and avoids a Windows LoadBalancer tunnel.

| Tab | Command | Open in Windows |
|---|---|---|
| A | `kubectl -n edge port-forward svc/traefik 8080:80` | http://localhost:8080/health |
| B | `kubectl -n monitoring port-forward svc/monitoring-grafana 3000:80` | http://localhost:3000/d/ai381-churn |
| C | `kubectl -n monitoring port-forward svc/monitoring-kube-prometheus-prometheus 9090:9090` | http://localhost:9090/alerts |
| D | `kubectl -n argocd port-forward svc/argocd-server 8443:443` | https://localhost:8443 |

Before recording, log in as **admin**. Each command copies one initial password to your Windows clipboard. Paste it into the corresponding local login page before copying the next. Keep credentials and clipboard history off camera. Argo's local server uses its own certificate.

```bash
kubectl -n monitoring get secret monitoring-grafana -o jsonpath='{.data.admin-password}' | base64 -d | clip.exe
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d | clip.exe
```

In another Ubuntu tab:

```bash
cd ~/AI381-Lab5
curl -fsS http://localhost:8080/health
curl -fsS -H 'Content-Type: application/json' -d @sample_request.json http://localhost:8080/predict
kubectl get --raw /api/v1/namespaces/churn/services/http:churn:http/proxy/metrics | grep churn_prediction_probability_count
```

The health version should equal the first seven characters of the deployed tag. The prediction should be near 0.866 for the unchanged model. The Gateway exposes health and prediction only. In Prometheus → Status → Target health look for churn. Search Grafana for **AI381 · Churn under load**. Wait at least two scrapes under traffic for graphs.

## 6. Demonstrate the CI to Argo path

Rehearse once. Keep recordings short by starting the real build before recording, then show the commit, jobs, promotion commit and synced revision. Configure Git identity if needed. On a clean main branch:

```bash
cd ~/AI381-Lab5
git pull --ff-only
git status --short
echo '# Lab 5 rollout demonstration' >> src/app/main.py
git add src/app/main.py
git commit -m "Demonstrate a new churn API build"
git push origin main
```

Wait for all three jobs to pass. Only then run:

```bash
git pull --ff-only
git log -3 --oneline
grep image: deploy/deployment.yaml
kubectl -n argocd annotate application churn argocd.argoproj.io/refresh=hard --overwrite
kubectl -n argocd get application churn -w
```

Press Ctrl+C after sync. Confirm the Argo revision equals the latest **promotion** commit. The image tag points to the earlier **source** commit.

```bash
git rev-parse HEAD
kubectl -n argocd get application churn -o jsonpath='{.status.sync.revision}{"\n"}'
kubectl -n churn rollout status deployment/churn
curl -fsS http://localhost:8080/health
```

## 7. Break one deployment revision and roll back through Git

Use only the lab cluster. The broken version changes the readiness path to a nonexistent endpoint. Startup and liveness still work. The old ready pod stays available because maxUnavailable is zero. This tests a bad release configuration without publishing a corrupt image.

```bash
git pull --ff-only
bash scripts/bad-release.sh
git add deploy/deployment.yaml
git commit -m "Demo only - break readiness for the new replica"
BAD=$(git rev-parse HEAD)
git push origin main
kubectl -n argocd annotate application churn argocd.argoproj.io/refresh=hard --overwrite
kubectl -n churn get pods -w
```

Wait for a new **0/1** pod alongside the healthy pod, then Ctrl+C. Wait for a readiness warning. The following rollout status is expected to time out while the broken revision is active.

```bash
kubectl -n churn get events --sort-by=.lastTimestamp | tail -12
kubectl -n churn rollout status deployment/churn --timeout=20s
curl -fsS http://localhost:8080/health
```

**Recover in the same terminal**. If you lost the variable, identify the exact broken commit with `git log --oneline` and set BAD to its SHA.

```bash
git revert --no-edit "$BAD"
git push origin main
kubectl -n argocd annotate application churn argocd.argoproj.io/refresh=hard --overwrite
kubectl -n churn rollout status deployment/churn --timeout=5m
kubectl -n churn get pods
kubectl -n churn rollout history deployment/churn
curl -fsS http://localhost:8080/health
```

Verify Argo's revision matches the revert and only healthy replicas remain. These two deploy-only commits go directly to Argo. Git preserves the rollback when self-healing runs. A manual kubectl undo can be overwritten by Argo.

## 8. Generate traffic and watch scaling

Keep tab A connected to Traefik. Forwarding directly to an API pod would concentrate all requests on one replica. In a new tab run:

```bash
watch -n 3 'kubectl -n churn get hpa,pods; kubectl -n churn top pods'
```

In another tab:

```bash
cd ~/AI381-Lab5
k6 run loadtest/churn.js
```

The default run uses 12 virtual users for three minutes. Show the four panels, k6 checks and HPA CPU/replica counts. The HPA targets 60% of 100m CPU (60m per pod), with one to four replicas. Scaling takes multiple samples. If CPU stays low and the node has capacity, try `VUS=24 DURATION=4m k6 run loadtest/churn.js`. Observe the 90-second scale-down stabilization after traffic ends. Never report scaling until the live replica count changes.

In Prometheus query `churn:predict_fast_fraction:5m`. Open **Alerts → ChurnLatencyBudgetExceeded** and explain [the objective](monitoring/SLO.md). An inactive alert is valid when the budget is met. Show actual state. For controlled tests with Python dependencies and promtool installed, run `python monitoring/check.py`.

## 9. Inspect the drift report and costs

From the repo root run `explorer.exe .`, open drift/report.html in a Windows browser and read [the interpretation](drift/README.md). Open COST.md in your editor. To regenerate using the running cluster, follow the Python installation in README.md, activate the venv, then run:

```bash
python -m drift.generate --base-url http://127.0.0.1:8080
```

## 10. Pause and resume

Stop each port-forward with Ctrl+C. Run `minikube stop -p lab5` to preserve your cluster. To resume, start Docker Desktop and run `minikube start -p lab5`, then reopen the four port-forwards. Only use `minikube delete -p lab5` if you intend to erase this lab cluster and its local data.

## Troubleshooting and private access

- **Docker unavailable** — confirm Docker Desktop is running, Ubuntu is WSL2 and integration is enabled. Restart Ubuntu after applying settings.
- **Pending pods or restarts** — use `kubectl get pods -A`, `kubectl describe node lab5` and `kubectl -n churn describe pods`. Look for memory pressure or failed pulls. Increase WSL capacity when necessary.
- **Private repo** — in Argo CD Settings → Repositories connect the exact HTTPS URL in gitops/application.yaml with read-only access using a credential authorized for the repo. Refresh the Application and rerun the cluster script if it timed out. Grant the grader access separately.
- **ImagePullBackOff** — verify the exact tag exists and GitHub Packages allows reads. For a private image, use a GitHub credential with read:packages in a temporary Docker config outside the checkout. Run these after the churn namespace exists. Enter the token only at Docker's hidden password prompt.

```bash
cfg=$(mktemp -d)
docker --config "$cfg" login ghcr.io -u rahafhamad610
kubectl -n churn create secret generic ghcr-read --type=kubernetes.io/dockerconfigjson \
  --from-file=.dockerconfigjson="$cfg/config.json" --dry-run=client -o yaml | kubectl apply -f -
docker --config "$cfg" logout ghcr.io
kubectl -n churn patch serviceaccount default --type=merge -p '{"imagePullSecrets":[{"name":"ghcr-read"}]}'
kubectl -n churn rollout restart deployment/churn
```

- **HPA unknown** — check `kubectl top nodes`, `kubectl -n kube-system logs deploy/metrics-server` and `kubectl -n churn describe hpa churn`. Enable the addon with `minikube -p lab5 addons enable metrics-server` if missing.
- **404 or blank dashboard** — check HTTPRoute conditions and `kubectl -n edge logs deploy/traefik`. For dashboards verify `kubectl -n churn get servicemonitor,prometheusrule,configmap`, check Prometheus targets, run traffic and select the last 15 minutes. Check service names with `kubectl -n monitoring get svc` if a port-forward fails.
