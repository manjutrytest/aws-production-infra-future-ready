#!/bin/bash

# Setup OIDC Role for GitHub Actions
# This script deploys the IAM OIDC role required for GitHub Actions authentication

set -e

# Configuration
STACK_NAME="github-actions-oidc-role"
TEMPLATE_FILE="cloudformation/templates/iam/oidc-role.yml"
REGION="eu-north-1"

# Parameters (customize these)
GITHUB_ORG="${GITHUB_ORG:-your-github-org}"
GITHUB_REPO="${GITHUB_REPO:-aws-production-infra}"
GITHUB_BRANCH="${GITHUB_BRANCH:-main}"
ROLE_NAME="${ROLE_NAME:-GitHubActionsCloudFormationRole}"

echo "Setting up OIDC role for GitHub Actions..."
echo "GitHub Organization: $GITHUB_ORG"
echo "GitHub Repository: $GITHUB_REPO"
echo "GitHub Branch: $GITHUB_BRANCH"
echo "Role Name: $ROLE_NAME"
echo "Region: $REGION"

# Check if AWS CLI is configured
if ! aws sts get-caller-identity > /dev/null 2>&1; then
    echo "Error: AWS CLI is not configured or credentials are invalid"
    exit 1
fi

# Deploy the CloudFormation stack
echo "Deploying CloudFormation stack: $STACK_NAME"

aws cloudformation deploy \
    --stack-name "$STACK_NAME" \
    --template-file "$TEMPLATE_FILE" \
    --parameter-overrides \
        GitHubOrganization="$GITHUB_ORG" \
        GitHubRepository="$GITHUB_REPO" \
        GitHubBranch="$GITHUB_BRANCH" \
        RoleName="$ROLE_NAME" \
    --capabilities CAPABILITY_NAMED_IAM \
    --region "$REGION" \
    --tags \
        Project=ProductionInfra \
        Purpose=GitHubActionsOIDC \
        Environment=shared

# Get the role ARN
ROLE_ARN=$(aws cloudformation describe-stacks \
    --stack-name "$STACK_NAME" \
    --region "$REGION" \
    --query 'Stacks[0].Outputs[?OutputKey==`RoleArn`].OutputValue' \
    --output text)

echo ""
echo "✅ OIDC role setup completed successfully!"
echo ""
echo "Role ARN: $ROLE_ARN"
echo ""
echo "Next steps:"
echo "1. Update your GitHub Actions workflow to use this role ARN"
echo "2. Ensure your GitHub repository matches: $GITHUB_ORG/$GITHUB_REPO"
echo "3. Ensure deployments are from branch: $GITHUB_BRANCH"
echo ""
echo "Example workflow configuration:"
echo "  role-to-assume: $ROLE_ARN"
echo "  aws-region: $REGION"