import json
from pathlib import Path

import yaml


def test_traffic_and_latency_include_rejections_but_exclude_scrapes(client, customer):
    assert client.post("/predict", json=customer).status_code == 200
    assert client.post("/predict", json={}).status_code == 422
    client.get("/metrics")
    metrics = client.get("/metrics").text
    for status in ("200", "422"):
        assert f'http_requests_total{{path="/predict",status="{status}"}}' in metrics
    assert 'http_request_duration_seconds_bucket{le="0.1",path="/predict"}' in metrics
    assert 'path="/metrics"' not in metrics


def test_service_probe_and_autoscaling_contracts():
    deployment = yaml.safe_load(Path("deploy/deployment.yaml").read_text())
    service, gateway, route = yaml.safe_load_all(Path("deploy/network.yaml").read_text())
    hpa = yaml.safe_load(Path("deploy/hpa.yaml").read_text())
    monitor, rule = yaml.safe_load_all(Path("deploy/monitoring.yaml").read_text())
    template = deployment["spec"]["template"]
    api = template["spec"]["containers"][0]
    assert service["spec"]["selector"] == template["metadata"]["labels"]
    assert monitor["spec"]["selector"]["matchLabels"] == service["metadata"]["labels"]
    port = service["spec"]["ports"][0]
    assert monitor["spec"]["endpoints"][0]["port"] == port["name"]
    assert api["ports"][0]["name"] == port["targetPort"]
    for probe in ("startupProbe", "readinessProbe", "livenessProbe"):
        assert api[probe]["httpGet"] == {"path": "/health", "port": port["targetPort"]}
    assert route["spec"]["parentRefs"][0]["name"] == gateway["metadata"]["name"]
    assert route["spec"]["rules"][0]["backendRefs"][0] == {"name": service["metadata"]["name"], "port": port["port"]}
    assert hpa["spec"]["scaleTargetRef"]["name"] == deployment["metadata"]["name"]
    assert "replicas" not in deployment["spec"]
    assert api["resources"]["requests"]["cpu"]
    assert rule["spec"]["groups"][0]["rules"][1]["alert"] == "ChurnLatencyBudgetExceeded"
    assert len(json.loads(Path("deploy/dashboard.json").read_text())["panels"]) == 4



def test_error_panel_uses_fraction_scale():
    panels = json.loads(Path("deploy/dashboard.json").read_text())["panels"]
    panel = next(p for p in panels if p["id"] == 3)
    fields = panel["fieldConfig"]["defaults"]
    assert fields["unit"] == "percentunit"
    assert fields["min"] == 0
    assert fields["max"] == 1