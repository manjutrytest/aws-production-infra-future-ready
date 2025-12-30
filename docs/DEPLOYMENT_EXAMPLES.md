# Deployment Examples

This document provides practical examples for different deployment scenarios using the AWS production infrastructure solution.

## Scenario 1: New Development Environment

Deploy a complete development environment from scratch.

### GitHub Actions Deployment

1. Go to GitHub Actions → "Deploy AWS Infrastructure"
2. Configure inputs:
   - **Environment**: `dev`
   - **Deploy VPC**: `true`
   - **Deploy EC2**: `true`
   - **Deploy RDS**: `false`
   - **Deploy Storage**: `true`
   - **AWS Region**: `eu-north-1`

### Script Deployment

```bash
./scripts/deploy-environment.sh dev
```

### Manual CloudFormation

```bash
# 1. Deploy VPC
aws cloudformation deploy \
  --stack-name dev-vpc-stack \
  --template-file cloudformation/templates/network/vpc.yml \
  --parameter-overrides file://cloudformation/parameters/dev/vpc-parameters.json \
  --region eu-north-1 \
  --tags Environment=dev Project=ProductionInfra

# 2. Deploy Storage
aws cloudformation deploy \
  --stack-name dev-storage-stack \
  --template-file cloudformation/templates/storage/s3.yml \
  --parameter-overrides file://cloudformation/parameters/dev/storage-parameters.json \
  --region eu-north-1 \
  --tags Environment=dev Project=ProductionInfra

# 3. Deploy EC2
aws cloudformation deploy \
  --stack-name dev-compute-stack \
  --template-file cloudformation/templates/compute/ec2.yml \
  --parameter-overrides file://cloudformation/parameters/dev/compute-parameters.json \
  --capabilities CAPABILITY_IAM \
  --region eu-north-1 \
  --tags Environment=dev Project=ProductionInfra
```

### Expected Resources

- VPC with public and private subnets
- NAT Gateway for private subnet internet access
- Auto Scaling Group with 1 t3.micro instance
- S3 bucket for application storage
- Security groups with appropriate rules
- CloudWatch alarms for monitoring

## Scenario 2: Production Environment with Database

Deploy a production-ready environment with high availability and database.

### GitHub Actions Deployment

1. Go to GitHub Actions → "Deploy AWS Infrastructure"
2. Configure inputs:
   - **Environment**: `prod`
   - **Deploy VPC**: `true`
   - **Deploy EC2**: `true`
   - **Deploy RDS**: `true`
   - **Deploy Storage**: `true`
   - **AWS Region**: `eu-north-1`

### Script Deployment

```bash
./scripts/deploy-environment.sh prod --with-rds
```

### Expected Resources

- Multi-AZ VPC with redundant subnets
- Application Load Balancer with SSL termination
- Auto Scaling Group with 3 t3.medium instances
- Multi-AZ RDS MySQL database with read replica
- S3 buckets with versioning and encryption
- Enhanced monitoring and backup strategies
- CloudWatch alarms and auto-scaling policies

## Scenario 3: Scaling Existing Environment

Add database to an existing development environment.

### Prerequisites

Existing stacks:
- `dev-vpc-stack`
- `dev-compute-stack`
- `dev-storage-stack`

### GitHub Actions Deployment

1. Go to GitHub Actions → "Deploy AWS Infrastructure"
2. Configure inputs:
   - **Environment**: `dev`
   - **Deploy VPC**: `false`
   - **Deploy EC2**: `false`
   - **Deploy RDS**: `true`
   - **Deploy Storage**: `false`

### Script Deployment

```bash
# Deploy only RDS to existing environment
aws cloudformation deploy \
  --stack-name dev-database-stack \
  --template-file cloudformation/templates/database/rds.yml \
  --parameter-overrides file://cloudformation/parameters/dev/database-parameters.json \
  --capabilities CAPABILITY_IAM \
  --region eu-north-1 \
  --tags Environment=dev Project=ProductionInfra
```

## Scenario 4: Update Existing Infrastructure

Modify existing infrastructure without replacement.

### Update EC2 Instance Type

1. Edit `cloudformation/parameters/dev/compute-parameters.json`:
   ```json
   {
     "ParameterKey": "InstanceType",
     "ParameterValue": "t3.small"
   }
   ```

2. Deploy update:
   ```bash
   aws cloudformation deploy \
     --stack-name dev-compute-stack \
     --template-file cloudformation/templates/compute/ec2.yml \
     --parameter-overrides file://cloudformation/parameters/dev/compute-parameters.json \
     --capabilities CAPABILITY_IAM \
     --region eu-north-1
   ```

### Scale Auto Scaling Group

1. Edit parameters to increase capacity:
   ```json
   {
     "ParameterKey": "DesiredCapacity",
     "ParameterValue": "3"
   },
   {
     "ParameterKey": "MaxSize",
     "ParameterValue": "5"
   }
   ```

2. Deploy update using GitHub Actions or script

## Scenario 5: Cross-Region Deployment

Deploy the same infrastructure in a different region.

### Update Parameters

1. Create new parameter files for the target region:
   ```bash
   mkdir -p cloudformation/parameters/dev-us-east-1
   cp cloudformation/parameters/dev/* cloudformation/parameters/dev-us-east-1/
   ```

2. Update VPC CIDR blocks to avoid conflicts:
   ```json
   {
     "ParameterKey": "VpcCidr",
     "ParameterValue": "10.2.0.0/16"
   }
   ```

