"""Check the exact PrometheusRule and all Grafana expressions with promtool."""

import json
import shutil
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory

import yaml

with TemporaryDirectory() as directory:
    work = Path(directory)
    docs = yaml.safe_load_all(Path("deploy/monitoring.yaml").read_text())
    rules = next(doc["spec"] for doc in docs if doc["kind"] == "PrometheusRule")
    (work / "rules.yaml").write_text(yaml.safe_dump(rules))
    shutil.copy("monitoring/test.yaml", work)
    dashboard = json.loads(Path("deploy/dashboard.json").read_text())
    queries = [
        {"record": f"panel_{panel['id']}", "expr": panel["targets"][0]["expr"]} for panel in dashboard["panels"]
    ]
    panels = {"groups": [{"name": "dashboard", "rules": queries}]}
    (work / "panels.yaml").write_text(yaml.safe_dump(panels))
    subprocess.run(["promtool", "check", "rules", "rules.yaml", "panels.yaml"], cwd=work, check=True)
    subprocess.run(["promtool", "test", "rules", "test.yaml"], cwd=work, check=True)
