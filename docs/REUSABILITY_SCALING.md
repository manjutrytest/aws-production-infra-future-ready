# Reusability and Scaling Guide

This document explains how the AWS production infrastructure solution supports reusability and scaling for both new and existing environments.

## Architecture for Reusability

### 1. Modular Design

The solution uses a modular approach with separate CloudFormation templates:

```
cloudformation/templates/
├── network/vpc.yml          # VPC, subnets, gateways
├── compute/ec2.yml          # EC2, Auto Scaling, Load Balancer
├── storage/s3.yml           # S3 buckets and policies
├── database/rds.yml         # RDS instances and configurations
└── iam/oidc-role.yml        # IAM roles for GitHub Actions
```

**Benefits:**
- Deploy components independently
- Update specific components without affecting others
- Mix and match components for different environments
- Easy to add new components

### 2. Parameter-Driven Configuration

Each template uses parameters for customization:

```yaml
Parameters:
  Environment:
    Type: String
    AllowedValues: [dev, qa, prod]
  
  InstanceType:
    Type: String
    Default: t3.medium
    AllowedValues: [t3.micro, t3.small, t3.medium, t3.large]
  
  VpcCidr:
    Type: String
    Default: '10.0.0.0/16'
```

**Benefits:**
- Same template works for multiple environments
- Easy to customize without code changes
- Environment-specific parameter files
- Validation through allowed values

### 3. Cross-Stack References

Templates use CloudFormation exports/imports for loose coupling:

```yaml
# VPC template exports
Outputs:
  VpcId:
    Value: !Ref VPC
    Export:
      Name: !Sub '${AWS::StackName}-VpcId'

# EC2 template imports
VpcId:
  Fn::ImportValue: !Sub '${VpcStackName}-VpcId'
```

**Benefits:**
- Components can reference each other
- Stacks remain independent
- Easy to swap implementations
- Clear dependency management

## Scaling Strategies

### 1. Horizontal Scaling

#### Auto Scaling Groups

The EC2 template includes Auto Scaling Groups that automatically adjust capacity:

```yaml
AutoScalingGroup:
  Type: AWS::AutoScaling::AutoScalingGroup
  Properties:
    MinSize: !Ref MinSize
    MaxSize: !Ref MaxSize
    DesiredCapacity: !Ref DesiredCapacity
```

**Scaling Triggers:**
- CPU utilization thresholds
- Custom CloudWatch metrics
- Scheduled scaling events
- Manual capacity adjustments

#### Load Balancer Distribution

Application Load Balancer distributes traffic across instances:

```yaml
ApplicationLoadBalancer:
  Type: AWS::ElasticLoadBalancingV2::LoadBalancer
  Properties:
    Type: application
    Scheme: internet-facing
    Subnets:
      - !Ref PublicSubnet1
      - !Ref PublicSubnet2
```

### 2. Vertical Scaling

#### Instance Type Upgrades

Change instance types through parameter updates:

```json
{
  "ParameterKey": "InstanceType",
  "ParameterValue": "t3.large"
}
```

**Process:**
1. Update parameter file
2. Deploy CloudFormation update
3. Auto Scaling Group launches new instances
4. Old instances are terminated gracefully

#### Database Scaling

RDS instances can be scaled vertically:

```yaml
DatabaseInstance:
  Type: AWS::RDS::DBInstance
  Properties:
    DBInstanceClass: !Ref DBInstanceClass
    AllocatedStorage: !Ref AllocatedStorage
    MaxAllocatedStorage: !Ref MaxAllocatedStorage
```

### 3. Multi-Region Scaling

#### Region-Specific Deployments

Deploy the same infrastructure across regions:

```bash
# Primary region
./scripts/deploy-environment.sh prod --region eu-north-1

# Secondary region
./scripts/deploy-environment.sh prod --region us-east-1
```

#### Cross-Region Considerations

