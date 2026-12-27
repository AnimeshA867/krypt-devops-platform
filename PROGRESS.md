# PROGRESS

**Current ticket:** `1.2` (Verified — pending PR merge)
**Branch:** `1.2/Terraform-AWS-Modules`

## Workflow Rule

Branch `<milestone>.<task>/<Short-Title>` from up-to-date `main` -> build & verify -> update this file with evidence -> commit -> push -> PR -> merge -> `git checkout main && git pull`. No next ticket until the current PR is merged.

---

## Milestone 1: Hybrid Infrastructure Foundation (LocalStack + Terraform + VMware + Ansible)

- [x] 1.1 Repo init, `.gitignore`, `pre-commit` + `gitleaks`, LocalStack (`s3,secretsmanager,iam,sts`) + TF remote state bootstrap
- [x] 1.2 Modular Terraform (`s3-backups`, `secrets`, least-privilege `iam`) using remote S3 state on LocalStack
- [ ] 1.3 VMware golden Ubuntu 24.04 Server template + Terraform (`elsudano/vmworkstation` via `vmrest`) cloning `k3s-control` & `k3s-worker-1` and auto-generating Ansible `inventory/hosts.ini`
- [ ] 1.4 Idempotent Ansible playbooks: OS hardening (UFW, SSH, sysctl) + K3s control-plane/worker bootstrap + host `kubeconfig`

## Milestone 2: Hardened Containers & Supply-Chain Security CI

- [ ] 2.1 Hardened multi-stage, non-root, digest-pinned Dockerfiles + `/health` & `/metrics` endpoints (`auth`, `diary`, `streak`, `frontend`)
- [ ] 2.2 Hardened GitHub Actions CI (`ci-app.yml`): SHA-pinned Actions, least-privilege permissions, Gitleaks, Hadolint, Semgrep, Checkov, Trivy + `.trivyignore.yaml` validator
- [ ] 2.3 Immutable `ghcr.io@sha256` push, Syft CycloneDX SBOM, Cosign keyless OIDC signing + Rekor, `deploy-verify` gate, and `ci-infra.yml`

## Milestone 3: GitOps Delivery (ArgoCD + Helm) & External Secrets

- [ ] 3.1 Krypt Helm chart (`gitops/apps/krypt/`) with `values-staging.yaml`, `values-prod.yaml`, probes, resource limits, StatefulSets, and TLS Ingress
- [ ] 3.2 ArgoCD installation + App-of-Apps (`root-app.yaml`) managing `platform`, `krypt-staging`, and `krypt-prod`
- [ ] 3.3 External Secrets Operator (ESO) + `ClusterSecretStore` syncing secrets from LocalStack Secrets Manager (zero secrets in Git)

## Milestone 4: Auto-Scaling (HPA + KEDA), Zero-Trust & Supply-Chain Enforcement

- [ ] 4.1 HPA (`frontend`, `auth`, `diary`) + KEDA `ScaledObject` scaling `streak-service` on RabbitMQ queue depth
- [ ] 4.2 Kyverno admission controller verifying Cosign keyless OIDC signatures in `krypt-prod` (blocking unsigned/`:latest` pods) + Pod Security Standards
- [ ] 4.3 Default-deny `NetworkPolicies` (least-privilege pod-to-pod traffic) + `PodDisruptionBudgets` + hardened `securityContext`

## Milestone 5: Full-Stack Observability, Golden Signals & Alerting

- [ ] 5.1 Memory-tuned `kube-prometheus-stack` + Loki + Promtail + Postgres/RabbitMQ exporters via ArgoCD
- [ ] 5.2 Grafana dashboards-as-code (Golden Signals, RabbitMQ/KEDA scaling, Cluster & Data Layer) + Alertmanager webhook alerts (Discord/Slack)

## Milestone 6: Disaster Recovery, Load Testing, Chaos & Portfolio Evidence

- [ ] 6.1 Automated encrypted Postgres S3 backup `CronJob` + tested `restore-db.sh` with measured RTO/RPO
- [ ] 6.2 `k6` load test proving live HPA + KEDA scaling in Grafana + Chaos drills (pod kill + worker VM reboot recovery)
- [ ] 6.3 Red-team proof (Kyverno unsigned pod block, NetworkPolicy isolation), Runbooks (`disaster-recovery.md`, `incident-response.md`), and portfolio `README.md`

---

## Decisions / Evidence

- **Ticket 1.1 (`1.1/LocalStack-TF-State`):** Verified `pre-commit run --all-files` (`gitleaks protect` passed), LocalStack health (`s3`, `secretsmanager`, `iam`, `sts` available; `persistence: initialized`; digest-pinned image; `512m` cap), idempotent `bootstrap-state.sh` (2x `exit 0`), `krypt-tf-state` versioning `Enabled`, and bucket persistence across `docker compose restart`.
- **Ticket 1.2 (`1.2/Terraform-AWS-Modules`):** Verified `terraform fmt -check -recursive`, `terraform validate`, zero-drift `terraform plan -detailed-exitcode` (`exit 0`), remote S3 state + native lockfile in `s3://krypt-tf-state/krypt/terraform.tfstate`, `krypt-pg-backups` (versioning, public access block, 7d lifecycle), 8 `random_password`-backed Secrets Manager secrets (`production` & `staging`), and 4 least-privilege IAM users/policies with `sensitive = true` root outputs.
