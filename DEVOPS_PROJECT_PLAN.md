# Krypt Cloud-Native DevOps Platform — Complete Project Plan

> **Goal:** Build a **production-grade, fully automated, event-driven GitOps platform** in a **fresh repository** using the **Krypt** microservices application (`frontend`, `auth`, `diary`, `streak`, PostgreSQL, Redis, RabbitMQ) as the application base, running on a **Hybrid VMware (K3s) + LocalStack** setup—engineered specifically to fit comfortably on a **16 GB RAM laptop** at **\$0 cloud cost**.

---

## 1. System Architecture

This hybrid design combines **real Linux virtual machines** (VMware Workstation) for compute, networking, and Kubernetes with **LocalStack** for AWS cloud services (S3, Secrets Manager, IAM).

```mermaid
flowchart TB
    subgraph Dev["Developer & CI/CD"]
        GH["GitHub Repo"] --> GHA["GitHub Actions DevSecOps CI\n(Lint, Syft SBOM, Trivy, Cosign Sign)"]
        GHA --> GHCR["GHCR Container Registry\n(Signed Immutable SHA Tags + SBOM)"]
        GHA -. "Update Image Tag" .-> GH
    end

    subgraph Host["Host Laptop (Linux, 16 GB RAM)"]
        LS["LocalStack (Docker)\nS3 Backups | S3 TF State\nSecrets Manager | IAM"]
    end

    subgraph VMware["VMware Workstation Private Network (192.168.56.0/24)"]
        subgraph CP["VM 1: k3s-control (2.5 GB RAM, 2 vCPU)"]
            K3S_S["K3s Control Plane"]
            ARGO["ArgoCD (GitOps)"]
            ESO["External Secrets Operator"]
            KEDA["KEDA Operator"]
            KYV["Kyverno (Verify Cosign Signatures)"]
        end

        subgraph WK["VM 2: k3s-worker-1 (4.0 GB RAM, 2 vCPU)"]
            ING["Traefik / Nginx Ingress + TLS"]
            FE["frontend (HPA)"]
            AUTH["auth-service (HPA)"]
            DIARY["diary-service (HPA)"]
            STREAK["streak-service (KEDA)"]
            PG[("PostgreSQL + Backup CronJob")]
            RED[("Redis")]
            RMQ[("RabbitMQ")]
            OBS["Prometheus + Grafana + Loki + Alertmanager"]
        end
    end

    GH --> ARGO
    GHCR --> WK
    ARGO --> WK
    ESO -- "Sync Secrets" --> LS
    PG -- "Encrypted pg_dump" --> LS
    ING --> FE & AUTH & DIARY
    DIARY --> RMQ
    KEDA -. "Monitors Queue Depth" .-> RMQ
    KEDA -. "Scales Replicas" .-> STREAK
    RMQ --> STREAK
    STREAK --> RED & PG
    AUTH & DIARY --> PG
```

---

## 2. Resource Budget (Tuned for 16 GB Host)

Host specs verified: **14 GiB usable RAM** (~7.8 GiB free) + **23 GiB swap**, with `docker`, `terraform`, `ansible`, `kubectl`, `helm`, `aws`, and `vmrun` already installed.

### Host & VM Sizing

| Node / Component | OS / Runtime | RAM | vCPU | Disk (Thin) | Static IP (Example) |
| :--- | :--- | :---: | :---: | :---: | :--- |
| **LocalStack** | Docker (`s3,secretsmanager,iam,sts`) | ~0.5 GB | Shared | 2 GB | `<host-vmnet-ip>:4566` |
| **VM 1: `k3s-control`** | Ubuntu 24.04 Server Minimal (headless) | **2.5 GB** | 2 | 20 GB | `192.168.56.10` |
| **VM 2: `k3s-worker-1`** | Ubuntu 24.04 Server Minimal (headless) | **4.0 GB** | 2 | 25 GB | `192.168.56.11` |
| **Total Platform** | | **~7.0 GB** | 4 | 47 GB | |

### Kubernetes Pod Memory Limits (Worker Node Protection)

Every deployment will enforce explicit `requests` and `limits` so no single service can OOM-kill the node:

