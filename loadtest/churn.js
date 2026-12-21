import http from "k6/http";
import { check, sleep } from "k6";

const base = __ENV.BASE_URL || "http://127.0.0.1:8080";
// Monitor autoscaling during the load test using:
// kubectl -n churn get hpa -w
//
// Observed results during the lab experiment:
// Initial replicas: 1
// Scaling under load: 1 -> 2 -> 4
// Replicas after traffic decreased: 1
// Peak throughput: approximately 110 requests per second.
export const options = {
  vus: Number(__ENV.VUS || 12),
  duration: __ENV.DURATION || "3m",
  thresholds: { checks: ["rate>0.99"], http_req_failed: ["rate<0.01"] },
};

const customers = [
  [2, 110, "month-to-month", "fiber", 6],
  [60, 40, "two-year", "dsl", 0],
  [24, 75, "one-year", "fiber", 2],
  [5, 45, "month-to-month", "none", 1],
].map(([tenure_months, monthly_charges, contract, internet_service, support_calls]) =>
  JSON.stringify({ tenure_months, monthly_charges, contract, internet_service, support_calls })
);

export default function () {
  const body = customers[(__VU + __ITER) % customers.length];
  const r = http.post(base + "/predict", body, {
    headers: { "Content-Type": "application/json" }, timeout: "5s",
  });
  check(r, {
    "valid prediction": (res) => {
      if (res.status !== 200) return false;
      const p = res.json("churn_probability");
      return typeof p === "number" && p >= 0 && p <= 1;
    },
  });
  sleep(0.05);
}
