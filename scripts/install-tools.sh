#!/usr/bin/env bash
# Run in Ubuntu on x86-64 WSL2. Keep the tools local to this user.
set -euo pipefail
[[ $(uname -m) == x86_64 ]] || { echo "These downloads require x86-64 Ubuntu."; exit 1; }
bin="$HOME/.local/bin"
mkdir -p "$bin"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
download() {
  curl -fLsS --retry 3 "$1" -o "$2"
  echo "$3  $2" | sha256sum -c -
}
download https://dl.k8s.io/release/v1.37.0/bin/linux/amd64/kubectl kubectl \
  6129359f4e1f3848a5572ccb0b26cf28b8ca08cef38c95a765b2f64a2c961a2f
download https://github.com/kubernetes/minikube/releases/download/v1.39.0/minikube-linux-amd64 minikube \
  b738496da01be06bbaf80c688f57ce25acd3849fbb518155f3a88e03ef555aa4
download https://get.helm.sh/helm-v4.3.3-linux-amd64.tar.gz helm.tgz \
  6cdf79e68da335e67f615c89c9ff090ff4733dbfef5ee8fd5f93ffbdd7460656
download https://github.com/grafana/k6/releases/download/v2.4.0/k6-v2.4.0-linux-amd64.tar.gz k6.tgz \
  5a5ecf23529ccf93135bc7e5b0c1cd5126ecf5f2672e22eed1556a0ab74abb87
tar xzf helm.tgz linux-amd64/helm
tar xzf k6.tgz k6-v2.4.0-linux-amd64/k6
install -m 755 kubectl minikube linux-amd64/helm k6-v2.4.0-linux-amd64/k6 "$bin/"
"$bin/kubectl" version --client
"$bin/minikube" version
"$bin/helm" version
"$bin/k6" version
