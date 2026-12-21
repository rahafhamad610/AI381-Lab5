# A controlled input shift

Open [report.html](report.html) locally after cloning. [summary.json](summary.json) contains the numeric results. With the API running, reproduce the experiment from the repository root with `python -m drift.generate --base-url http://127.0.0.1:8080` through Traefik, or omit the URL for a local server on port 8000. Install the dependencies with `python -m pip install -r drift/requirements.txt` first. Regeneration replaces the two outputs.

The included run used the local starter model. All 300 POST requests returned valid probabilities. The reference is all 1,200 rows of churn_v1.csv with IDs and labels removed. The current batch samples those rows without replacement (seed 381), caps tenure at six months, adds 45 to monthly charges and four support calls, and changes every contract to month-to-month.

| Feature | Evidently distance | Shifted above 0.1 |
|---|---:|---|
| Monthly charges | 1.579, normalized Wasserstein | Yes |
| Tenure | 0.780, Jensen-Shannon | Yes |
| Support calls | 0.781, Jensen-Shannon | Yes |
| Contract | 0.447, Jensen-Shannon | Yes |
| Internet service | 0.018, Jensen-Shannon | No |

**Four of five inputs drifted (80%)**, exceeding the 50% dataset threshold. Internet service was left unchanged as a control. This synthetic shift could resemble a new high-price acquisition channel. Check units, source mix and labels before retraining. No new churn outcomes were observed, so this experiment cannot establish a drop in predictive accuracy.

## Interpretation of Results

The drift experiment showed that four out of five input
features experienced significant distribution changes.

Internet service remained below the drift threshold,
with a distance of 0.018 compared with the threshold of 0.1.

This experiment demonstrates the importance of monitoring
incoming data after deployment. Detecting drift helps identify
when further investigation or model retraining may be needed.