| Workload | Memory Request | Memory Limit | Scaling Strategy |
| :--- | :---: | :---: | :--- |
| `frontend-service` | 128 Mi | 256 Mi | HPA (CPU 70%, 1–3 replicas) |
| `auth-service` | 96 Mi | 192 Mi | HPA (CPU 70%, 1–3 replicas) |
| `diary-service` | 96 Mi | 192 Mi | HPA (CPU 70%, 1–3 replicas) |
| `streak-service` | 96 Mi | 192 Mi | **KEDA** (RabbitMQ queue, 1–5 replicas) |
| `postgres` | 128 Mi | 384 Mi | StatefulSet + PVC |
| `redis` | 64 Mi | 128 Mi | Deployment + PVC |
| `rabbitmq` | 192 Mi | 384 Mi | StatefulSet + PVC |
| `Prometheus + Grafana + Loki` | 450 Mi | 1024 Mi | Tuned 24h retention, 30s scrape |

---

## 3. Target Repository Structure (New Repo)

```text
krypt-devops-platform/
├── services/                         # Copied from daily_diary_micro-serviced/services/
│   ├── auth/                         # Hardened multi-stage Dockerfile + /metrics + /health
│   ├── diary/
│   ├── streak/
│   └── frontend/
├── infra/
│   ├── localstack/
│   │   ├── docker-compose.yml        # LocalStack (S3, Secrets Manager, IAM, STS)
│   │   └── bootstrap-state.sh        # Creates TF remote state S3 bucket
│   ├── terraform/
│   │   ├── main.tf                   # Root module calling child modules
│   │   ├── backend.tf                # Remote S3 state on LocalStack
│   │   ├── variables.tf / outputs.tf
│   │   └── modules/
│   │       ├── s3-backups/           # Versioned backup bucket + lifecycle rules
│   │       ├── secrets/              # AWS Secrets Manager (DB, JWT, RabbitMQ)
│   │       └── iam/                  # Least-privilege ESO & Backup credentials
│   ├── vmware/
│   │   └── vm-ctl.sh                 # vmrun wrapper: start, stop, snapshot, revert, status
│   └── ansible/
│       ├── ansible.cfg
│       ├── inventory/hosts.ini
│       ├── playbooks/
│       │   ├── site.yml              # Full end-to-end cluster bootstrap
│       │   └── harden.yml            # OS security baseline
│       └── roles/
│           ├── common/               # UFW, SSH hardening, sysctl, swap/cgroups
│           ├── k3s-server/           # Control plane install + kubeconfig fetch
│           └── k3s-agent/            # Worker node join + labels
├── gitops/
│   ├── apps/
│   │   └── krypt/                    # Helm chart for Krypt microservices + data layer
│   │       ├── Chart.yaml
│   │       ├── values.yaml           # Shared defaults
│   │       ├── values-staging.yaml   # Staging overrides
│   │       ├── values-prod.yaml      # Prod overrides (HPA, KEDA, PDB, NetPol)
│   │       └── templates/
│   ├── platform/                     # Cluster add-ons managed by ArgoCD
│   │   ├── external-secrets/         # ESO + ClusterSecretStore (LocalStack)
│   │   ├── keda/                     # KEDA operator
│   │   ├── kyverno/                  # Supply-chain image verification & pod security policies
│   │   ├── observability/            # kube-prometheus-stack, Loki, Promtail, dashboards
│   │   └── cert-manager/             # Self-signed CA + TLS issuers
│   └── argocd/
│       ├── root-app.yaml             # App-of-Apps bootstrap manifest
│       └── applications/             # ArgoCD Application CRDs (staging, prod, platform)
├── ops/
│   ├── backups/
│   │   └── restore-db.sh             # Tested S3 download + decrypt + pg_restore script
│   ├── loadtest/
│   │   └── krypt-load.js             # k6 script to trigger HPA & KEDA scaling
│   └── runbooks/
│       ├── disaster-recovery.md      # RPO/RTO & DB restore procedure
│       └── incident-response.md      # Alert triage & rollback steps
├── .github/
│   └── workflows/
│       ├── ci-app.yml                # Build, test, Trivy CVE scan, push to GHCR
│       └── ci-infra.yml              # Terraform validate/fmt, Checkov, Helm lint, Ansible lint
├── .gitignore
└── README.md
```

---

## 4. Detailed 6-Phase Execution Plan

