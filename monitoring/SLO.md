# Prediction latency SLO

At least **95% of requests to /predict should finish within 100 ms** in each rolling five-minute window. The app measures server processing time from middleware entry to response creation, including invalid requests and exceptions. Client networking, Gateway wait time, probes and scrapes are outside this measure. The 100 ms boundary is an existing histogram bucket, so the ratio needs no percentile interpolation.

Prometheus divides the summed per-pod rate of observations in the cumulative 0.1 second bucket by the summed observation rate. It handles counter resets before aggregating. The allowed slow fraction is 5%, or 50 slow responses per 1,000. A fast rejection still counts as fast. Check the separate error panel for correctness.

The [rule](../deploy/monitoring.yaml) evaluates every 15 seconds. Query `churn:predict_fast_fraction:5m` in Prometheus. A value below 0.95 with at least 100 estimated requests in the window starts a pending warning. After one continuous minute it fires as `ChurnLatencyBudgetExceeded`. Idle windows are undefined and low traffic suppresses the alert. This lab uses a short window for demonstration. No external notification receiver is configured.

Under load, compare the dashboard's one-minute p95 with the five-minute ratio. Check `kubectl -n churn top pods`, readiness and HPA events. If a release caused the regression, revert its image commit in Git. If CPU is saturated, check available node capacity before increasing the HPA ceiling. Verify that the ratio recovers and the alert clears. A live test may stay within budget. Use the synthetic rule test in this directory to demonstrate the threshold separately.
## Experimental Observations

During the load test, the p95 prediction latency reached
approximately 240 ms before decreasing.

The SLO requires at least 95% of prediction requests to
complete within 100 ms over a rolling five-minute window.

A temporary latency spike alone does not confirm an SLO
violation. The five-minute success ratio, request volume
and alert duration must also be evaluated.