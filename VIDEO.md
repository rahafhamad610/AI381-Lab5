# Recording plan · target 7 minutes

Rehearse with [WINDOWS.md](WINDOWS.md). Use your own face and voice throughout. Record alone, in Arabic or English, as one 5–8 minute MP4, at least 720p, terminal font 14 pt or larger. Say each checkpoint label aloud and leave each result on screen for at least five seconds. Log in before recording and keep tokens, passwords and clipboard history hidden. State that you used the AI381 Lab 5 starter.

| Time | Checkpoint | Evidence and explanation |
|---|---|---|
| 0:00–0:30 | 0 · Identity | Start on your e-learning profile with name and ID visible for at least five seconds. Show your face and say your name, ID, lab and date. Run the command below with your own ID. |
| 0:30–1:20 | 1 · Manifests | Show ready pods, deployment probes, requests and limits, non-root UID, dropped capabilities, Service, Gateway and HTTPRoute. Explain why a slow startup is different from a failed readiness check. |
| 1:20–3:10 | 2 · GitOps | Show the source SHA, successful CI, published tag, promotion commit, Argo revision and health version. Show the bad readiness revision, 404 event, old pod serving and Git revert. Confirm recovery. |
| 3:10–4:30 | 3 · Load | Start k6. Compare initial and increased replica counts, CPU and the four Grafana panels. Point to the 60m target and explain why scaling down takes time. |
| 4:30–5:15 | 4 · SLO | Show the measured ratio and actual alert state. Explain 95% within 100 ms, five-minute window, minimum 100 requests and one-minute delay. |
| 5:15–6:10 | 5 · Drift and cost | Open the HTML report, explain the deliberate changes and control feature, then show the AKS calculation and single-node availability trade-off. |
| 6:10–7:00 | 6 · Reflection | Describe an actual observation, why it happened, and a trade-off. Compare the failed revision with a working one. Discuss what you would measure before changing CPU limits or retraining. |

```bash
echo "AI381 <StudentID> $(date)"
```

Replace the placeholder when recording. Keep your identity information out of Git. If CI or reconciliation takes longer, show real saved job logs, Argo history and terminal evidence from the rehearsal alongside live state. Never claim an alert fired or the HPA scaled without evidence.

Name the file `StudentID_FirstName_LastName_Lab5.mp4` using your JUST details and no spaces. Submit one video and the accessible GitHub link through **AI381 MLOps → Assignments → Lab 5 → Add work → Turn in** in Microsoft Teams. Check the assignment page for the current deadline.
