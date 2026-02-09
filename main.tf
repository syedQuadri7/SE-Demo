# ACME Corp - HCP Terraform Demo
# Main configuration file demonstrating multi-cloud infrastructure standardization

# This demo shows how HCP Terraform enables ACME Corp to:
# - Standardize provisioning across multiple business units (AWS + GCP)
# - Collaborate without state file conflicts
# - Enforce policies and cost controls
# - Achieve full visibility and auditability

terraform {
  # HCP Terraform configuration
  # Workspaces will be connected via VCS-driven workflow in HCP Terraform UI
  cloud {
    organization = "ACME-Corp"  # Replace with your actual organization name

    workspaces {
      # This configuration supports multiple workspaces:
      # - acme-dev: Development environment
      # - acme-staging: Staging environment
      # - acme-prod: Production environment (includes GCP multi-cloud)
      tags = ["acme", "demo", "multi-cloud", "aws", "gcp"]
    }
  }

  required_version = ">= 1.14.4"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.31.0"
    }

    google = {
      source  = "hashicorp/google"
      version = "7.18.0"
    }
  }
}

# AWS Provider Configuration
provider "aws" {
  region = var.aws_region
}

# Google Cloud Provider Configuration (for multi-cloud demo)
provider "google" {
  project = var.gcp_project_id
  region  = var.gcp_region

  # Credentials can be set via environment variable GOOGLE_CREDENTIALS
  # or workspace variable in HCP Terraform
}

locals {
  name_prefix = "acme-${var.environment}"

  common_tags = {
    Environment = var.environment
    ManagedBy   = "hcp-terraform"
  }
}

#############################################################################
# AWS Infrastructure using Official Terraform Registry Modules
# Business Value: Leverage community best practices for AWS
#############################################################################

module "aws_vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "6.6.0"
}

module "aws_security_group" {
  source  = "terraform-aws-modules/security-group/aws"
  version = "5.0.0"
}

module "aws_compute" {
  source  = "terraform-aws-modules/ec2-instance/aws"
  version = "6.2.0"

  for_each = { for i in range(var.aws_instance_count) : i => i }

  name = "${local.name_prefix}-${each.key}"

  instance_type          = var.aws_instance_type
  ami                    = data.aws_ami.amazon_linux_2023.id
  vpc_security_group_ids = [module.aws_security_group.security_group_id]
  subnet_id              = module.aws_vpc.private_subnets[each.key % length(module.aws_vpc.private_subnets)]
}

# Data source: Latest Amazon Linux 2023 AMI
data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

#############################################################################
# GCP Infrastructure using Official Terraform Registry Modules
# Business Value: Same workflow across AWS and GCP - true multi-cloud
#############################################################################

# Only create GCP resources if multi-cloud is enabled
# Typically enabled for staging and production environments

module "gcp_vpc" {
  source  = "terraform-google-modules/network/google"
  version = "~> 9.0"

  count = var.enable_multi_cloud ? 1 : 0

  project_id   = var.gcp_project_id
  network_name = "${local.name_prefix}-vpc"

  subnets = [{
    subnet_name   = "${local.name_prefix}-subnet"
    subnet_ip     = "10.1.0.0/24"
    subnet_region = var.gcp_region
  }]
}

resource "google_compute_instance_template" "default" {
  count = var.enable_multi_cloud ? 1 : 0

  name_prefix  = "${local.name_prefix}-"
  machine_type = var.gcp_machine_type

  disk {
    source_image = "debian-cloud/debian-12"
    auto_delete  = true
  }

  network_interface {
    subnetwork = var.enable_multi_cloud ? module.gcp_vpc[0].subnets_names[0] : ""
  }

  lifecycle {
    create_before_destroy = true
  }
}

module "gcp_compute" {
  source  = "terraform-google-modules/vm/google//modules/compute_instance"
  version = "~> 11.0"

  count = var.enable_multi_cloud ? var.gcp_instance_count : 0

  region            = var.gcp_region
  zone              = "${var.gcp_region}-a"
  subnetwork        = var.enable_multi_cloud ? module.gcp_vpc[0].subnets_names[0] : ""
  hostname          = "${local.name_prefix}-${count.index}"
  instance_template = google_compute_instance_template.default[0].self_link

  deletion_protection = false
}
