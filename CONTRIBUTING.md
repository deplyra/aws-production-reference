# Contributing

This repo is a public, production-oriented reference architecture. It consumes the
reusable modules from [deplyra/terraform-modules](https://github.com/deplyra/terraform-modules)
pinned to a git tag; it does not redefine that infrastructure.

## Ground rules

- **No secrets, ever.** DB credentials come from AWS Secrets Manager (via the RDS
  module + External Secrets). No credentials, ARNs, or account IDs in code.
- **Pinning.** The `terraform-modules` building blocks are pinned by git tag in
  `modules/platform/main.tf`; container images are pinned by version/digest;
  GitHub Actions are pinned by commit SHA.
- **Thin env roots.** `envs/{dev,staging,prod}` share one variable schema and one
  `main.tf`; only `terraform.tfvars` and `backend.tf` differ. Put environment
  differences in tfvars, not in code.

## Local workflow (offline, no AWS)

Requires `terraform >= 1.7`, `tflint`, and optionally `checkov`.

```bash
make fmt        # format
make validate   # init -backend=false + validate every root
make lint       # tflint
make security   # checkov
make check      # the full offline gate CI runs
```

> `terraform validate` fetches the pinned modules from their git tag, so you need
> network access (or the tag available locally) the first time.

## Changing infrastructure behaviour

- Tune an environment → edit `envs/<env>/terraform.tfvars`.
- Add/patch a building block → do it in `deplyra/terraform-modules`, release a new
  tag, then bump the `?ref=` in `modules/platform/main.tf`.

## Pull requests

Branch from `main`; keep changes scoped; run `make check` before opening a PR.
CI (`fmt`, `validate`, `tflint`, `checkov`) must be green.
