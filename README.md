# DevSecOps 3-Tier Project — Jerney

A 3-tier web application (React frontend, Node.js/Express backend, PostgreSQL) used as a vehicle for a complete DevSecOps delivery pipeline: containerisation, security scanning at every stage, Terraform-provisioned Amazon EKS, and GitOps-style manifest updates from CI.

> **Branch guide:** `main` holds the application source and a bare-metal EC2 deployment path. The [`devops`](../../tree/devops) branch contains the full DevSecOps implementation — Dockerfiles, `docker-compose.yml`, Kubernetes manifests (`k8s/`), Terraform (`terraform/`), and the security pipeline. Start there for the infrastructure work.

![Kubernetes](https://img.shields.io/badge/Kubernetes-EKS%20Auto%20Mode-326CE5?style=flat-square&logo=kubernetes&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-AWS-7B42BC?style=flat-square&logo=terraform&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-GHCR-2496ED?style=flat-square&logo=docker&logoColor=white)
![GitHub Actions](https://img.shields.io/badge/GitHub%20Actions-CI%2FCD-2088FF?style=flat-square&logo=githubactions&logoColor=white)
![Trivy](https://img.shields.io/badge/Trivy-Image%20Scanning-1904DA?style=flat-square)
![Checkov](https://img.shields.io/badge/Checkov-IaC%20Scanning-6C3CE9?style=flat-square)

## Architecture

```mermaid
flowchart LR
    Dev[Developer push / PR] --> GHA[GitHub Actions pipeline]
    GHA --> Lint[Lint + dependency audit]
    Lint --> Build[Docker build<br/>SBOM + provenance]
    Build --> GHCR[(GHCR registry)]
    Build --> Trivy[Trivy image scan]
    GHA --> Checkov[Checkov IaC scan<br/>Terraform + K8s]
    GHA --> Hadolint[Hadolint Dockerfile lint]
    Trivy --> Manifest[CI updates image tag<br/>in k8s/jerney.yaml]
    Checkov --> Manifest
    Manifest --> EKS[Amazon EKS Auto Mode<br/>provisioned by Terraform]
    subgraph EKS
        FE[Frontend<br/>React + Nginx :8080] --> BE[Backend<br/>Node.js/Express :5000]
        BE --> DB[(PostgreSQL 16<br/>EBS gp3 PVC)]
    end
    GHCR --> EKS
```

## Tech stack

| Layer | Technology |
|---|---|
| Frontend | React 18 (Vite), served by Nginx |
| Backend | Node.js 22, Express |
| Database | PostgreSQL 16 |
| Containers | Docker, Docker Compose, GHCR |
| Orchestration | Kubernetes on Amazon EKS (Auto Mode) |
| Infrastructure as code | Terraform (VPC + EKS modules) |
| CI/CD | GitHub Actions |
| Security scanning | Trivy (images), Checkov (IaC), Hadolint (Dockerfiles), npm audit (dependencies) |

## CI/CD pipeline

The GitHub Actions pipeline (`.github/workflows/ci-cd.yml` on the `devops` branch) runs on every push and pull request:

1. **Lint** — ESLint for frontend and backend (matrix job).
2. **Dependency audit (SCA)** — `npm audit` at high severity and above.
3. **Build & push** — Docker images built with Buildx, tagged by commit SHA, pushed to GHCR with SBOM and build provenance attached. Pull requests build but do not push.
4. **Image scanning** — Trivy scans both images and fails the pipeline on unfixed CRITICAL/HIGH vulnerabilities.
5. **IaC scanning** — Checkov scans the Terraform and Kubernetes code; the Terraform scan is a hard gate.
6. **Dockerfile lint** — Hadolint with a warning failure threshold.
7. **Manifest update** — on push to `main`, CI writes the new image tags into `k8s/jerney.yaml` and commits back, so the cluster state in Git always matches the latest scanned images (GitOps-style delivery).

Pipeline hardening: default workflow permissions are read-only, with `packages: write` / `contents: write` granted only to the jobs that need them.

## Infrastructure (Terraform)

`terraform/` on the `devops` branch provisions:

- A VPC across 3 availability zones with public/private subnets, a NAT gateway, and the subnet tags EKS needs for load-balancer discovery.
- An **EKS Auto Mode** cluster (AWS-managed node pools: `general-purpose` and `system`), API authentication mode, envelope encryption for Kubernetes secrets, and all five control-plane log types enabled.

## Kubernetes deployment

`k8s/jerney.yaml` is a single manifest covering namespace, secret, an encrypted gp3 EBS StorageClass (`Retain` reclaim policy, volume expansion enabled), a PVC for PostgreSQL, and the database/backend/frontend workloads with resource requests/limits and security contexts (e.g. `allowPrivilegeEscalation: false`, no automounted service-account token for the database).

## Run it

**Locally with Docker Compose** (`devops` branch):

```bash
git checkout devops
docker compose up --build
```

**On EKS:**

```bash
git checkout devops
cd terraform && terraform init && terraform apply
aws eks update-kubeconfig --name <cluster-name>
kubectl apply -f ../k8s/jerney.yaml
```

**Bare-metal EC2** (`main` branch): set `JERNEY_DB_PASSWORD` in the environment first (the script refuses to run without it, so no database password is committed to the repo), then run `deploy/setup.sh`. It installs Node.js 22, PostgreSQL 16, Nginx and PM2 on Ubuntu 22.04+, builds the frontend, and starts the backend behind an Nginx reverse proxy.

## Key decisions and learnings

- **Shift-left security gates:** scanning dependencies, images, Dockerfiles and IaC in CI — with hard failures where the signal is reliable (Trivy, Checkov on Terraform) and soft failures where it is noisy (Checkov on Kubernetes) — taught me to tune gates instead of disabling them.
- **Immutable image tags:** images are tagged by commit SHA and the manifest is updated by CI, so every deployment is traceable to an exact commit and rollback is a Git revert.
- **Supply-chain metadata:** SBOM and provenance attestations are generated at build time rather than bolted on later.
- **EKS Auto Mode trade-offs:** letting AWS manage node lifecycle simplifies operations, but requires designing around Karpenter disruption (tolerations) and API-mode authentication from the start.
- **Stateful workloads on Kubernetes:** PostgreSQL on an EBS-backed PVC needs `Recreate` strategy with ReadWriteOnce volumes — a good lesson in why databases are the hard part of Kubernetes.

## About the application

Jerney is a small blog platform: create, edit and delete posts, and comment on them. It exists to give the pipeline and infrastructure something realistic to build, scan and deploy. API endpoints live under `/api/posts` and `/api/comments`, with `/api/health` for health checks.

---

Built by [Vishwas Amrutha](https://github.com/vishwas-amrutha) · [LinkedIn](https://linkedin.com/in/vishwas-amrutha)
