# global

Account-global Terraform root. Holds infrastructure that is **not** per
environment and is shared by every environment root under `../envs`:

- a **Route53 public hosted zone** for the project domain, and
- **GitHub Actions OIDC CI deploy roles** (one per environment: dev, staging,
  prod) that let CI assume AWS credentials via web identity federation with no
  long-lived access keys.

The three roles all trust a **single shared OIDC provider** (an AWS account may
only have one GitHub Actions OIDC provider). `ci_dev` creates the provider and
`ci_staging` / `ci_prod` reuse it. Each role is gated on different git refs, so
a workflow can only assume the role that matches the ref it is running on:

| Environment | Role name              | Allowed refs        |
| ----------- | ---------------------- | ------------------- |
| dev         | `<prefix>-ci-dev`      | `refs/heads/develop`|
| staging     | `<prefix>-ci-staging`  | `refs/heads/main`   |
| prod        | `<prefix>-ci-prod`     | `refs/tags/v*`      |

The roles consume the reusable `github-oidc` module from
`github.com/deplyra/terraform-modules` pinned at tag **v1.0.0**.

## NS delegation

Creating the hosted zone does **not** make DNS resolve. After the first apply,
read the zone's authoritative name servers and point your registrar at them:

```sh
terraform output route53_name_servers
```

Copy those four NS records into your domain registrar (or the parent zone) so
the domain is delegated to this hosted zone. Until that delegation is in place,
nothing under the domain will resolve.

## How CI assumes these roles

In a GitHub Actions workflow, request an OIDC token and exchange it for AWS
credentials. The role is chosen by environment; the trust policy only lets the
workflow assume it when running on an allowed ref:

```yaml
permissions:
  id-token: write   # required to request the OIDC token
  contents: read

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: arn:aws:iam::<account-id>:role/deplyra-ci-staging
          aws-region: eu-west-1
```

Use the ARNs from the `ci_role_arns` output. Match the role to the branch/tag
your workflow triggers on (e.g. the `main` branch uses the staging role, a
`v*` tag uses the prod role).

## PowerUserAccess must be scoped down

Every role is attached to the AWS-managed **`PowerUserAccess`** policy. This is
a permissive reference default so the example works end to end — it is **not**
appropriate for production. Before real use, replace it with a least-privilege
policy scoped to exactly what each environment's deploy needs (via
`managed_policy_arns` or `inline_policy_json` on each module call).

## Usage

```sh
terraform init
terraform plan
terraform apply
```

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.7.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 5.70 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_aws"></a> [aws](#provider\_aws) | 5.100.0 |

## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_ci_dev"></a> [ci\_dev](#module\_ci\_dev) | github.com/deplyra/terraform-modules//modules/github-oidc | v1.0.0 |
| <a name="module_ci_prod"></a> [ci\_prod](#module\_ci\_prod) | github.com/deplyra/terraform-modules//modules/github-oidc | v1.0.0 |
| <a name="module_ci_staging"></a> [ci\_staging](#module\_ci\_staging) | github.com/deplyra/terraform-modules//modules/github-oidc | v1.0.0 |

## Resources

| Name | Type |
|------|------|
| [aws_route53_zone.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_zone) | resource |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_create_route53_zone"></a> [create\_route53\_zone](#input\_create\_route53\_zone) | Whether to create the Route53 public hosted zone. Set false if the zone is managed elsewhere. | `bool` | `true` | no |
| <a name="input_domain_name"></a> [domain\_name](#input\_domain\_name) | Public DNS domain to host in Route53 (e.g. deplyra.example.com). The registrar's NS records must be delegated to this zone. | `string` | n/a | yes |
| <a name="input_github_org"></a> [github\_org](#input\_github\_org) | GitHub organisation (or user) that owns the CI repository allowed to assume the deploy roles. | `string` | `"deplyra"` | no |
| <a name="input_github_repository"></a> [github\_repository](#input\_github\_repository) | Repository name (without the org prefix) whose GitHub Actions workflows may assume the CI deploy roles. | `string` | `"aws-production-reference"` | no |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Project/name prefix for all resources. | `string` | `"deplyra"` | no |
| <a name="input_region"></a> [region](#input\_region) | AWS region for account-global resources (Route53 is global, but the provider still needs a region). | `string` | `"eu-west-1"` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Extra tags merged onto every resource. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_ci_role_arns"></a> [ci\_role\_arns](#output\_ci\_role\_arns) | IAM role ARNs that GitHub Actions assumes per environment, keyed by environment name. |
| <a name="output_oidc_provider_arn"></a> [oidc\_provider\_arn](#output\_oidc\_provider\_arn) | ARN of the shared GitHub Actions OIDC provider that all CI deploy roles trust. |
| <a name="output_route53_name_servers"></a> [route53\_name\_servers](#output\_route53\_name\_servers) | Authoritative name servers for the hosted zone. Delegate the domain to these at your registrar. Empty when the zone is not created here. |
| <a name="output_route53_zone_id"></a> [route53\_zone\_id](#output\_route53\_zone\_id) | ID of the Route53 public hosted zone, or null when create\_route53\_zone = false. |
<!-- END_TF_DOCS -->
