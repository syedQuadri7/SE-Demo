output "aws_vpc_id" {
  value = module.aws_vpc.vpc_id
}

output "aws_instance_ids" {
  value = [for instance in module.aws_compute : instance.id]
}

output "gcp_vpc_name" {
  value = var.enable_multi_cloud ? module.gcp_vpc[0].network_name : null
}

output "gcp_instance_names" {
  value = var.enable_multi_cloud ? [for instance in module.gcp_compute : instance.instances_details[0].name] : []
}

output "environment" {
  value = var.environment
}
