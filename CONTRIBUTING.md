# Contributing

Thanks for your interest in this project. It is a learning-focused DevSecOps
pipeline built around a small 3-tier app (Jerney), so contributions that make
the pipeline safer, clearer, or easier to reproduce are especially welcome.

## Branch guide

- `main` — application source (`frontend/`, `backend/`) and the bare-metal
  EC2 deployment path (`deploy/`).
- `devops` — the full DevSecOps implementation: Dockerfiles,
  `docker-compose.yml`, Kubernetes manifests (`k8s/`), Terraform
  (`terraform/`), and the security pipeline.

Base your branch on the branch your change belongs to, and say in the pull
request which one you targeted.

## Before you open a pull request

1. Open an issue first for anything larger than a small fix, so the approach
   can be agreed before you spend time on it.
2. Keep the change focused: one concern per pull request.
3. Use a conventional-commit style title, e.g. `fix:`, `feat:`, `docs:`,
   `ci:`, `chore:` (Dependabot PRs in this repo already follow this).
4. Fill in the pull request template, including how you verified the change.

## Local checks

There is no automated test suite yet, so verification is linting, scanning,
and running the stack. Depending on what you touched:

```bash
# Frontend / backend lint (Node.js 22)
cd frontend && npm ci && npm run lint
cd ../backend && npm ci && npm run lint

# Dependency audit (CI fails at high severity and above)
npm audit --audit-level=high

# Full stack locally (devops branch)
git checkout devops
docker compose up --build
```

For Dockerfile, Terraform, or Kubernetes changes, the same tools CI runs are
worth running locally first: Hadolint for Dockerfiles, Checkov for
Terraform/Kubernetes, and Trivy for built images. CI is the source of truth —
a red gate needs a fix or a justified, narrowly-scoped skip with a comment
explaining why, not a lowered threshold.

## Security rules

- Never commit secrets, credentials, `.env` files, or Terraform state. Use
  environment variables (see `JERNEY_DB_PASSWORD` in the README) and
  Kubernetes Secrets / external secret stores.
- If you find a vulnerability or an exposed secret, do not open a public
  issue with the details. Use GitHub's private vulnerability reporting for
  this repository, or contact the maintainer directly.
- Pin base images and dependencies where practical, and let Dependabot
  propose updates rather than bumping versions by hand without a scan.

## What a good change looks like here

- The security gates (ESLint, npm audit, Trivy, Checkov, Hadolint) stay green,
  or a failure is explained with evidence.
- Documentation is updated in the same pull request when behaviour, ports,
  versions, or commands change.
- No invented features or metrics in docs — describe what the code actually
  does today, and put future work in an issue or a clearly-labelled roadmap.
