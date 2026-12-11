# The Great Books Infrastructure

## Description

This repository contains the Terraform configuration for the AWS infrastructure used by The Great Books project. It includes environment-specific configurations, reusable infrastructure modules, shared IAM setup, and resources for bootstrapping Terraform state. Packer configuration is also included for building a base Ubuntu AMI and role-specific AMIs with Ansible.

The development environment currently defines the main application infrastructure, including a VPC with public and private subnets, EC2 instances for the proxy/NAT, application, database, and Consul tiers, security groups, IAM roles, S3 buckets, and a CloudFront distribution.

## Environments

- **dev** — contains the current application infrastructure configuration. Its Terraform state is stored in the `the-great-books-terraform-state` S3 bucket under the `dev/terraform.tfstate` key.
- **stage** — contains environment-specific Terraform settings and variable values, but does not yet define the application resources configured in `dev`.
- **prod** — contains environment-specific Terraform settings and variable values, but does not yet define the application resources configured in `dev`.

The stage and production directories are currently starting configurations, not complete deployments.

The `dev` environment selects the most recently built account-owned AMIs by their Packer `Role` tags: `lb` for the Nginx/NAT instance, `app` for application instances, `postgres` for the database instance, and `base` for Consul. Build the base AMI before the role-specific AMIs. Updating an AMI selection can replace its EC2 instances; review `terraform plan` before applying, especially for the database instance.

## Prerequisites

- Terraform CLI **1.3.0 or later**.
- An AWS account and AWS credentials with permissions to manage the resources in the selected environment. Configure credentials using your preferred AWS authentication method before running Terraform.
- Access to the S3 bucket configured as the Terraform backend when working with an environment that uses remote state.
- Packer and Ansible are needed only when building AMIs in `packer/`.
- Python and pre-commit are needed to install and run the repository's local Git hooks (see below).

## Modules

Reusable Terraform modules are located in `modules/`:

- `cloudfront` — CloudFront distribution and origin access configuration.
- `ec2` — EC2 instance resources.
- `iam` — IAM roles, policies, and instance profiles.
- `s3` — S3 buckets and related configuration.
- `security_group` — security groups and ingress rules.
- `users_setup` — IAM users and developer group setup.
- `vpc` — VPC, subnet, and routing resources.

## Repository structure

```text
.
├── bootstrap/     # Terraform resources for bootstrapping shared infrastructure, including state storage
├── envs/
│   ├── dev/       # Development environment configuration
│   ├── stage/     # Staging environment settings
│   └── prod/      # Production environment settings
├── global/        # Shared IAM user and developer group configuration
├── modules/       # Reusable Terraform modules
├── packer/        # Packer AMI build configuration and Ansible playbooks
├── Jenkinsfile    # Jenkins pipeline for the development Terraform deployment
└── README.MD
```

### **IMPORTANT!!!**
For local development, ensure you have installed and activated GitLeaks:

```shell
pip install pre-commit # for linux/Windows
```
```shell
brew install pre-commit # for macOS
```
And activate it using the following command in the root directory of the project:
```
pre-commit install
```
---
