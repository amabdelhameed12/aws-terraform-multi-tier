variable "aws_region" {
  description = "The AWS Region to deploy resources into"
  type        = string
  default     = "eu-north-1"
}

variable "project_name" {
  description = "Project name to tag resources"
  type        = string
  default     = "vpro-tf"
}

variable "db_password" {
  description = "RDS admin password"
  type        = string
  sensitive   = true
}

variable "mq_password" {
  description = "Amazon MQ admin password (min 12 chars)"
  type        = string
  sensitive   = true
}

variable "ssh_allowed_cidr" {
  description = "Your IP for ssh, e.g. 1.2.3.4/32"
  type        = string
}
