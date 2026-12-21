# Monthly AKS estimate

**About USD 186 per month** for one continuously running Linux node in East US, pay-as-you-go, AKS Free control plane. This is a planning estimate with illustrative unit prices. No Azure resources were provisioned.

| Item | Assumption | USD/month |
|---|---|---:|
| Control plane | AKS Free, no uptime SLA | 0.00 |
| System node running lab workloads | 1 Standard_D4s_v5, 4 vCPU, 16 GiB at $0.192/hour × 730 hours | 140.16 |
| Managed OS disk | 128 GiB Standard SSD E10, assumed flat rate | 9.60 |
| Standard Load Balancer | First five rules at $0.025/hour × 730 | 18.25 |
| Standard public IPv4 | $0.005/hour × 730 | 3.65 |
| Load balancer data | 20 GB × $0.005/GB | 0.10 |
| Optional Azure Monitor logs | 5 billed GB × $2.76/GB | 13.80 |
| **Total** | **$171.76 without optional logs** | **185.56** |

Use one shared node pool for Argo CD, Traefik, Prometheus, Grafana and one to four API replicas. At four replicas the API requests 400m CPU and 1 GiB in total, with limits of two CPUs and 2 GiB. The HPA changes pod count within the node, so those changes alone add no VM charge. A second identical node and disk would add $149.76/month. A single node saves money but cannot tolerate a node outage.

Assume a public Traefik LoadBalancer in AKS in place of the laptop port-forward, free public GHCR pulls, two-day ephemeral Prometheus retention, outbound traffic within the free allowance, and no separate database, NAT gateway, persistent monitoring disks, taxes, support or discounts. The optional logs line assumes ingestion after allowances. Replace the estimates with a dated quote before budgeting.

Check rates in the [Azure calculator](https://azure.microsoft.com/pricing/calculator/), [AKS tiers](https://azure.microsoft.com/pricing/details/kubernetes-service/), [Linux VMs](https://azure.microsoft.com/pricing/details/virtual-machines/linux/), [disks](https://azure.microsoft.com/pricing/details/managed-disks/), [load balancing](https://azure.microsoft.com/pricing/details/load-balancer/), [IP addresses](https://azure.microsoft.com/pricing/details/ip-addresses/) and [Monitor](https://azure.microsoft.com/pricing/details/monitor/).
