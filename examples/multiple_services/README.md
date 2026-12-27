# CCE Add Account Example

This example demonstrates how to onboard an AWS member account to Connect Cloud Environments (CCE).

## Overview

This example will provision resources for all Idira services that are enabled in your organization's configuration. The module automatically detects which services were configured when you ran the CCE organization module on your management account and deploys the appropriate resources.

## Supported Services

The module automatically detects and deploys resources for the following services:

### SCA (Secure Cloud Access)
Just-in-time privileged access management with:
- Dynamic privilege elevation
- Session monitoring and recording
- Role-based access control
- Optional AWS IAM Identity Center (SSO) integration

**Resources Created:**
- IAM role: `SCARole-{account-id}-{tenant-id}`
- IAM policy: `SCAPolicy-{account-id}-{tenant-id}`
- IAM permissions policy: `SCAPermissionsPolicy-{account-id}-{tenant-id}`
- Conditional SSO policy (if SSO is enabled)

### role_name (Optional)

Matches the purpose of the organization module's `sca.role_name`:

- When `sso_enable = false`: Sets the prefix for the member account's SCA IAM roles and policies. If left blank, names follow the organization default.
- When `sso_enable = true` (IAM Identity Center): No SCA IAM roles or policies are created unless `add_permissions_to_manage_cluster = true` (k8), in which case only the role and EKS policy are created; `role_name` applies to those resources when set.


### SIA (Secure Infrastructure Access)
EC2 instance discovery and secure access with:
- Just-in-time access to EC2 instances
- Automated discovery of EC2 resources
- Session recording and monitoring

**Resources Created:**
- IAM role: `CyberArkDynamicPrivilegedAccess-{tenant-id-prefix}`
- IAM policy: `CyberarkJitAccountProvisioningPolicy-{tenant-id-prefix}`

### Secrets Hub
Centralized secrets management with:
- Synchronization of secrets from PAM vault to AWS Secrets Manager
- Automated secrets lifecycle management
- Compliance and audit trail for secrets access
- Support for secret rotation and updates

**Resources Created:**
- IAM role: `CyberArk-Secrets-Hub-AllowSecretsAccessRole-{unique-suffix}`
- IAM policy: `CyberArk-Secrets-Hub-AllowSecretsAccessPolicy`

### Cloud Discovery
Discovery of cloud service entitlements in AWS IAM Identity Center. Each member account needs the `CDSMemRole` IAM role to be scanned.

**Resources Created:**
- IAM role: `CDSMemRole-{management-account-id}-{tenant-id}`
- IAM policy: `CDSMemPolicy-{management-account-id}-{tenant-id}`

## Prerequisites

1. **Idira Identity Security Platform account**
   - API credentials (client ID and secret)
   - Tenant URL

2. **AWS Requirements**
   - AWS organization with CCE organization module deployed on management account
   - Organization onboarding ID from the organization module output
   - Appropriate AWS credentials with IAM permissions on the member account

3. **Terraform**
   - Terraform >= 1.8.5
   - AWS Provider ~> 5.0
   - Idira idsec Provider 0.2.1

## Usage

### Step 1: Configure Environment Variables

Set the following environment variables for authentication:

```bash
export IDSEC_TENANT_URL="https://your-tenant.id.cyberark.cloud"
export IDSEC_CLIENT_ID="your-client-id"
export IDSEC_CLIENT_SECRET="your-client-secret"
export AWS_REGION="us-east-1"
```

### Step 2: Create terraform.tfvars

Copy terraform.tfvars.example to terraform.tfvars and edit the values, or create a new terraform.tfvars file with your configuration:

```hcl
org_onboarding_id = "org-abc123"           # From organization module output
aws_region        = "us-east-1"
services          = ["sia", "sca", "secrets_hub", "cds"]  # Services to enable (must match org config)
role_name         = "MyPrefix"      # Optional; prefix for SCA IAM roles when sso_enable = false (see details above)
```

### Step 3: Deploy

```bash
# Initialize Terraform
terraform init

# Review the planned changes
terraform plan

# Apply the configuration
terraform apply
```

## How It Works

1. **Query Organization Data**: The module queries the CCE organization configuration using the provided `org_onboarding_id`
2. **Detect Enabled Services**: Automatically determines which services are enabled in the organization
3. **Provision Resources**: Conditionally creates IAM roles and policies for each enabled service
4. **Register Account**: Registers the account with CCE, providing the ARNs of created resources
5. **Output Information**: Returns the onboarding ID, deployed services, and resource ARNs

## Outputs

After successful deployment, the module outputs:

- `account_onboarding_id`: Unique onboarding identifier for this account
- `deployed_services`: List of services that are deployed (for example, `["sca", "sia", "secrets_hub"]`)
- `sia_role_arn`: SIA role ARN (null if not enabled)
- `sca_role_arn`: SCA role ARN (null if not enabled)
- `secrets_hub_role_arn`: Secrets Hub role ARN (null if not enabled)
- `cds_member_role_arn`: ARN of the Cloud Discovery role in this member account (null if not enabled)

## Important Notes

- **Service Selection**: You cannot enable/disable individual services at the account level. Services are determined by the organization configuration set on the management account.
- **Management Account**: This module should **NOT** be run on the AWS management account.
- **Idempotency**: The module is safe to run multiple times and will update resources as needed.
- **Regional Deployment**: Deploy this module in the same region as your primary AWS operations.

## Cleanup

To remove all resources created by this module:

```bash
terraform destroy
```

**Warning**: This will remove the IAM roles and unregister the account from Idira services.

