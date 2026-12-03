# Roadmap

- [x] Stage 0: Docker basics (Docker running, images and containers understood)
- [x] Stage 1a: kind cluster (1 control plane, 2 workers) with Calico CNI
- [x] Stage 1b: first pods running in the cluster
- [x] Stage 2: app in a `shop` namespace (Postgres StatefulSet, rolling update, rollback)
- [ ] Stage 3: Services, Ingress, Secrets, probes, requests and limits
- [ ] Stage 4: attack baseline (attack.sh against the weak setup)
- [ ] Stage 5: lock it down (NetworkPolicy, RBAC, ServiceAccount, securityContext)
- [ ] Stage 6: reliability (PDB, node drain, HPA)
- [ ] Stage 7: Helm, Prometheus and Grafana
- [ ] Stage 8: CI scanning with Trivy
- [ ] Stage 9 (optional): EKS with Terraform
