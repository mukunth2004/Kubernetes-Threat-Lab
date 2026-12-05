* [x] Stage 0: Docker basics (Docker running, images and containers understood)
* [x] Stage 1a: kind cluster (1 control plane, 2 workers) with Calico CNI
* [x] Stage 1b: first pods running in the cluster
* [x] Stage 2: app in a `shop` namespace (Flask web app, Postgres StatefulSet, web-to-db connection)
* [x] Stage 3: Services (headless for db, ClusterIP for web), Secrets
* [x] Stage 4: attack baseline (attack.sh — 4/4 succeed against weak setup)
* [x] Stage 5: lock it down (NetworkPolicy, RBAC, ServiceAccount, securityContext)
* [ ] Stage 6: reliability (PDB, node drain, HPA, probes, resource requests/limits)
* [ ] Stage 7: Helm, Prometheus and Grafana
* [ ] Stage 8: CI scanning with Trivy
* [ ] Stage 9 (optional): EKS with Terraform
