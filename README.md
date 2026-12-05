# Kubernetes Security & Reliability Lab

A hands-on project that deploys a microservice on Kubernetes, proves it's vulnerable, hardens it, and adds monitoring and CI scanning.

The goal: demonstrate the full lifecycle of securing a Kubernetes workload — from an insecure default state to a hardened, monitored, and continuously scanned deployment.

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     kind cluster (3 nodes)                   │
│                                                             │
│  ┌─────────────── shop namespace ───────────────┐           │
│  │                                               │           │
│  │   ┌─────────┐    ClusterIP    ┌───────────┐  │           │
│  │   │  web x2 │◄───────────────►│  db (PG)  │  │           │
│  │   │  :8000  │    Service      │  :5432    │  │           │
│  │   └─────────┘                 └───────────┘  │           │
│  │        ▲                           ▲         │           │
│  │        │ NetworkPolicy: allow      │ NetworkPolicy:      │
│  │        │ ingress on 8000           │ allow only from web │
│  │        │                           │ on 5432             │
│  │   deny-all (default)                          │           │
│  └───────────────────────────────────────────────┘           │
│                                                             │
│  ┌─── attacker namespace ───┐  ┌─── monitoring namespace ──┐│
│  │  Pod Security: restricted │  │  Prometheus + Grafana     ││
│  │  (root pods rejected)     │  │  (kube-prometheus-stack)  ││
│  └───────────────────────────┘  └───────────────────────────┘│
└─────────────────────────────────────────────────────────────┘

CI: GitHub Actions → docker build → Trivy scan (fail on CRITICAL)
```

## What's inside

**Application** — a Flask API backed by PostgreSQL. The web tier runs as a Deployment (2 replicas) and the database as a StatefulSet with persistent storage. Both live in the `shop` namespace and communicate over Kubernetes Services.

**Attack baseline** — an `attack.sh` script that runs four attacks from an `attacker` namespace against the shop workload:

| #   | Attack                                  | What it tests                      |
| --- | --------------------------------------- | ---------------------------------- |
| 1   | Direct DB access from another namespace | Network segmentation               |
| 2   | Read Secrets via the Kubernetes API     | RBAC / Secret access control       |
| 3   | List pods using a service account token | Service account permissions        |
| 4   | Deploy a root container                 | Pod Security Standards enforcement |

Before hardening: **4/4 attacks succeed**. After hardening: **0/4**.

**Hardening measures applied:**

- **NetworkPolicy** — default deny-all ingress in `shop`, then selective allow rules: web pods accept traffic on port 8000 from anywhere, db pods accept traffic on port 5432 only from web pods
- **RBAC cleanup** — removed overly permissive ClusterRoleBinding that gave all service accounts cluster-wide read access
- **Pod Security Standards** — `restricted` enforcement on the attacker namespace, blocking root containers, privilege escalation, and dangerous capabilities
- **Container security context** — `runAsNonRoot`, `allowPrivilegeEscalation: false`, `drop: ["ALL"]` capabilities, `seccompProfile: RuntimeDefault`

**Monitoring** — Prometheus and Grafana deployed via Helm (`kube-prometheus-stack`). Provides cluster-wide metrics including pod resource usage, network traffic, and node health.

**CI scanning** — GitHub Actions workflow that builds the Docker image and scans it with Trivy on every push. The pipeline fails on CRITICAL vulnerabilities.

## Running it

Prerequisites: Docker, [kind](https://kind.sigs.k8s.io/), kubectl, [Helm](https://helm.sh/)

```bash
# 1. Create the cluster (1 control-plane, 2 workers) with Calico CNI
./setup-cluster.sh

# 2. Build and load the app image
docker build -t shop-api:0.2 ./app
kind load docker-image shop-api:0.2 --name lab

# 3. Create namespaces and secrets
kubectl apply -f manifests/base/namespaces.yaml
kubectl create secret generic db-credentials \
  -n shop \
  --from-literal=POSTGRES_USER=shopapp \
  --from-literal=POSTGRES_PASSWORD=changeme

# 4. Deploy the application
kubectl apply -f manifests/base/db.yaml
kubectl apply -f manifests/base/web-deployment.yaml
kubectl apply -f manifests/base/web-service.yaml

# 5. Run the attack baseline (expect 4/4 pass before hardening)
./attack.sh

# 6. Apply hardening
kubectl apply -f manifests/hardening/
kubectl label ns attacker \
  pod-security.kubernetes.io/enforce=restricted --overwrite

# 7. Run attacks again (expect 0/4 pass)
./attack.sh

# 8. Install monitoring
helm repo add prometheus-community \
  https://prometheus-community.github.io/helm-charts
helm install monitoring prometheus-community/kube-prometheus-stack \
  -n monitoring --create-namespace
kubectl port-forward svc/monitoring-grafana -n monitoring 3000:80
```

## Repo structure

```
├── app/
│   ├── Dockerfile
│   ├── app.py
│   └── requirements.txt
├── manifests/
│   ├── base/
│   │   ├── namespaces.yaml
│   │   ├── db.yaml                # StatefulSet + headless Service
│   │   ├── web-deployment.yaml    # Deployment with securityContext
│   │   ├── web-service.yaml       # ClusterIP Service
│   │   └── attacker-pod.yaml
│   └── hardening/
│       ├── deny-all-shop.yaml     # Default deny ingress
│       ├── allow-web.yaml         # Allow ingress to web on 8000
│       └── allow-db.yaml          # Allow ingress to db from web only
├── .github/
│   └── workflows/
│       └── scan.yaml              # Trivy container scan
├── attack.sh                      # Attack scoreboard script
├── setup-cluster.sh               # kind cluster + Calico setup
├── kind-config.yaml
└── ROADMAP.md
```

## Screenshots

### After hardening

![0/4 attacks blocked](screenshots/attack-hardened.png)

### Grafana — cluster monitoring

![Grafana dashboard](screenshots/grafana-monitoring.png)

![Grafana pod resources](screenshots/grafana-pods.png)

## Tools and technologies

Kubernetes (kind), Docker, Calico CNI, Helm, Prometheus, Grafana, Trivy, GitHub Actions, Flask, PostgreSQL, Python
