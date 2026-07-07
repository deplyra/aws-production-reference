# Deplyra — 3-Tier Demo App (AWS Production Reference)

A minimal, production-hardened demo application for the Deplyra AWS 3-tier
reference architecture. The platform (Terraform) builds the VPC, EKS cluster and
RDS instance; this directory contains only the workload: a Go API tier, a static
web frontend, and the Kubernetes manifests to deploy them.

## What this demonstrates

- A hardened Go 1.23 HTTP API (non-root distroless, static build, graceful
  shutdown, structured JSON logs, sensible timeouts) whose health probe does
  **not** depend on the database.
- A static nginx frontend on the unprivileged image (non-root, port 8080).
- Kubernetes best practices: non-root containers, read-only root filesystems,
  dropped capabilities, seccomp `RuntimeDefault`, resource requests + limits,
  readiness/liveness probes, HPA, restricted Pod Security, NetworkPolicies.
- No secrets in code: DB credentials come from AWS Secrets Manager via the
  External Secrets Operator; the API assumes an IRSA-bound ServiceAccount.
- Pinned image versions everywhere (no `:latest`).

## 3-tier mapping

| Tier | Component | AWS surface |
| ---- | --------- | ----------- |
| Web (presentation) | nginx serving `index.html` | ALB (internet-facing) / optionally CloudFront in front |
| App (logic) | Go API on EKS | EKS pods behind an internal Service, ALB `/api` route |
| Data | PostgreSQL | Amazon RDS (credentials in Secrets Manager) |

```mermaid
flowchart TD
    User([User])
    ALB[Internet-facing ALB<br/>AWS Load Balancer Controller]
    subgraph EKS[EKS cluster - namespace demo-app]
        Web[web Deployment<br/>nginx-unprivileged :8080]
        API[api Deployment<br/>Go API :8080]
        ESO[External Secrets Operator<br/>-> Secret app-db]
    end
    SM[(AWS Secrets Manager<br/>RDS master secret)]
    RDS[(Amazon RDS<br/>PostgreSQL :5432)]

    User -->|HTTPS 443| ALB
    ALB -->|path /| Web
    ALB -->|path /api| API
    API -->|DATABASE_URL| RDS
    ESO -->|IRSA / HTTPS 443| SM
    SM -.->|injected creds| API
```

## Endpoints (API)

| Method | Path | Behaviour |
| ------ | ---- | --------- |
| GET | `/health` | `200 {"status":"ok"}` — used by probes, never touches the DB |
| GET | `/api/hello` | `200 {"message":"hello from deplyra","env":<APP_ENV>}` |
| GET | `/api/db` | pings DB: `200 {"database":"reachable"}` or `503 {"database":"unreachable"}` |

Environment: `PORT` (default `8080`), `APP_ENV` (default `dev`), `DATABASE_URL`
(optional; unset ⇒ `/api/db` returns 503 without crashing).

## Prerequisites (cluster-level, provided by the platform)

- An EKS cluster with the **AWS Load Balancer Controller** installed (for the
  Ingress → ALB).
- The **External Secrets Operator** installed, with a `ClusterSecretStore`
  named `aws-secretsmanager` pointing at Secrets Manager in `eu-west-1`.
- An **IRSA** IAM role `deplyra-<ENV>-api-irsa` allowing the `api`
  ServiceAccount to read the RDS master secret. Set its ARN in
  `k8s/serviceaccount.yaml`.
- A `RuntimeDefault` seccomp-capable node and a CNI that enforces
  NetworkPolicy.

## Build & push images

Both images are pinned; bump the tag on each release (never `:latest`).

```sh
# API
docker build -t ghcr.io/deplyra/demo-api:0.1.0 ./api
docker push  ghcr.io/deplyra/demo-api:0.1.0

# Web
docker build -t ghcr.io/deplyra/demo-web:0.1.0 ./web
docker push  ghcr.io/deplyra/demo-web:0.1.0
```

## Deploy

Edit the placeholders first:
- `k8s/serviceaccount.yaml` — `<ACCOUNT_ID>` / `<ENV>` in the IRSA role ARN.
- `k8s/externalsecret.yaml` — the RDS secret name `deplyra-<ENV>-rds-master`.
- `k8s/ingress.yaml` — host and (optionally) the ACM certificate ARN.
- `k8s/networkpolicy.yaml` — VPC / RDS subnet CIDRs.

```sh
kubectl apply -k k8s/
```

Then check rollout:

```sh
kubectl -n demo-app rollout status deploy/api
kubectl -n demo-app rollout status deploy/web
```

## Local sanity check (no AWS)

```sh
cd api
go mod tidy
go vet ./...
CGO_ENABLED=0 go build -o /dev/null .
# Run without a DB — /health and /api/hello work, /api/db returns 503:
PORT=8080 APP_ENV=local go run .
```

## Layout

```
app/
├── api/        Go HTTP API (main.go, go.mod, go.sum, Dockerfile, .dockerignore)
├── web/        static nginx frontend (index.html, default.conf, Dockerfile)
└── k8s/        Kubernetes manifests (kustomize)
```