- Update VPC CIDR blocks to avoid conflicts
- Adjust AMI IDs for region-specific images
- Consider data replication strategies
- Plan for cross-region networking

## New Environment Deployment

### 1. Complete New Environment

Deploy all components for a new environment:

```yaml
# GitHub Actions workflow inputs
environment: 'staging'
deploy_vpc: true
deploy_ec2: true
deploy_rds: true
deploy_storage: true
```

**Process:**
1. VPC and networking infrastructure
2. Storage components (S3 buckets)
3. Compute resources (EC2, Auto Scaling)
4. Database resources (RDS)

### 2. Selective Component Deployment

Deploy only specific components:

```bash
# Only VPC and storage
./scripts/deploy-environment.sh dev --no-ec2 --no-rds
```

### 3. Environment Cloning

Clone an existing environment with modifications:

```bash
# Copy parameter files
cp -r cloudformation/parameters/prod cloudformation/parameters/staging

# Modify parameters for staging
# Deploy with new parameters
./scripts/deploy-environment.sh staging
```

## Existing Environment Updates

### 1. Non-Disruptive Updates

Updates that don't require resource replacement:

#### Parameter Changes
- Instance count adjustments
- Security group rule modifications
- Tag updates
- Monitoring configurations

#### Process
```bash
# Update parameters
vim cloudformation/parameters/prod/compute-parameters.json

# Deploy update
aws cloudformation deploy \
  --stack-name prod-compute-stack \
  --template-file cloudformation/templates/compute/ec2.yml \
  --parameter-overrides file://cloudformation/parameters/prod/compute-parameters.json \
  --capabilities CAPABILITY_IAM
```

### 2. Rolling Updates

Updates that replace resources gradually:

#### Launch Template Updates
- AMI changes
- User data modifications
- Instance type changes

#### Process
```yaml
AutoScalingGroup:
  UpdatePolicy:
    AutoScalingRollingUpdate:
      MinInstancesInService: 1
      MaxBatchSize: 1
      PauseTime: PT5M
      WaitOnResourceSignals: true
```

### 3. Blue-Green Deployments

Deploy parallel infrastructure for zero-downtime updates:

#### Process
1. Deploy new "green" environment
2. Test green environment thoroughly
3. Switch traffic to green environment
4. Decommission blue environment

```bash
# Deploy green environment
./scripts/deploy-environment.sh prod-green --with-rds

# Switch DNS/load balancer
# Cleanup blue environment
```

## Adding New Components

### 1. New Service Template

Create a new CloudFormation template:

```yaml
# cloudformation/templates/monitoring/cloudwatch.yml
AWSTemplateFormatVersion: '2010-09-09'
Description: 'CloudWatch dashboards and alarms'

Parameters:
  Environment:
    Type: String
  
  VpcStackName:
    Type: String

Resources:
  Dashboard:
    Type: AWS::CloudWatch::Dashboard
    Properties:
      DashboardName: !Sub '${Environment}-infrastructure'
```

### 2. Update Deployment Workflows

Add new component to GitHub Actions:

```yaml
deploy-monitoring:
  name: Deploy Monitoring
  runs-on: ubuntu-latest
  needs: [deploy-network, deploy-compute]
  if: ${{ inputs.deploy_monitoring == true }}
  steps:
    - name: Deploy CloudWatch Stack
      run: |
        aws cloudformation deploy \
          --stack-name ${ENVIRONMENT}-monitoring-stack \
          --template-file cloudformation/templates/monitoring/cloudwatch.yml
```

### 3. Update Scripts

Add component to deployment script:

```bash
# Deploy Monitoring if requested
if [[ "$DEPLOY_MONITORING" == "true" ]]; then
    deploy_stack \
        "${ENVIRONMENT}-monitoring-stack" \
        "cloudformation/templates/monitoring/cloudwatch.yml" \
        "cloudformation/parameters/${ENVIRONMENT}/monitoring-parameters.json" \
        "CloudWatch Monitoring"
fi
```

