# Setup Guide

This guide walks you through setting up the AWS production infrastructure deployment solution.

## Prerequisites

- AWS Account: 588681235095
- AWS CLI configured with appropriate permissions
- GitHub repository with admin access
- Git installed locally

## Initial Setup

### 1. Clone the Repository

```bash
git clone <your-repo-url>
cd aws-production-infra
```

### 2. Configure AWS CLI

Ensure your AWS CLI is configured with credentials that have permissions to create IAM roles and CloudFormation stacks:

```bash
aws configure
aws sts get-caller-identity
```

### 3. Set Up OIDC Role (One-time Setup)

The OIDC role enables GitHub Actions to authenticate with AWS without storing access keys.

#### Option A: Using the Setup Script

```bash
# Make the script executable
chmod +x scripts/setup-oidc-role.sh

# Set environment variables
export GITHUB_ORG="your-github-organization"
export GITHUB_REPO="aws-production-infra"
export GITHUB_BRANCH="main"

# Run the setup script
./scripts/setup-oidc-role.sh
```

#### Option B: Manual Deployment

```bash
aws cloudformation deploy \
  --stack-name github-actions-oidc-role \
  --template-file cloudformation/templates/iam/oidc-role.yml \
  --parameter-overrides \
    GitHubOrganization=your-github-org \
    GitHubRepository=aws-production-infra \
    GitHubBranch=main \
    RoleName=GitHubActionsCloudFormationRole \
  --capabilities CAPABILITY_NAMED_IAM \
  --region eu-north-1
```

### 4. Update GitHub Repository Settings

1. Go to your GitHub repository
2. Navigate to Settings → Secrets and variables → Actions
3. No secrets are needed (we use OIDC), but you can add environment-specific variables if needed

### 5. Customize Parameters

Edit the parameter files in `cloudformation/parameters/` to match your requirements:

- `dev/` - Development environment parameters
- `qa/` - QA environment parameters  
- `prod/` - Production environment parameters

Key parameters to customize:
- VPC CIDR blocks
- Instance types and sizes
- Database configurations
- Project and owner tags

## Deployment Options

### Option 1: GitHub Actions (Recommended)

1. Go to your GitHub repository
2. Navigate to Actions tab
3. Select "Deploy AWS Infrastructure" workflow
4. Click "Run workflow"
5. Configure deployment options:
   - Environment (dev/qa/prod)
   - Components to deploy (VPC, EC2, RDS, Storage)
   - AWS region
   - IAM role ARN

### Option 2: Local Script Deployment

```bash
# Make the script executable
chmod +x scripts/deploy-environment.sh

# Deploy development environment
./scripts/deploy-environment.sh dev

# Deploy production with RDS
./scripts/deploy-environment.sh prod --with-rds

# Deploy only VPC and storage
./scripts/deploy-environment.sh qa --no-ec2
```

### Option 3: Manual CloudFormation

Deploy stacks individually using AWS CLI:

```bash
# Deploy VPC
aws cloudformation deploy \
  --stack-name dev-vpc-stack \
  --template-file cloudformation/templates/network/vpc.yml \
  --parameter-overrides file://cloudformation/parameters/dev/vpc-parameters.json \
  --region eu-north-1

# Deploy EC2 (after VPC)
aws cloudformation deploy \
  --stack-name dev-compute-stack \
  --template-file cloudformation/templates/compute/ec2.yml \
  --parameter-overrides file://cloudformation/parameters/dev/compute-parameters.json \
  --capabilities CAPABILITY_IAM \
  --region eu-north-1
```

## Verification

### Check Stack Status

```bash
# List all stacks
aws cloudformation list-stacks --region eu-north-1

# Get stack outputs
aws cloudformation describe-stacks \
  --stack-name dev-vpc-stack \
  --region eu-north-1 \
  --query 'Stacks[0].Outputs'
```

### Test Connectivity

For EC2 instances with load balancer:

```bash
# Get load balancer DNS name
ALB_DNS=$(aws cloudformation describe-stacks \
  --stack-name dev-compute-stack \
  --region eu-north-1 \
  --query 'Stacks[0].Outputs[?OutputKey==`LoadBalancerDNS`].OutputValue' \
  --output text)

# Test HTTP connectivity
curl http://$ALB_DNS
```

## Troubleshooting

### Common Issues

1. **OIDC Role Trust Policy Issues**
   - Verify GitHub organization and repository names
   - Check branch name matches the trust policy
   - Ensure the repository exists and is accessible

2. **CloudFormation Stack Failures**
   - Check CloudFormation events in AWS Console
   - Verify parameter values are correct
   - Ensure dependencies (like VPC) are deployed first

3. **Permission Issues**
   - Verify IAM role has necessary permissions
   - Check if service limits are reached
   - Ensure region supports all requested services

### Getting Help

1. Check CloudFormation stack events in AWS Console
2. Review GitHub Actions logs for deployment issues
3. Use AWS CLI to describe stack resources and events:

```bash
aws cloudformation describe-stack-events \
  --stack-name dev-vpc-stack \
  --region eu-north-1
```

## Security Considerations

- OIDC authentication eliminates need for long-lived access keys
- IAM roles follow least-privilege principle
- All resources are tagged for cost tracking and management
- Security groups restrict access to necessary ports only
- S3 buckets have public access blocked by default
- RDS instances are deployed in private subnets

## Cost Optimization

- Development environments use smaller instance types
- Auto Scaling Groups adjust capacity based on demand
- S3 lifecycle policies transition objects to cheaper storage classes
- RDS instances can be stopped when not needed (dev/qa)
- CloudWatch alarms monitor resource utilization

## Next Steps

1. Set up monitoring and alerting
2. Configure backup strategies
3. Implement CI/CD pipelines for applications
4. Set up log aggregation and analysis
5. Configure security scanning and compliance checks