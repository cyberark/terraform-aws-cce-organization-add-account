variable "cds_service_account_id" {
  description = "The AWS account ID of the CDS service."
  type        = string
}

variable "tenant_id" {
  description = "The tenant ID of the deployer."
  type        = string
}

variable "management_account_id" {
  description = "The AWS management account ID of the organization. Used in the role and policy names."
  type        = string
}

variable "create_management_role" {
  description = "Create the management account role (read-only IAM Identity Center access). True only in the management account."
  type        = bool
}