### Phase 0 — New Repo Initialization & App Import
**Objective:** Start cleanly in a brand-new folder and Git repository.
- Create the new project directory and initialize Git (`git init -b main`).
- Copy only the clean application base (`services/` and `init-db.sql`) from `daily_diary_micro-serviced`.
- Add strict `.gitignore` rules for `.tfstate`, kubeconfigs, `.env`, SSH keys, and `node_modules/`.
- Push initial commit to a new GitHub repository.
- **Verification:** Clean `git status` on `main` with only the app base and project plan committed.

---

### Phase 1 — Hybrid Infrastructure Provisioning (LocalStack + Terraform + VMware + Ansible)
**Objective:** Stand up real, repeatable infrastructure with zero manual server setup.

1. **Step 1A: LocalStack + Modular Terraform**
   - Create `infra/localstack/docker-compose.yml` running `localstack/localstack:latest` with persistent volume and only `s3,secretsmanager,iam,sts` enabled.
   - Bootstrap an S3 bucket (`krypt-tf-state`) for Terraform remote state.
   - Write 3 clean Terraform modules:
     - `s3-backups`: Bucket `krypt-pg-backups` with versioning and 7-day lifecycle expiry.
     - `secrets`: Secrets Manager entries (`krypt/prod/postgres`, `krypt/prod/jwt`, `krypt/prod/rabbitmq`) using `random_password` (zero hardcoded passwords).
     - `iam`: Least-privilege IAM policies & keys for ESO (read-only secrets) and Backup CronJob (put-object to backup bucket).
   - **Verification:** `terraform plan` shows zero drift; `aws --endpoint-url=http://localhost:4566 s3 ls` and `secretsmanager list-secrets` return all created resources.

2. **Step 1B: VMware 2-Node Cluster Provisioning (Terraform + `vmrest`)**
   - Create 1 golden headless Ubuntu 24.04 Server template VM with SSH key auth + `open-vm-tools`.
   - Enable VMware Workstation's local REST API (`vmrest`) and write a Terraform `vmware-cluster` module using the `elsudano/vmworkstation` provider to declaratively clone `k3s-control` (2.5 GB, 2 vCPU) and `k3s-worker-1` (4.0 GB, 2 vCPU), power them on, read their IPs, and auto-generate `infra/ansible/inventory/hosts.ini` via `local_file`.
   - **Verification:** `terraform apply` provisions both VMs cleanly, passwordless SSH works from host to both VMs, and both VMs can reach `http://<host-ip>:4566/_localstack/health`.

3. **Step 1C: Ansible Hardening & K3s Bootstrap**
   - `roles/common`: Disable root/password SSH, configure UFW firewall rules (22, 6443, 80, 443, Flannel VXLAN 8472/udp, kubelet 10250), tune kernel `sysctl`, install `open-iscsi`/`curl`.
   - `roles/k3s-server`: Install K3s control plane, copy and rewrite kubeconfig to `~/.kube/krypt-config` on your host.
   - `roles/k3s-agent`: Join `k3s-worker-1` to the cluster and label it `node-role.kubernetes.io/worker=true`.
   - **Verification:** `kubectl get nodes` from your host shows both `k3s-control` and `k3s-worker-1` in `Ready` state; re-running `ansible-playbook` is 100% idempotent (`changed=0`).

---

### Phase 2 — Container Hardening & Supply-Chain Security CI Pipeline
**Objective:** Make every container secure, minimal, scanned, attested, and cryptographically signed before deployment.

- Refactor Dockerfiles for `auth`, `diary`, `streak`, and `frontend`:
  - Multi-stage builds (builder stage -> minimal runtime stage).
  - Non-root user (`USER node` / UID `1001`).
  - Explicit `HEALTHCHECK` and pinned base image tags.
- Ensure every backend service exposes `/health` (readiness/liveness) and `/metrics` (Prometheus).
- Create **`.github/workflows/ci-app.yml`** (Supply-Chain Inspector Pipeline):
  - Path-filtered matrix build (only rebuilds changed microservices).
  - Lint & TypeScript build check.
  - **Hadolint** Dockerfile linting.
  - **Syft** SBOM generation (`spdx-json`) for every built microservice image.
  - **Trivy** container image & SBOM CVE scan (fails pipeline on `CRITICAL` vulnerabilities).
  - Push immutable `sha-<short-sha>` tagged images to **GHCR**.
  - **Cosign** cryptographic signing of pushed images + attaching the SPDX SBOM attestation to GHCR.
  - Auto-commit updated image tag to `gitops/apps/krypt/values-staging.yaml` (GitOps trigger).
