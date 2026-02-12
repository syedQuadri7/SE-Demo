variable "environment" {
  type    = string
  default = "dev"
}

variable "aws_region" {
  type    = string
  default = "us-west-2"
}

variable "aws_instance_type" {
  type    = string
  default = "t3.micro"
}

variable "aws_instance_count" {
  type    = number
  default = 2
}

variable "gcp_project_id" {
  type    = string
  default = ""
}

variable "gcp_region" {
  type    = string
  default = "us-central1"
}

variable "gcp_machine_type" {
  type    = string
  default = "e2-micro"
}

variable "gcp_instance_count" {
  type    = number
  default = 1
}

variable "GOOGLE_CREDENTIALS" {
  type      = string
  default   = ""
  sensitive = true
}
