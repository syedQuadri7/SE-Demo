terraform {
  cloud {
    organization = "syed-se-demo"

    workspaces {
      # Branch-based workspaces: dev, staging, prod
      tags = ["acme"]
    }
  }

  required_version = ">= 1.14.4"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 6.31.0"
    }

    google = {
      source  = "hashicorp/google"
      version = ">= 7.18.0"
    }

    google-beta = {
      source  = "hashicorp/google-beta"
      version = ">= 7.18.0"
    }
  }
}

# AWS Provider Configuration
provider "aws" {
  region = var.aws_region
}

# GCP Provider Configuration
provider "google" {
  project     = var.gcp_project_id
  region      = var.gcp_region
  credentials = var.GOOGLE_CREDENTIALS
}

provider "google-beta" {
  project     = var.gcp_project_id
  region      = var.gcp_region
  credentials = var.GOOGLE_CREDENTIALS
}

locals {
  name_prefix = "acme-${var.environment}"

  common_tags = {
    Environment = var.environment
    ManagedBy   = "hcp-terraform"
  }
}

#############################################################################
# AWS Infrastructure
#############################################################################

module "aws_vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = ">= 6.6.0"

  name = "${local.name_prefix}-vpc"
  cidr = "10.0.0.0/16"

  azs            = ["${var.aws_region}a", "${var.aws_region}b"]
  public_subnets = ["10.0.1.0/24", "10.0.2.0/24"]

  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = local.common_tags
}

module "aws_security_group" {
  source  = "terraform-aws-modules/security-group/aws"
  version = ">= 5.0.0"

  name        = "${local.name_prefix}-sg"
  description = "Security group for ${var.environment} environment"
  vpc_id      = module.aws_vpc.vpc_id

  ingress_with_cidr_blocks = [
    {
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = "0.0.0.0/0"
      description = "SSH access"
    }
  ]

  egress_rules = ["all-all"]

  tags = local.common_tags
}

module "aws_compute" {
  source  = "terraform-aws-modules/ec2-instance/aws"
  version = ">= 6.2.0"

  for_each = { for i in range(var.aws_instance_count) : i => i }

  name = "${local.name_prefix}-${each.key}"

  instance_type          = var.aws_instance_type
  ami                    = data.aws_ami.amazon_linux_2023.id
  vpc_security_group_ids = [module.aws_security_group.security_group_id]
  subnet_id              = module.aws_vpc.public_subnets[each.key % length(module.aws_vpc.public_subnets)]

  tags = local.common_tags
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
# GCP Infrastructure
#############################################################################

module "gcp_vpc" {
  source  = "terraform-google-modules/network/google"
  version = ">= 15.2.0"

  project_id   = var.gcp_project_id
  network_name = "${local.name_prefix}-vpc"

  subnets = [{
    subnet_name   = "${local.name_prefix}-subnet"
    subnet_ip     = "10.1.0.0/24"
    subnet_region = var.gcp_region
  }]
}

resource "google_compute_instance_template" "default" {
  name_prefix  = "${local.name_prefix}-"
  machine_type = var.gcp_machine_type

  disk {
    source_image = "debian-cloud/debian-12"
    auto_delete  = true
  }

  network_interface {
    subnetwork = module.gcp_vpc.subnets_names[0]
  }

  lifecycle {
    create_before_destroy = true
  }
}

module "gcp_compute" {
  source     = "terraform-google-modules/vm/google//modules/compute_instance"
  version    = ">= 14.3.1"
  project_id = var.gcp_project_id

  count = var.gcp_instance_count

  region            = var.gcp_region
  zone              = "${var.gcp_region}-a"
  subnetwork        = module.gcp_vpc.subnets_names[0]
  hostname          = "${local.name_prefix}-${count.index}"
  instance_template = google_compute_instance_template.default.self_link

  deletion_protection = false
}
