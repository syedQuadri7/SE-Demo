variable "github_repo_identifier" {
  description = "GitHub repository identifier (e.g., 'username/repo-name')"
  type        = string
}

variable "vcs_oauth_token_id" {
  description = "OAuth token ID for VCS connection (get from HCP Terraform UI)"
  type        = string
}

variable "gcp_project_id" {
  description = "GCP project ID for multi-cloud workspaces"
  type        = string
  default     = ""
}
