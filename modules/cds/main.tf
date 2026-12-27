terraform {
  required_version = ">= 1.8.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

data "aws_caller_identity" "current" {}

locals {
  account_id  = data.aws_caller_identity.current.account_id
  name_suffix = "${var.management_account_id}-${var.tenant_id}"
  tags = {
    TenantId      = var.tenant_id
    "cds-version" = "0.0.2"
  }

  management_actions = [
    "sso:ListInstances",
    "identitystore:ListUsers",
    "identitystore:ListGroups",
    "identitystore:ListGroupMemberships",
    "sso:ListPermissionSets",
    "sso:DescribePermissionSet",
    "sso:ListManagedPoliciesInPermissionSet",
    "sso:GetInlinePolicyForPermissionSet",
    "sso:ListAccountsForProvisionedPermissionSet",
    "sso:ListCustomerManagedPolicyReferencesInPermissionSet",
    "sso:ListAccountAssignments",
    "sso:ListTagsForResource"
  ]

  member_actions = [
    "iam:GetPolicy",
    "iam:GetPolicyVersion"
  ]
}

data "aws_iam_policy_document" "cds_assume_role_policy" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${var.cds_service_account_id}:role/cdsReadCustomerAccountRole"]
    }

    condition {
      test     = "StringEquals"
      variable = "sts:ExternalId"
      values   = ["${var.tenant_id}-${local.account_id}"]
    }
  }
}

data "aws_iam_policy_document" "cds_management_policy_document" {
  statement {
    sid       = "ReadOnlyAccessToSSOAndIdentityStore"
    effect    = "Allow"
    actions   = local.management_actions
    resources = ["*"]
  }
}

data "aws_iam_policy_document" "cds_member_policy_document" {
  statement {
    sid       = "GetIAMPolicies"
    effect    = "Allow"
    actions   = local.member_actions
    resources = ["*"]
  }
}

resource "aws_iam_role" "cds_management_role" {
  count              = var.create_management_role ? 1 : 0
  name               = "CDSMngRole-${local.name_suffix}"
  assume_role_policy = data.aws_iam_policy_document.cds_assume_role_policy.json
  tags               = local.tags
}

resource "aws_iam_policy" "cds_management_policy" {
  count       = var.create_management_role ? 1 : 0
  name        = "CDSMngPolicy-${local.name_suffix}"
  description = "Read-only access to IAM Identity Center and Identity Store for CDS"
  policy      = data.aws_iam_policy_document.cds_management_policy_document.json
}

resource "aws_iam_role_policy_attachment" "cds_management_policy_attach" {
  count      = var.create_management_role ? 1 : 0
  role       = aws_iam_role.cds_management_role[0].name
  policy_arn = aws_iam_policy.cds_management_policy[0].arn
}

resource "aws_iam_role" "cds_member_role" {
  name               = "CDSMemRole-${local.name_suffix}"
  assume_role_policy = data.aws_iam_policy_document.cds_assume_role_policy.json
  tags               = local.tags
}

resource "aws_iam_policy" "cds_member_policy" {
  name        = "CDSMemPolicy-${local.name_suffix}"
  description = "Read access to IAM policies for CDS"
  policy      = data.aws_iam_policy_document.cds_member_policy_document.json
}

resource "aws_iam_role_policy_attachment" "cds_member_policy_attach" {
  role       = aws_iam_role.cds_member_role.name
  policy_arn = aws_iam_policy.cds_member_policy.arn
}