### Deploy to New Region

```bash
# Deploy with custom region and parameters
aws cloudformation deploy \
  --stack-name dev-us-east-1-vpc-stack \
  --template-file cloudformation/templates/network/vpc.yml \
  --parameter-overrides file://cloudformation/parameters/dev-us-east-1/vpc-parameters.json \
  --region us-east-1 \
  --tags Environment=dev Region=us-east-1 Project=ProductionInfra
```

## Scenario 6: Disaster Recovery Setup

Set up a disaster recovery environment in a different region.

### Primary Region (eu-north-1)

Deploy production environment as normal:

```bash
./scripts/deploy-environment.sh prod --with-rds
```

### DR Region (us-east-1)

1. Create DR-specific parameters:
   ```bash
   mkdir -p cloudformation/parameters/prod-dr
   cp cloudformation/parameters/prod/* cloudformation/parameters/prod-dr/
   ```

2. Update CIDR blocks and reduce capacity:
   ```json
   {
     "ParameterKey": "VpcCidr",
     "ParameterValue": "10.2.0.0/16"
   },
   {
     "ParameterKey": "DesiredCapacity",
     "ParameterValue": "1"
   },
   {
     "ParameterKey": "MinSize",
     "ParameterValue": "1"
   }
   ```

3. Deploy DR environment:
   ```bash
   aws cloudformation deploy \
     --stack-name prod-dr-vpc-stack \
     --template-file cloudformation/templates/network/vpc.yml \
     --parameter-overrides file://cloudformation/parameters/prod-dr/vpc-parameters.json \
     --region us-east-1
   ```

## Scenario 7: Blue-Green Deployment

Deploy a parallel environment for blue-green deployments.

### Create Blue Environment

```bash
# Deploy current production as "blue"
./scripts/deploy-environment.sh prod --with-rds
```

### Create Green Environment

1. Create green-specific parameters:
   ```bash
   mkdir -p cloudformation/parameters/prod-green
   cp cloudformation/parameters/prod/* cloudformation/parameters/prod-green/
   ```

2. Update stack names and CIDR blocks:
   ```json
   {
     "ParameterKey": "VpcCidr",
     "ParameterValue": "10.3.0.0/16"
   }
   ```

3. Deploy green environment:
   ```bash
   # Deploy with different stack names
   aws cloudformation deploy \
     --stack-name prod-green-vpc-stack \
     --template-file cloudformation/templates/network/vpc.yml \
     --parameter-overrides file://cloudformation/parameters/prod-green/vpc-parameters.json \
     --region eu-north-1
   ```

## Scenario 8: Cleanup and Teardown

Remove infrastructure when no longer needed.

### Delete Individual Stacks

```bash
# Delete in reverse dependency order
aws cloudformation delete-stack --stack-name dev-database-stack --region eu-north-1
aws cloudformation delete-stack --stack-name dev-compute-stack --region eu-north-1
aws cloudformation delete-stack --stack-name dev-storage-stack --region eu-north-1
aws cloudformation delete-stack --stack-name dev-vpc-stack --region eu-north-1
```

### Wait for Deletion

```bash
# Wait for each stack to be deleted
aws cloudformation wait stack-delete-complete --stack-name dev-database-stack --region eu-north-1
aws cloudformation wait stack-delete-complete --stack-name dev-compute-stack --region eu-north-1
aws cloudformation wait stack-delete-complete --stack-name dev-storage-stack --region eu-north-1
aws cloudformation wait stack-delete-complete --stack-name dev-vpc-stack --region eu-north-1
```

## Best Practices for Deployments

### 1. Use Change Sets for Production

```bash
# Create change set first
aws cloudformation create-change-set \
  --stack-name prod-compute-stack \
  --template-body file://cloudformation/templates/compute/ec2.yml \
  --parameters file://cloudformation/parameters/prod/compute-parameters.json \
  --change-set-name update-$(date +%Y%m%d-%H%M%S) \
  --capabilities CAPABILITY_IAM

# Review changes
aws cloudformation describe-change-set \
  --stack-name prod-compute-stack \
  --change-set-name update-$(date +%Y%m%d-%H%M%S)

# Execute if approved
aws cloudformation execute-change-set \
  --stack-name prod-compute-stack \
  --change-set-name update-$(date +%Y%m%d-%H%M%S)
```

### 2. Tag All Resources

Always include consistent tags:

```bash
--tags \
  Environment=prod \
  Project=ProductionInfra \
  Owner=DevOps \
  CostCenter=Engineering \
  ManagedBy=CloudFormation
```

### 3. Monitor Deployments

```bash
# Watch stack events during deployment
aws cloudformation describe-stack-events \
  --stack-name dev-vpc-stack \
  --region eu-north-1 \
  --query 'StackEvents[0:10].[Timestamp,ResourceStatus,ResourceType,LogicalResourceId]' \
  --output table
```

### 4. Validate Templates

```bash
# Validate before deployment
aws cloudformation validate-template \
  --template-body file://cloudformation/templates/network/vpc.yml
```

### 5. Use Stack Policies for Protection

Create a stack policy for production:

```json
{
  "Statement": [
    {
      "Effect": "Deny",
      "Principal": "*",
      "Action": "Update:Delete",
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Principal": "*",
      "Action": "Update:*",
      "Resource": "*"
    }
  ]
}
```

Apply the policy:

```bash
aws cloudformation set-stack-policy \
  --stack-name prod-vpc-stack \
  --stack-policy-body file://stack-policy.json
```