## Environment-Specific Configurations

### 1. Development Environment

**Characteristics:**
- Minimal resources for cost optimization
- Single AZ deployment
- Smaller instance types
- Reduced backup retention

```json
{
  "ParameterKey": "InstanceType",
  "ParameterValue": "t3.micro"
},
{
  "ParameterKey": "EnableMultiAZ",
  "ParameterValue": "false"
},
{
  "ParameterKey": "BackupRetentionPeriod",
  "ParameterValue": "1"
}
```

### 2. Production Environment

**Characteristics:**
- High availability across multiple AZs
- Larger instance types
- Enhanced monitoring and backup
- Auto Scaling enabled

```json
{
  "ParameterKey": "InstanceType",
  "ParameterValue": "t3.large"
},
{
  "ParameterKey": "EnableMultiAZ",
  "ParameterValue": "true"
},
{
  "ParameterKey": "BackupRetentionPeriod",
  "ParameterValue": "30"
}
```

## Cross-Account Deployment

### 1. OIDC Role Configuration

Configure OIDC role for cross-account access:

```yaml
AssumeRolePolicyDocument:
  Statement:
    - Effect: Allow
      Principal:
        AWS: arn:aws:iam::SOURCE-ACCOUNT:role/GitHubActionsRole
      Action: sts:AssumeRole
```

### 2. Cross-Account Deployment Process

```bash
# Assume role in target account
aws sts assume-role \
  --role-arn arn:aws:iam::TARGET-ACCOUNT:role/CrossAccountDeploymentRole \
  --role-session-name deployment-session

# Deploy infrastructure
./scripts/deploy-environment.sh prod
```

## Monitoring and Observability

### 1. Stack-Level Monitoring

Monitor CloudFormation stack health:

```yaml
StackStatusAlarm:
  Type: AWS::CloudWatch::Alarm
  Properties:
    AlarmName: !Sub '${Environment}-stack-status'
    MetricName: StackStatus
    Namespace: AWS/CloudFormation
```

### 2. Resource-Level Monitoring

Monitor individual resources:

```yaml
CPUAlarmHigh:
  Type: AWS::CloudWatch::Alarm
  Properties:
    MetricName: CPUUtilization
    Namespace: AWS/EC2
    Threshold: 80
    ComparisonOperator: GreaterThanThreshold
```

### 3. Cost Monitoring

Track costs by environment and component:

```yaml
Tags:
  - Key: Environment
    Value: !Ref Environment
  - Key: Component
    Value: Compute
  - Key: CostCenter
    Value: Engineering
```

## Best Practices for Reusability

### 1. Template Design

- Use parameters for all configurable values
- Implement conditions for optional resources
- Follow consistent naming conventions
- Include comprehensive documentation

### 2. Parameter Management

- Organize parameters by environment
- Use parameter validation
- Provide sensible defaults
- Document parameter purposes

### 3. Testing Strategy

- Validate templates before deployment
- Test in development environment first
- Use change sets for production updates
- Implement automated testing

### 4. Version Control

- Tag template versions
- Use semantic versioning
- Maintain backward compatibility
- Document breaking changes

## Troubleshooting Scaling Issues

### 1. Resource Limits

Check AWS service limits:

```bash
# Check EC2 limits
aws ec2 describe-account-attributes

# Check RDS limits
aws rds describe-account-attributes
```

### 2. Dependency Issues

Verify stack dependencies:

```bash
# Check stack exports
aws cloudformation list-exports

# Verify imports
aws cloudformation list-imports --export-name vpc-stack-VpcId
```

### 3. Update Failures

Handle failed updates:

```bash
# Check stack events
aws cloudformation describe-stack-events --stack-name failed-stack

# Cancel update if needed
aws cloudformation cancel-update-stack --stack-name failed-stack

# Continue rollback
aws cloudformation continue-update-rollback --stack-name failed-stack
```