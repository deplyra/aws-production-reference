# Deplyra — AWS Production Reference Architecture

[![CI](https://github.com/deplyra/aws-production-reference/actions/workflows/ci.yml/badge.svg)](https://github.com/deplyra/aws-production-reference/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](./LICENSE)
[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.7-7B42BC.svg)](https://developer.hashicorp.com/terraform)

A production-grade, **3-tier AWS reference architecture** in Terraform that composes
the reusable building blocks from
[deplyra/terraform-modules](https://github.com/deplyra/terraform-modules)
(pinned by git tag) into `dev`, `staging`, and `prod` environments.

- **Web tier** — S3 + CloudFront (private origin via OAC) and an ALB ingress.
- **App tier** — EKS with a managed node group running a containerized Go API.
- **Data tier** — RDS PostgreSQL, credentials in Secrets Manager.

`dev` is tuned for **low cost** (single NAT, small SPOT nodes, single-AZ RDS);
`prod` is tuned for **HA** (NAT per AZ, on-demand nodes, Multi-AZ RDS, deletion
protection). Default region **`eu-west-1`**. Everything tagged `project`/`env`/`owner=deplyra`.

## Architecture

```mermaid
flowchart TB
    user([Users])

    subgraph global["global/ (account-wide)"]
        R53[Route53 zone]
        OIDC[GitHub OIDC provider<br/>+ per-env CI roles]
    end

    subgraph boot["bootstrap/ (local state)"]
        STATE[(S3 state bucket<br/>+ DynamoDB lock<br/>+ KMS)]
    end

    subgraph env["envs/&lt;env&gt; → module.platform (per environment)"]
        direction TB
        subgraph web["Web tier"]
            CF[CloudFront + OAC] --> S3[(S3 static site)]
            ALB[ALB Ingress]
        end
        subgraph app["App tier — EKS (private subnets)"]
            WEB[web pods<br/>nginx] 
            API[api pods<br/>Go]
            IRSA[IRSA / OIDC]
        end
        subgraph data["Data tier"]
            RDS[(RDS PostgreSQL<br/>SG-restricted)]
            SM[Secrets Manager]
        end
        NAT[NAT gateway s ]
    end

    user --> CF
    user --> ALB
    ALB --> WEB
    WEB --> API
    API --> RDS
    API -. reads creds .-> SM
    API --> NAT
    IRSA -. scopes pod IAM .-> API
    OIDC -. keyless deploy .-> env
    R53 -. DNS .-> CF
    env -. state .-> STATE

    classDef tier fill:#f5f7ff,stroke:#5b6ee1
    class web,app,data tier
```

## Repository layout

| Path | Purpose |
| ---- | ------- |
| [`bootstrap/`](./bootstrap) | One-time: S3 state bucket + DynamoDB lock table + KMS (local state) |
| [`global/`](./global) | Route53 hosted zone + GitHub OIDC CI-deploy roles (per env) |
| [`modules/platform/`](./modules/platform) | Composes vpc + eks + rds-postgres + s3-static-site from `terraform-modules@v1.0.0` |
| [`envs/dev`](./envs/dev) · [`staging`](./envs/staging) · [`prod`](./envs/prod) | Thin env roots: shared variable schema, per-env `backend.tf` + `terraform.tfvars` |
| [`app/`](./app) | Demo app: Go API + static frontend, Dockerfiles, and EKS manifests |

## Quickstart

Prerequisites: `terraform >= 1.7`, `awscli` (configured), `kubectl`, `docker`,
and — for real use — the `v1.0.0` tag pushed on `deplyra/terraform-modules`.

```bash
# 0. (once per account) create the remote-state backend
make bootstrap-apply

# 1. review what dev will create — NO changes yet
make plan-dev

# 2. apply dev (prompts + prints a cost warning)
make apply-dev

# 3. connect kubectl and deploy the demo app
aws eks update-kubeconfig --name deplyra-dev --region eu-west-1
kubectl apply -k app/k8s/

# tear down when done
make destroy-dev
```

Offline gates (no AWS, no spend): `make check` → `fmt` + `validate` + `tflint`.

## 💸 Estimated monthly cost (eu-west-1, rough)

> Order-of-magnitude only, **excludes** data-transfer/egress, backups growth, and
> request volume. Always confirm with the AWS Pricing Calculator and
> `terraform plan`. The biggest levers are NAT gateways, EKS nodes, and RDS.

| Component | dev | staging | prod |
| --------- | --: | ------: | ---: |
| EKS control plane | \$73 | \$73 | \$73 |
| Worker nodes | 2× t3.medium **SPOT** ≈ \$25 | 2× t3.large ≈ \$122 | 3× m5.large ≈ \$210 |
| NAT gateway(s) | 1 ≈ \$35 | 3 ≈ \$105 | 3 ≈ \$110 |
| RDS PostgreSQL | t3.micro 1-AZ ≈ \$15 | t3.medium 1-AZ ≈ \$56 | r6g.large **Multi-AZ** ≈ \$380 |
| S3 + CloudFront | ≈ \$3 | ≈ \$5 | ≈ \$15 |
| KMS / Secrets / misc | ≈ \$8 | ≈ \$12 | ≈ \$20 |
| **Approx. total** | **≈ \$160/mo** | **≈ \$370/mo** | **≈ \$810/mo** |

Cost knobs live in each `envs/<env>/terraform.tfvars`: `single_nat_gateway`,
`node_instance_types`, `node_capacity_type`, `node_*_size`, `rds_instance_class`,
`rds_multi_az`.

## 🔒 Security hardening checklist → code

Every item maps to the code that implements it (module = in `terraform-modules@v1.0.0`).

| Control | Where it's implemented |
| ------- | ---------------------- |
| **Encryption at rest** (RDS, EKS secrets, S3, state) | RDS `storage_encrypted` + EKS `encryption_config` (modules); [`bootstrap/main.tf`](./bootstrap/main.tf) KMS on state bucket |
| **No hardcoded secrets** | RDS master password → Secrets Manager (`manage_master_user_password`, module); app reads via [`app/k8s/externalsecret.yaml`](./app/k8s/externalsecret.yaml) |
| **DB reachable only from the cluster** | [`modules/platform/main.tf`](./modules/platform/main.tf) → `allowed_security_group_ids = [module.eks.cluster_security_group_id]` |
| **Private compute + data** | EKS/RDS placed in `private_subnet_ids` ([`modules/platform/main.tf`](./modules/platform/main.tf)) |
| **VPC default SG locked down** | `aws_default_security_group` (vpc module) |
| **Kubernetes network segmentation** | [`app/k8s/networkpolicy.yaml`](./app/k8s/networkpolicy.yaml) (default-deny + explicit allows) |
| **Least-privilege / keyless CI** | GitHub OIDC roles in [`global/main.tf`](./global/main.tf); IRSA via [`app/k8s/serviceaccount.yaml`](./app/k8s/serviceaccount.yaml) |
| **TLS in transit** | RDS `rds.force_ssl` (module); CloudFront `redirect-to-https` + security-headers (module); TLS-only state bucket policy ([`bootstrap/main.tf`](./bootstrap/main.tf)) |
| **Audit logging** | VPC flow logs + EKS control-plane logs + RDS log exports (modules) |
| **Public access blocked** | S3 public-access-block (module + bootstrap); EKS endpoint scoped via `eks_public_access_cidrs` |
| **Container hardening** | non-root, `readOnlyRootFilesystem`, drop caps, probes, limits in [`app/k8s/`](./app/k8s) deployments; pinned images in [`app/api/Dockerfile`](./app/api/Dockerfile) |
| **State integrity + locking** | versioned/encrypted S3 + DynamoDB lock + PITR ([`bootstrap/main.tf`](./bootstrap/main.tf)) |
| **Deletion protection + backups** | `rds_deletion_protection` (staging/prod tfvars) + RDS backups (module); DynamoDB PITR (bootstrap) |
| **Pinned everything** | providers `~> 5.70`; modules `?ref=v1.0.0`; Actions by SHA ([`.github/workflows/ci.yml`](./.github/workflows/ci.yml)); container image tags/digests |

## Versioning & module updates

The `terraform-modules` building blocks are pinned by **git tag** in
[`modules/platform/main.tf`](./modules/platform/main.tf) (`?ref=v1.0.0`). To adopt a
new modules release: tag it in that repo, then bump the `?ref=` here and re-run
`make plan-<env>`. Terraform requires a literal module `source`, so the tag can't be
a variable — it is changed in one place (the platform module).

## What this demonstrates

- **Composition over copy-paste**: thin, DRY environments built from independently
  versioned, tag-pinned modules — not forked HCL per env.
- **Cost vs. HA as configuration**: identical code, different `tfvars` → a \$160/mo
  sandbox or an \$810/mo HA production stack.
- **Secure-by-default**: private subnets, SG-scoped data tier, KMS everywhere,
  Secrets Manager + External Secrets, OIDC/IRSA (no static AWS keys), hardened
  containers — each mapped to code above.
- **Verifiable without spend**: `fmt`/`validate`/`tflint`/`checkov` run plan-only in
  CI with no AWS account.

## License

[MIT](./LICENSE) © Deplyra
