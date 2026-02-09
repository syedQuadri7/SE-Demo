output "aws_vpc_id" {
  value = module.aws_vpc.vpc_id
}

output "aws_instance_ids" {
  value = [for instance in module.aws_compute : instance.id]
}

output "gcp_vpc_name" {
  value = module.gcp_vpc.network_name
}

output "gcp_instance_names" {
  value     = [for instance in module.gcp_compute : instance.instances_details[0].name]
  sensitive = true
}

output "environment" {
  value = var.environment
}
