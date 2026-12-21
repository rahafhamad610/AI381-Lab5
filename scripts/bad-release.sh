#!/usr/bin/env bash
# Change only the readiness path. Keep commits and pushes explicit.
set -euo pipefail
cd "$(dirname "$0")/.."
file=deploy/deployment.yaml
git diff --quiet -- "$file" && git diff --cached --quiet -- "$file" || {
  echo "Save your deployment changes before running this demo." >&2
  exit 1
}
grep -A1 'readinessProbe:' "$file" | grep -q 'path: /health,'
sed -i '/readinessProbe:/{n;s|path: /health,|path: /broken-ready,|;}' "$file"
git diff -- "$file"
