output "deployed_resources" {
  description = "Map of deployed resource ARNs. management is null when create_management_role is false."
  value = {
    main       = aws_iam_role.cds_member_role.arn
    management = one(aws_iam_role.cds_management_role[*].arn)
  }
}

output "module_ready" {
  description = "List of resource identifiers indicating the module is ready"
  value = compact([
    aws_iam_role.cds_member_role.arn,
    aws_iam_policy.cds_member_policy.arn,
    aws_iam_role_policy_attachment.cds_member_policy_attach.id,
    one(aws_iam_role.cds_management_role[*].arn),
    one(aws_iam_policy.cds_management_policy[*].arn),
    one(aws_iam_role_policy_attachment.cds_management_policy_attach[*].id)
  ])
}
