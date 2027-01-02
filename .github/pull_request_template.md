## Summary

<!-- What does this change do, and why? Link the issue it addresses. -->

Closes #

## Branch

- [ ] `main` (application / EC2 path)
- [ ] `devops` (Docker, Kubernetes, Terraform, pipeline)

## Type of change

- [ ] Bug fix
- [ ] Feature
- [ ] Documentation
- [ ] CI / security scanning
- [ ] Infrastructure (Terraform / Kubernetes)
- [ ] Dependency update

## Verification

<!-- How did you check this works? Paste the commands you ran and their
     result. Note anything you could not verify. -->

- [ ] Lint passes for touched packages (`npm run lint`)
- [ ] `npm audit --audit-level=high` clean for touched packages
- [ ] Stack runs locally (`docker compose up --build` on `devops`), if relevant
- [ ] Hadolint / Checkov / Trivy run locally, if Dockerfiles or IaC changed

## Security checklist

- [ ] No secrets, credentials, `.env` files, or Terraform state in this diff
- [ ] No security gate threshold lowered; any skip is narrow and justified
      in a comment
- [ ] Base images / dependencies pinned or updated via Dependabot

## Notes for the reviewer

<!-- Anything non-obvious: trade-offs, follow-ups, screenshots. -->