- Create **`.github/workflows/ci-infra.yml`**:
  - `terraform fmt -check` + `terraform validate`.
  - **Checkov** IaC security scan on Terraform & Kubernetes manifests (later upgradeable to call a separate reusable `infra-compliance-pipeline` workflow).
  - `helm lint` + `ansible-lint`.
- **Verification:** Green GitHub Actions run pushing hardened, Cosign-signed images + SBOM attestations to GHCR, verified via `cosign verify`.

---

### Phase 3 — GitOps Continuous Delivery & External Secrets
**Objective:** Zero manual `kubectl apply` and zero plaintext secrets in Git.

- Build a reusable **Helm chart** (`gitops/apps/krypt/`) covering:
  - `frontend`, `auth`, `diary`, `streak` Deployments + Services + Ingress (with TLS via `cert-manager`).
  - `postgres` & `rabbitmq` StatefulSets with PersistentVolumeClaims, plus `redis`.
  - `values-staging.yaml` and `values-prod.yaml` for clean multi-environment promotion.
- Install **ArgoCD** on `k3s-control` and bootstrap the **App-of-Apps** (`gitops/argocd/root-app.yaml`) managing:
  - `krypt-staging` namespace
  - `krypt-prod` namespace
  - `platform-*` add-ons (ESO, KEDA, Observability)
- Deploy **External Secrets Operator (ESO)**:
  - Configure `ClusterSecretStore` pointing to your host's LocalStack Secrets Manager (`http://<host-ip>:4566`).
  - Create `ExternalSecret` resources that automatically generate K8s Secrets for `DATABASE_URL`, `JWT_SECRET`, and `RABBITMQ_URL`.
- **Verification:**
  - ArgoCD UI shows all apps `Synced` & `Healthy`.
  - Rotating a secret in LocalStack automatically updates the Kubernetes Secret.
  - Krypt web app is accessible over HTTPS (`https://krypt.local`) and end-to-end encrypted diary creation + streak calculation works.

---

### Phase 4 — Auto-Scaling (HPA + KEDA), Zero-Trust Networking & Supply-Chain Enforcement
**Objective:** Make Krypt dynamically elastic, locked down at the network/pod layer, and protected against unsigned/tampered images.

- **HPA:** Configure Horizontal Pod Autoscalers on `frontend`, `auth`, and `diary` (scale 1 -> 3 on 70% CPU).
- **KEDA (Key Portfolio Differentiator):**
  - Install KEDA via ArgoCD.
  - Create a `ScaledObject` targeting `streak-service` using the **RabbitMQ trigger** on the `diary.entry.saved` queue (scale up 1 pod per 10 queued messages, up to 5 replicas, scale back down after cooldown).
- **Supply-Chain Admission Control (Kyverno + Cosign):**
  - Install **Kyverno** (~150 MiB on `k3s-control`) via ArgoCD.
  - Enforce a `ClusterPolicy` (`verify-krypt-images`) in `krypt-prod` that verifies **Cosign** signatures against our GHCR images and **blocks any unsigned or `:latest` image**.
  - Enforce baseline pod security policies (disallow privileged pods, require non-root, require resource limits).
- **Zero-Trust `NetworkPolicies`:**
  - Default-deny all ingress in `krypt-prod`.
  - Allow Ingress controller -> `frontend`, `auth`, `diary`.
  - Allow `auth`, `diary`, `streak` -> `postgres` (5432).
  - Allow `diary`, `streak` -> `rabbitmq` (5672).
  - Allow `streak` -> `redis` (6379).
  - Allow Prometheus -> `/metrics` ports only.
- **Resilience & Pod Security:**
  - `PodDisruptionBudgets` (`minAvailable: 1`) for core services.
  - `securityContext`: `runAsNonRoot: true`, `allowPrivilegeEscalation: false`, `capabilities.drop: ["ALL"]`.
