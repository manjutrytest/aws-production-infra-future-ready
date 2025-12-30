#!/bin/bash

# Deploy complete environment infrastructure
# Usage: ./deploy-environment.sh <environment> [options]

set -e

# Default configuration
ENVIRONMENT=""
REGION="eu-north-1"
DEPLOY_VPC=true
DEPLOY_EC2=true
DEPLOY_RDS=false
DEPLOY_STORAGE=true
ROLE_ARN="arn:aws:iam::588681235095:role/GitHubActionsCloudFormationRole"

# Function to display usage
usage() {
    echo "Usage: $0 <environment> [options]"
    echo ""
    echo "Arguments:"
    echo "  environment    Target environment (dev, qa, prod)"
    echo ""
    echo "Options:"
    echo "  --region       AWS region (default: eu-north-1)"
    echo "  --no-vpc       Skip VPC deployment"
    echo "  --no-ec2       Skip EC2 deployment"
    echo "  --with-rds     Include RDS deployment"
    echo "  --no-storage   Skip S3 storage deployment"
    echo "  --role-arn     IAM role ARN for deployment"
    echo "  --help         Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 dev"
    echo "  $0 prod --with-rds"
    echo "  $0 qa --no-ec2 --region us-east-1"
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        dev|qa|prod)
            ENVIRONMENT="$1"
            shift
            ;;
        --region)
            REGION="$2"
            shift 2
            ;;
        --no-vpc)
            DEPLOY_VPC=false
            shift
            ;;
        --no-ec2)
            DEPLOY_EC2=false
            shift
            ;;
        --with-rds)
            DEPLOY_RDS=true
            shift
            ;;
        --no-storage)
            DEPLOY_STORAGE=false
            shift
            ;;
        --role-arn)
            ROLE_ARN="$2"
            shift 2
            ;;
        --help)
            usage
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            usage
            exit 1
            ;;
    esac
done

# Validate required arguments
if [[ -z "$ENVIRONMENT" ]]; then
    echo "Error: Environment is required"
    usage
    exit 1
fi

if [[ ! "$ENVIRONMENT" =~ ^(dev|qa|prod)$ ]]; then
    echo "Error: Environment must be dev, qa, or prod"
    exit 1
fi

echo "🚀 Deploying $ENVIRONMENT environment infrastructure"
echo "Region: $REGION"
echo "Deploy VPC: $DEPLOY_VPC"
echo "Deploy EC2: $DEPLOY_EC2"
echo "Deploy RDS: $DEPLOY_RDS"
echo "Deploy Storage: $DEPLOY_STORAGE"
echo ""

# Check if AWS CLI is configured
if ! aws sts get-caller-identity > /dev/null 2>&1; then
    echo "Error: AWS CLI is not configured or credentials are invalid"
    exit 1
fi

# Function to deploy a stack
deploy_stack() {
    local stack_name="$1"
    local template_file="$2"
    local parameters_file="$3"
    local description="$4"
    
    echo "📦 Deploying $description..."
    
    if [[ -f "$parameters_file" ]]; then
        aws cloudformation deploy \
            --stack-name "$stack_name" \
            --template-file "$template_file" \
            --parameter-overrides file://"$parameters_file" \
            --capabilities CAPABILITY_IAM CAPABILITY_NAMED_IAM \
            --region "$REGION" \
            --tags \
                Environment="$ENVIRONMENT" \
                Project=ProductionInfra \
                ManagedBy=Script \
            --no-fail-on-empty-changeset
    else
        echo "Warning: Parameters file not found: $parameters_file"
        aws cloudformation deploy \
            --stack-name "$stack_name" \
            --template-file "$template_file" \
            --capabilities CAPABILITY_IAM CAPABILITY_NAMED_IAM \
            --region "$REGION" \
            --tags \
                Environment="$ENVIRONMENT" \
                Project=ProductionInfra \
                ManagedBy=Script \
            --no-fail-on-empty-changeset
    fi
    
    echo "✅ $description deployed successfully"
}

# Deploy VPC if requested
if [[ "$DEPLOY_VPC" == "true" ]]; then
    deploy_stack \
        "${ENVIRONMENT}-vpc-stack" \
        "cloudformation/templates/network/vpc.yml" \
        "cloudformation/parameters/${ENVIRONMENT}/vpc-parameters.json" \
        "VPC Infrastructure"
fi

# Deploy Storage if requested
if [[ "$DEPLOY_STORAGE" == "true" ]]; then
    deploy_stack \
        "${ENVIRONMENT}-storage-stack" \
        "cloudformation/templates/storage/s3.yml" \
        "cloudformation/parameters/${ENVIRONMENT}/storage-parameters.json" \
        "S3 Storage"
fi

# Deploy EC2 if requested (depends on VPC)
if [[ "$DEPLOY_EC2" == "true" ]]; then
    if [[ "$DEPLOY_VPC" == "false" ]]; then
        echo "⚠️  Warning: EC2 deployment requires VPC. Checking if VPC stack exists..."
        if ! aws cloudformation describe-stacks --stack-name "${ENVIRONMENT}-vpc-stack" --region "$REGION" > /dev/null 2>&1; then
            echo "Error: VPC stack not found. Deploy VPC first or use --no-ec2"
            exit 1
        fi
    fi
    
    deploy_stack \
        "${ENVIRONMENT}-compute-stack" \
        "cloudformation/templates/compute/ec2.yml" \
        "cloudformation/parameters/${ENVIRONMENT}/compute-parameters.json" \
        "EC2 Compute"
fi

# Deploy RDS if requested (depends on VPC)
if [[ "$DEPLOY_RDS" == "true" ]]; then
    if [[ "$DEPLOY_VPC" == "false" ]]; then
        echo "⚠️  Warning: RDS deployment requires VPC. Checking if VPC stack exists..."
        if ! aws cloudformation describe-stacks --stack-name "${ENVIRONMENT}-vpc-stack" --region "$REGION" > /dev/null 2>&1; then
            echo "Error: VPC stack not found. Deploy VPC first or use --no-rds"
            exit 1
        fi
    fi
    
    deploy_stack \
        "${ENVIRONMENT}-database-stack" \
        "cloudformation/templates/database/rds.yml" \
        "cloudformation/parameters/${ENVIRONMENT}/database-parameters.json" \
        "RDS Database"
fi

echo ""
echo "🎉 Environment deployment completed successfully!"
echo ""
echo "Deployed stacks:"
[[ "$DEPLOY_VPC" == "true" ]] && echo "  ✅ ${ENVIRONMENT}-vpc-stack"
[[ "$DEPLOY_STORAGE" == "true" ]] && echo "  ✅ ${ENVIRONMENT}-storage-stack"
[[ "$DEPLOY_EC2" == "true" ]] && echo "  ✅ ${ENVIRONMENT}-compute-stack"
[[ "$DEPLOY_RDS" == "true" ]] && echo "  ✅ ${ENVIRONMENT}-database-stack"
echo ""
echo "You can view the stacks in the AWS Console:"
echo "https://console.aws.amazon.com/cloudformation/home?region=${REGION}"