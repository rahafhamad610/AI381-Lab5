"""Compare a reproducible batch of accepted requests with the starter training population."""

import argparse
import json
from pathlib import Path
from urllib.request import Request, urlopen

import pandas as pd
from evidently import Report
from evidently.presets import DataDriftPreset

from src import schema


def shifted_requests(reference):
    current = reference.sample(n=300, random_state=381).copy()
    current["tenure_months"] = current.tenure_months.clip(upper=6)
    current["monthly_charges"] = (current.monthly_charges + 45).round(2)
    current["support_calls"] += 4
    current["contract"] = "month-to-month"
    return current


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--base-url", default="http://127.0.0.1:8000")
    args = parser.parse_args()
    reference = schema.validate(pd.read_csv("data/churn_v1.csv"))[schema.FEATURES]
    current = shifted_requests(reference)
    versions = set()
    for row in current.to_dict(orient="records"):
        request = Request(
            args.base_url.rstrip("/") + "/predict",
            data=json.dumps(row).encode(),
            headers={"Content-Type": "application/json"},
        )
        with urlopen(request, timeout=10) as response:
            result = json.load(response)
            if response.status != 200 or not 0 <= result["churn_probability"] <= 1:
                raise ValueError(f"Prediction rejected: {result}")
            versions.add(result["model_version"])

    snapshot = Report([DataDriftPreset(drift_share=0.5)]).run(
        current_data=current,
        reference_data=reference,
        name="AI381 | Deliberately shifted churn requests",
        metadata={"accepted_requests": str(len(current)), "model_versions": ", ".join(sorted(versions))},
    )
    out = Path(__file__).parent
    snapshot.save_html(str(out / "report.html"))
    metrics = snapshot.dict()["metrics"]
    summary = {
        "reference_rows": len(reference),
        "accepted_requests": len(current),
        "model_versions": sorted(versions),
        "metrics": [{"metric": m["metric_name"], "value": m["value"]} for m in metrics],
    }
    (out / "summary.json").write_text(json.dumps(summary, indent=2) + "\n")
    print(json.dumps(summary, indent=2))


if __name__ == "__main__":
    main()
