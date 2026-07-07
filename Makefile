# Deplyra aws-production-reference — operator entrypoints.
#
# Offline/CI targets (no AWS, no spend): fmt, validate, lint, security.
# Live targets (REAL AWS resources, REAL money): plan-*/apply-*/destroy-*.
#
# Env roots: envs/{dev,staging,prod}. Global + bootstrap are separate roots.

SHELL := /usr/bin/env bash
.DEFAULT_GOAL := help

ROOTS := bootstrap global modules/platform envs/dev envs/staging envs/prod

# ANSI
RED  := \033[0;31m
YEL  := \033[1;33m
GRN  := \033[0;32m
NC   := \033[0m

.PHONY: help
help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort \
		| awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2}'

# ---- offline quality gates (safe, no AWS) ----------------------------------
.PHONY: fmt
fmt: ## Format all Terraform files
	terraform fmt -recursive

.PHONY: fmt-check
fmt-check: ## Check formatting (CI mode)
	terraform fmt -check -recursive

.PHONY: validate
validate: ## init (-backend=false) + validate every root
	@for d in $(ROOTS); do echo "==> validate $$d"; \
		terraform -chdir=$$d init -backend=false -input=false >/dev/null || exit 1; \
		terraform -chdir=$$d validate || exit 1; done

.PHONY: lint
lint: ## Run tflint across every root
	@tflint --init
	@for d in $(ROOTS); do echo "==> tflint $$d"; tflint --chdir=$$d --config=$(CURDIR)/.tflint.hcl || exit 1; done

.PHONY: security
security: ## Run checkov static security analysis
	checkov --config-file .checkov.yaml

.PHONY: check
check: fmt-check validate lint ## Full offline gate (fmt + validate + tflint)

# ---- bootstrap (state backend) ---------------------------------------------
.PHONY: bootstrap-apply
bootstrap-apply: ## Create the S3 state bucket + DynamoDB lock table (run once)
	terraform -chdir=bootstrap init
	terraform -chdir=bootstrap apply

# ---- per-env lifecycle (LIVE AWS) ------------------------------------------
# Usage: make plan-dev / make apply-prod / make destroy-staging
.PHONY: plan-dev plan-staging plan-prod
plan-dev plan-staging plan-prod: plan-%:
	terraform -chdir=envs/$* init -input=false
	terraform -chdir=envs/$* plan

.PHONY: apply-dev apply-staging apply-prod
apply-dev apply-staging apply-prod: apply-%:
	@printf "$(RED)============================================================$(NC)\n"
	@printf "$(RED)  ⚠  LIVE APPLY to environment: $*$(NC)\n"
	@printf "$(YEL)  This creates BILLABLE AWS resources: EKS control plane (~\$$73/mo),$(NC)\n"
	@printf "$(YEL)  worker nodes, NAT gateway(s), RDS PostgreSQL, CloudFront, KMS.$(NC)\n"
	@printf "$(YEL)  'prod' runs multi-AZ NAT + Multi-AZ RDS + on-demand nodes (highest cost).$(NC)\n"
	@printf "$(RED)============================================================$(NC)\n"
	@read -r -p "Type the environment name '$*' to proceed: " ans; \
		if [ "$$ans" != "$*" ]; then echo "aborted."; exit 1; fi
	terraform -chdir=envs/$* init -input=false
	terraform -chdir=envs/$* apply

.PHONY: destroy-dev destroy-staging destroy-prod
destroy-dev destroy-staging destroy-prod: destroy-%:
	@printf "$(RED)============================================================$(NC)\n"
	@printf "$(RED)  ⚠  DESTROY environment: $*  (irreversible)$(NC)\n"
	@printf "$(YEL)  Note: prod RDS has deletion_protection=true and will block destroy$(NC)\n"
	@printf "$(YEL)  until you disable it deliberately.$(NC)\n"
	@printf "$(RED)============================================================$(NC)\n"
	@read -r -p "Type 'destroy $*' to proceed: " ans; \
		if [ "$$ans" != "destroy $*" ]; then echo "aborted."; exit 1; fi
	terraform -chdir=envs/$* destroy

.PHONY: clean
clean: ## Remove local .terraform dirs and lockfiles
	@find . -type d -name ".terraform" -prune -exec rm -rf {} + 2>/dev/null; \
	 find . -name ".terraform.lock.hcl" -delete 2>/dev/null; echo cleaned
