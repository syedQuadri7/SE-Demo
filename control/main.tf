terraform {
  cloud {
    organization = "syed-se-demo"

    workspaces {
      name = "acme-control"
    }
  }

  required_version = ">= 1.14.4"

  required_providers {
    tfe = {
      source  = "hashicorp/tfe"
      version = "0.73.0"
    }
  }
}

provider "tfe" {
  # Token set via TFE_TOKEN environment variable or in HCP Terraform workspace
}

locals {
  organization = "syed-se-demo"
  github_repo  = var.github_repo_identifier # e.g., "username/acme-terraform-demo"

  workspaces = {
    dev = {
      name              = "acme-dev"
      description       = "Development environment (AWS only)"
      auto_apply        = true
      terraform_version = "1.14.4"
      working_directory = ""
      environment       = "dev"
      aws_region        = "us-west-1"
      aws_instance_count = 2
      aws_instance_type = "t3.micro"
      enable_multi_cloud = false
    }

    staging = {
      name              = "acme-staging"
      description       = "Staging environment (AWS + GCP)"
      auto_apply        = false
      terraform_version = "1.14.4"
      working_directory = ""
      environment       = "staging"
      aws_region        = "us-west-2"
      aws_instance_count = 3
      aws_instance_type = "t3.micro"
      enable_multi_cloud = true
      gcp_region        = "us-central1"
      gcp_instance_count = 2
      gcp_machine_type  = "e2-small"
    }

    prod = {
      name              = "acme-prod"
      description       = "Production environment (AWS + GCP)"
      auto_apply        = false
      terraform_version = "1.14.4"
      working_directory = ""
      environment       = "prod"
      aws_region        = "us-west-2"
      aws_instance_count = 4
      aws_instance_type = "t3.micro"
      enable_multi_cloud = true
      gcp_region        = "us-central1"
      gcp_instance_count = 3
      gcp_machine_type  = "e2-medium"
    }
  }
}

# Create workspaces
resource "tfe_workspace" "workspaces" {
  for_each = local.workspaces

  name         = each.value.name
  organization = local.organization
  description  = each.value.description

  auto_apply        = each.value.auto_apply
  terraform_version = each.value.terraform_version
  working_directory = each.value.working_directory

  vcs_repo {
    identifier     = local.github_repo
    oauth_token_id = var.vcs_oauth_token_id
    branch         = "main"
  }

  tag_names = ["acme", "managed-by-control"]
}

# Set Terraform variables for each workspace
resource "tfe_variable" "environment" {
  for_each = local.workspaces

  workspace_id = tfe_workspace.workspaces[each.key].id
  key          = "environment"
  value        = each.value.environment
  category     = "terraform"
  description  = "Environment name"
}

resource "tfe_variable" "aws_region" {
  for_each = local.workspaces

  workspace_id = tfe_workspace.workspaces[each.key].id
  key          = "aws_region"
  value        = each.value.aws_region
  category     = "terraform"
  description  = "AWS region"
}

resource "tfe_variable" "aws_instance_type" {
  for_each = local.workspaces

  workspace_id = tfe_workspace.workspaces[each.key].id
  key          = "aws_instance_type"
  value        = each.value.aws_instance_type
  category     = "terraform"
  description  = "AWS instance type"
}

resource "tfe_variable" "aws_instance_count" {
  for_each = local.workspaces

  workspace_id = tfe_workspace.workspaces[each.key].id
  key          = "aws_instance_count"
  value        = tostring(each.value.aws_instance_count)
  category     = "terraform"
  description  = "Number of AWS instances"
}

resource "tfe_variable" "enable_multi_cloud" {
  for_each = local.workspaces

  workspace_id = tfe_workspace.workspaces[each.key].id
  key          = "enable_multi_cloud"
  value        = tostring(each.value.enable_multi_cloud)
  category     = "terraform"
  description  = "Enable multi-cloud (GCP)"
  hcl          = true
}

# GCP variables (only for staging and prod)
resource "tfe_variable" "gcp_region" {
  for_each = { for k, v in local.workspaces : k => v if v.enable_multi_cloud }

  workspace_id = tfe_workspace.workspaces[each.key].id
  key          = "gcp_region"
  value        = each.value.gcp_region
  category     = "terraform"
  description  = "GCP region"
}

resource "tfe_variable" "gcp_instance_count" {
  for_each = { for k, v in local.workspaces : k => v if v.enable_multi_cloud }

  workspace_id = tfe_workspace.workspaces[each.key].id
  key          = "gcp_instance_count"
  value        = tostring(each.value.gcp_instance_count)
  category     = "terraform"
  description  = "Number of GCP instances"
}

resource "tfe_variable" "gcp_machine_type" {
  for_each = { for k, v in local.workspaces : k => v if v.enable_multi_cloud }

  workspace_id = tfe_workspace.workspaces[each.key].id
  key          = "gcp_machine_type"
  value        = each.value.gcp_machine_type
  category     = "terraform"
  description  = "GCP machine type"
}

# Placeholder for GCP project ID (set via UI or credential script)
resource "tfe_variable" "gcp_project_id" {
  for_each = { for k, v in local.workspaces : k => v if v.enable_multi_cloud }

  workspace_id = tfe_workspace.workspaces[each.key].id
  key          = "gcp_project_id"
  value        = var.gcp_project_id
  category     = "terraform"
  description  = "GCP project ID"
}

# Note: Sensitive variables (AWS credentials, GCP credentials) are NOT managed here
# Use the update-credentials.py script or set them manually in the UI