- **Verification:**
  - Attempt to deploy an unsigned test image into `krypt-prod` and confirm **Kyverno rejects it** at admission time.
  - Test blocked cross-pod traffic (e.g., `frontend` cannot reach `postgres` directly) and verify KEDA `ScaledObject` status is `READY=True`.

---

### Phase 5 — Full-Stack Observability, Golden Signals & Alerting
**Objective:** Production-grade visibility into both infrastructure and application health.

- Deploy **`kube-prometheus-stack`** (Prometheus + Grafana + Alertmanager + Node Exporter + kube-state-metrics) tuned for low memory (24h retention, 30s scrape).
- Deploy **Loki + Promtail** for centralized pod log aggregation.
- Enable **PostgreSQL Exporter** and **RabbitMQ Prometheus plugin** (built into RabbitMQ 3.x).
- Provision 3 custom Grafana dashboards as code (JSON ConfigMaps):
  1. **Krypt Golden Signals:** Request rate, P95 latency, 5xx error rate, CPU/memory saturation per microservice.
  2. **Event-Driven Scaling:** RabbitMQ queue depth vs. `streak-service` replica count (KEDA proof).
  3. **Cluster & Data Layer:** Node CPU/RAM, Postgres connections, Redis hit rate.
- Configure **Alertmanager** rules + real webhook receiver (Discord or Slack):
  - `HighErrorRate` (> 5% 5xx for 2m)
  - `PodCrashLooping`
  - `RabbitMQQueueBacklog` (> 50 messages for 3m)
  - `NodeMemoryPressure` (> 85%)
- **Verification:** Trigger a test alert (e.g., scale a pod to a broken image or flood RabbitMQ) and verify the alert fires to your Discord/Slack webhook.

---

### Phase 6 — Disaster Recovery, Load Testing & Chaos Proof
**Objective:** Prove everything works under stress and document real metrics for interviews.

- **Automated S3 Backups:**
  - Kubernetes `CronJob` running `pg_dump | gzip | openssl enc` and uploading timestamped backups to LocalStack S3 (`s3://krypt-pg-backups/prod/`).
  - Write and test `ops/backups/restore-db.sh` (drop table -> restore from S3 -> verify diary entries intact) and record your actual **RTO** and **RPO**.
- **Load Testing (`k6`):**
  - Run `ops/loadtest/krypt-load.js` simulating concurrent user logins + rapid diary saves.
  - Capture Grafana screenshots showing:
    - Request throughput & P95 latency staying healthy
    - RabbitMQ queue spiking -> **KEDA scaling `streak-service` from 1 -> 5 pods** -> queue draining -> scaling back down
    - **HPA scaling `diary-service`** under CPU load
- **Chaos Drills:**
  - Drill 1: Delete `diary-service` pod during active `k6` load -> verify zero failed requests.
  - Drill 2: Pause/reboot `k3s-worker-1` via `vmrun` -> verify ArgoCD + K3s self-heal every pod cleanly on recovery.
- **Documentation & Runbooks:**
  - Write `ops/runbooks/disaster-recovery.md` and `ops/runbooks/incident-response.md`.
  - Update root `README.md` with architecture diagram, screenshots, benchmark numbers, and one-command setup instructions.

---

## 5. Portfolio & Interview Deliverables (Definition of Done)

By the end of Phase 6, you will have concrete, demonstrable proof for your resume and interviews:
- **Live Architecture:** Multi-node K3s cluster on VMware + AWS services on LocalStack provisioned via Terraform & Ansible.
- **Supply-Chain Security Proof:** SPDX SBOMs + Cosign-signed GHCR images + live demo of Kyverno rejecting an unsigned pod in `krypt-prod`.
- **Resume-Ready Metrics:** Documented k6 RPS/latency benchmarks, KEDA scale-out time, Trivy CVE reduction, and measured Postgres S3 restore RTO.
- **Screenshots & Artifacts:** ArgoCD App-of-Apps sync view, Grafana Golden Signals + KEDA scaling graph, Alertmanager notification, and GitHub Actions DevSecOps pipeline pass.
- **Follow-Up Project Hook:** Build `infra-compliance-pipeline` as a separate repo (OPA/Rego + Conftest + Checkov + scheduled Terraform drift detection) and connect it to `krypt-devops-platform` via a reusable GitHub Actions workflow (`workflow_call`).
