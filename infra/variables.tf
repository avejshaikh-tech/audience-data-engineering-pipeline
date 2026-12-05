variable "aws_region" {
  type    = string
  default = "ap-south-1"
}

variable "name" {
  type    = string
  default = "audience-pipeline"
}

variable "instance_type" {
  type    = string
  default = "t3.small"
}

variable "github_owner" {
  type    = string
  default = "avejshaikh-tech"
}

variable "github_repo" {
  type    = string
  default = "audience-data-engineering-pipeline"
}

variable "github_owner_id" {
  description = "Numeric GitHub owner ID"
  type        = number
}

variable "github_repo_id" {
  description = "Numeric GitHub repository ID"
  type        = number
}

variable "create_oidc_provider" {
  description = "Set false if the account already has the GitHub OIDC provider"
  type        = bool
  default     = true
}

variable "alert_email" {
  description = "Email address that receives alarms (confirm the SNS email after apply)"
  type        = string
  default     = ""
}
