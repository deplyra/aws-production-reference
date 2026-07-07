# platform

Internal composition module: wires the reusable
[deplyra/terraform-modules](https://github.com/deplyra/terraform-modules) building
blocks (pinned to `v1.0.0`) into one three-tier environment stack. The `envs/*`
roots call this module and pass environment-specific values.

- **network** → `vpc` module
- **eks** (app tier) → `eks` module, in the VPC private subnets
- **database** (data tier) → `rds-postgres`, reachable only from the EKS cluster SG
- **frontend** (web tier) → `s3-static-site` (CloudFront + OAC)

> The building-block versions are pinned with a literal `?ref=v1.0.0` in `main.tf`
> (Terraform does not allow a variable in a module `source`). Bump it there to
> adopt a new modules release.

## Usage

```hcl
module "platform" {
  source = "../../modules/platform"

  name_prefix = "deplyra"
  environment = "prod"

  vpc_cidr           = "10.30.0.0/16"
  availability_zones = ["eu-west-1a", "eu-west-1b", "eu-west-1c"]
  single_nat_gateway = false

  node_instance_types = ["m5.large"]
  node_desired_size   = 3

  rds_instance_class      = "db.r6g.large"
  rds_multi_az            = true
  rds_deletion_protection = true
}
```

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.7.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 5.70 |

## Providers

No providers.

## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_database"></a> [database](#module\_database) | github.com/deplyra/terraform-modules//modules/rds-postgres | v1.0.0 |
| <a name="module_eks"></a> [eks](#module\_eks) | github.com/deplyra/terraform-modules//modules/eks | v1.0.0 |
| <a name="module_frontend"></a> [frontend](#module\_frontend) | github.com/deplyra/terraform-modules//modules/s3-static-site | v1.0.0 |
| <a name="module_network"></a> [network](#module\_network) | github.com/deplyra/terraform-modules//modules/vpc | v1.0.0 |

## Resources

No resources.

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_availability_zones"></a> [availability\_zones](#input\_availability\_zones) | Availability zones to spread the network and workloads across. | `list(string)` | n/a | yes |
| <a name="input_database_name"></a> [database\_name](#input\_database\_name) | Initial PostgreSQL database name for the demo application. | `string` | `"appdb"` | no |
| <a name="input_eks_public_access_cidrs"></a> [eks\_public\_access\_cidrs](#input\_eks\_public\_access\_cidrs) | CIDRs allowed to reach the EKS public API endpoint. Restrict to office/CI ranges in production. | `list(string)` | <pre>[<br/>  "0.0.0.0/0"<br/>]</pre> | no |
| <a name="input_environment"></a> [environment](#input\_environment) | Environment name (dev, staging, prod). Used in naming and tagging. | `string` | n/a | yes |
| <a name="input_frontend_bucket_name"></a> [frontend\_bucket\_name](#input\_frontend\_bucket\_name) | Optional explicit S3 bucket name for the static frontend. Defaults to a derived name. | `string` | `null` | no |
| <a name="input_kubernetes_version"></a> [kubernetes\_version](#input\_kubernetes\_version) | EKS control plane Kubernetes version. | `string` | `"1.30"` | no |
| <a name="input_name_prefix"></a> [name\_prefix](#input\_name\_prefix) | Short project/name prefix for all resources (e.g. "deplyra"). | `string` | n/a | yes |
| <a name="input_node_capacity_type"></a> [node\_capacity\_type](#input\_node\_capacity\_type) | EKS node capacity type: ON\_DEMAND or SPOT. | `string` | `"ON_DEMAND"` | no |
| <a name="input_node_desired_size"></a> [node\_desired\_size](#input\_node\_desired\_size) | Desired worker nodes. | `number` | `3` | no |
| <a name="input_node_instance_types"></a> [node\_instance\_types](#input\_node\_instance\_types) | EC2 instance types for the EKS managed node group. | `list(string)` | <pre>[<br/>  "t3.large"<br/>]</pre> | no |
| <a name="input_node_max_size"></a> [node\_max\_size](#input\_node\_max\_size) | Maximum worker nodes. | `number` | `6` | no |
| <a name="input_node_min_size"></a> [node\_min\_size](#input\_node\_min\_size) | Minimum worker nodes. | `number` | `2` | no |
| <a name="input_rds_allocated_storage"></a> [rds\_allocated\_storage](#input\_rds\_allocated\_storage) | Initial RDS storage in GiB. | `number` | `20` | no |
| <a name="input_rds_deletion_protection"></a> [rds\_deletion\_protection](#input\_rds\_deletion\_protection) | Protect the RDS instance from deletion. Set true for production. | `bool` | `false` | no |
| <a name="input_rds_engine_version"></a> [rds\_engine\_version](#input\_rds\_engine\_version) | PostgreSQL engine version. | `string` | `"16.4"` | no |
| <a name="input_rds_instance_class"></a> [rds\_instance\_class](#input\_rds\_instance\_class) | RDS instance class. | `string` | `"db.t3.small"` | no |
| <a name="input_rds_multi_az"></a> [rds\_multi\_az](#input\_rds\_multi\_az) | Deploy RDS across multiple AZs (HA). Set true for production. | `bool` | `false` | no |
| <a name="input_single_nat_gateway"></a> [single\_nat\_gateway](#input\_single\_nat\_gateway) | Use one shared NAT gateway (cost-optimised) instead of one per AZ (HA). Set false for production. | `bool` | `false` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Base tags merged onto every resource. | `map(string)` | `{}` | no |
| <a name="input_vpc_cidr"></a> [vpc\_cidr](#input\_vpc\_cidr) | CIDR block for the environment VPC. | `string` | n/a | yes |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_cluster_endpoint"></a> [cluster\_endpoint](#output\_cluster\_endpoint) | EKS API server endpoint. |
| <a name="output_cluster_name"></a> [cluster\_name](#output\_cluster\_name) | EKS cluster name. |
| <a name="output_cluster_oidc_provider_arn"></a> [cluster\_oidc\_provider\_arn](#output\_cluster\_oidc\_provider\_arn) | IRSA OIDC provider ARN for service-account roles. |
| <a name="output_database_endpoint"></a> [database\_endpoint](#output\_database\_endpoint) | RDS PostgreSQL endpoint (host:port). |
| <a name="output_database_secret_arn"></a> [database\_secret\_arn](#output\_database\_secret\_arn) | Secrets Manager ARN holding the RDS master credentials. |
| <a name="output_database_security_group_id"></a> [database\_security\_group\_id](#output\_database\_security\_group\_id) | Security group protecting the RDS instance. |
| <a name="output_frontend_bucket"></a> [frontend\_bucket](#output\_frontend\_bucket) | S3 bucket backing the static frontend. |
| <a name="output_frontend_cloudfront_domain"></a> [frontend\_cloudfront\_domain](#output\_frontend\_cloudfront\_domain) | CloudFront domain name serving the static frontend. |
| <a name="output_private_subnet_ids"></a> [private\_subnet\_ids](#output\_private\_subnet\_ids) | Private subnet IDs. |
| <a name="output_public_subnet_ids"></a> [public\_subnet\_ids](#output\_public\_subnet\_ids) | Public subnet IDs. |
| <a name="output_vpc_id"></a> [vpc\_id](#output\_vpc\_id) | VPC ID for this environment. |
<!-- END_TF_DOCS -->
