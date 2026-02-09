output "workspace_ids" {
  description = "Map of workspace names to IDs"
  value = {
    for k, ws in tfe_workspace.workspaces : k => ws.id
  }
}

output "workspace_urls" {
  description = "URLs to access each workspace in HCP Terraform UI"
  value = {
    for k, ws in tfe_workspace.workspaces : k => "https://app.terraform.io/app/${ws.organization}/workspaces/${ws.name}"
  }
}

output "summary" {
  description = "Summary of managed workspaces"
  value = {
    organization = local.organization
    workspaces = {
      for k, ws in tfe_workspace.workspaces : k => {
        name        = ws.name
        auto_apply  = ws.auto_apply
        description = ws.description
        url         = "https://app.terraform.io/app/${ws.organization}/workspaces/${ws.name}"
      }
    }
  }
}
