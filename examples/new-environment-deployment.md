# Example: New Environment Deployment

This example demonstrates deploying a complete new environment from scratch.

## Scenario

Deploy a new QA environment with the following requirements:
- Complete VPC infrastructure
- Auto Scaling EC2 instances with load balancer
- S3 storage buckets
- MySQL RDS database
- Region: eu-north-1

## Prerequisites

1. OIDC role is set up and working
2. GitHub repository has the infrastructure code
3. Parameter files are configured for QA environment

## Step 1: Prepare QA Parameters

Create QA-specific parameter files:

```bash
mkdir -p cloudformation/parameters/qa
```

### VPC Parameters (`cloudformation/parameters/qa/vpc-parameters.json`)

```json
[
  {
    "ParameterKey": "Environment",
    "ParameterValue": "qa"
  },
  {
    "ParameterKey": "VpcCidr",
    "ParameterValue": "10.2.0.0/16"
  },
  {
    "ParameterKey": "PublicSubnet1Cidr",
    "ParameterValue": "10.2.1.0/24"
  },
  {
    "ParameterKey": "PublicSubnet2Cidr",
    "ParameterValue": "10.2.2.0/24"
  },
  {
    "ParameterKey": "PrivateSubnet1Cidr",
    "ParameterValue": "10.2.10.0/24"
  },
  {
    "ParameterKey": "PrivateSubnet2Cidr",
    "ParameterValue": "10.2.11.0/24"
  },
  {
    "ParameterKey": "EnableNatGateway",
    "ParameterValue": "true"
  },
  {
    "ParameterKey": "ProjectName",
    "ParameterValue": "ProductionInfra"
  },
  {
    "ParameterKey": "Owner",
    "ParameterValue": "QATeam"
  }
]
```

### Compute Parameters (`cloudformation/parameters/qa/compute-parameters.json`)

```json
[
  {
    "ParameterKey": "Environment",
    "ParameterValue": "qa"
  },
  {
    "ParameterKey": "VpcStackName",
    "ParameterValue": "qa-vpc-stack"
  },
  {
    "ParameterKey": "InstanceType",
    "ParameterValue": "t3.small"
  },
  {
    "ParameterKey": "MinSize",
    "ParameterValue": "1"
  },
  {
    "ParameterKey": "MaxSize",
    "ParameterValue": "4"
  },
  {
    "ParameterKey": "DesiredCapacity",
    "ParameterValue": "2"
  },
  {
    "ParameterKey": "OperatingSystem",
    "ParameterValue": "AmazonLinux2"
  },
  {
    "ParameterKey": "EnableLoadBalancer",
    "ParameterValue": "true"
  },
  {
    "ParameterKey": "ProjectName",
    "ParameterValue": "ProductionInfra"
  },
  {
    "ParameterKey": "Owner",
    "ParameterValue": "QATeam"
  }
]
```

### Storage Parameters (`cloudformation/parameters/qa/storage-parameters.json`)

```json
[
  {
    "ParameterKey": "Environment",
    "ParameterValue": "qa"
  },
  {
    "ParameterKey": "ProjectName",
    "ParameterValue": "production-infra"
  },
  {
    "ParameterKey": "Owner",
    "ParameterValue": "QATeam"
  },
  {
    "ParameterKey": "EnableVersioning",
    "ParameterValue": "true"
  },
  {
    "ParameterKey": "EnableEncryption",
    "ParameterValue": "true"
  },
  {
    "ParameterKey": "EnableLogging",
    "ParameterValue": "true"
  },
  {
    "ParameterKey": "RetentionDays",
    "ParameterValue": "90"
  }
]
```

### Database Parameters (`cloudformation/parameters/qa/database-parameters.json`)

```json
[
  {
    "ParameterKey": "Environment",
    "ParameterValue": "qa"
  },
  {
    "ParameterKey": "VpcStackName",
    "ParameterValue": "qa-vpc-stack"
  },
  {
    "ParameterKey": "DBEngine",
    "ParameterValue": "mysql"
  },
  {
    "ParameterKey": "DBInstanceClass",
    "ParameterValue": "db.t3.small"
  },
  {
    "ParameterKey": "DBName",
    "ParameterValue": "qaappdb"
  },
  {
    "ParameterKey": "DBUsername",
    "ParameterValue": "admin"
  },
  {
    "ParameterKey": "DBPassword",
    "ParameterValue": "QASecurePassword123"
  },
  {
    "ParameterKey": "AllocatedStorage",
    "ParameterValue": "50"
  },
  {
    "ParameterKey": "MaxAllocatedStorage",
    "ParameterValue": "100"
  },
  {
    "ParameterKey": "EnableMultiAZ",
    "ParameterValue": "false"
  },
  {
    "ParameterKey": "EnableEncryption",
    "ParameterValue": "true"
  },
  {
    "ParameterKey": "BackupRetentionPeriod",
    "ParameterValue": "7"
  },
  {
    "ParameterKey": "PreferredBackupWindow",
    "ParameterValue": "03:00-04:00"
  },
  {
    "ParameterKey": "PreferredMaintenanceWindow",
    "ParameterValue": "sun:04:00-sun:05:00"
  },
  {
    "ParameterKey": "ProjectName",
    "ParameterValue": "ProductionInfra"
  },
  {
    "ParameterKey": "Owner",
    "ParameterValue": "QATeam"
  }
]
```

## Step 2: Deploy Using GitHub Actions

1. Navigate to your GitHub repository
2. Go to **Actions** tab
3. Select **Deploy AWS Infrastructure** workflow
4. Click **Run workflow**
5. Configure the deployment:

```yaml
Environment: qa
Deploy VPC infrastructure: ✓ true
Deploy EC2 instances: ✓ true  
Deploy RDS database: ✓ true
Deploy S3 storage: ✓ true
AWS Region: eu-north-1
IAM Role ARN: arn:aws:iam::588681235095:role/GitHubActionsCloudFormationRole
```

6. Click **Run workflow**

## Step 3: Monitor Deployment

### GitHub Actions Logs

Monitor the deployment progress in GitHub Actions:

1. **Validate** - CloudFormation template validation
2. **Deploy Network** - VPC, subnets, gateways
3. **Deploy Storage** - S3 buckets and policies
4. **Deploy Compute** - EC2 instances and load balancer
5. **Deploy Database** - RDS instance and security groups

### AWS Console

Monitor in AWS CloudFormation console:

1. Go to [CloudFormation Console](https://console.aws.amazon.com/cloudformation/home?region=eu-north-1)
2. Watch stack creation progress:
   - `qa-vpc-stack`
   - `qa-storage-stack`
   - `qa-compute-stack`
   - `qa-database-stack`

## Step 4: Verify Deployment

### Check Stack Outputs

```bash
# VPC outputs
aws cloudformation describe-stacks \
  --stack-name qa-vpc-stack \
  --region eu-north-1 \
  --query 'Stacks[0].Outputs'

# Compute outputs (Load Balancer DNS)
aws cloudformation describe-stacks \
  --stack-name qa-compute-stack \
  --region eu-north-1 \
  --query 'Stacks[0].Outputs[?OutputKey==`LoadBalancerDNS`].OutputValue' \
  --output text

# Database outputs
aws cloudformation describe-stacks \
  --stack-name qa-database-stack \
  --region eu-north-1 \
  --query 'Stacks[0].Outputs'
```

### Test Application Access

```bash
# Get load balancer DNS
ALB_DNS=$(aws cloudformation describe-stacks \
  --stack-name qa-compute-stack \
  --region eu-north-1 \
  --query 'Stacks[0].Outputs[?OutputKey==`LoadBalancerDNS`].OutputValue' \
  --output text)

# Test HTTP access
curl http://$ALB_DNS

# Expected response: Hello from qa environment
```

### Verify Database Connectivity

```bash
# Get database endpoint
DB_ENDPOINT=$(aws cloudformation describe-stacks \
  --stack-name qa-database-stack \
  --region eu-north-1 \
  --query 'Stacks[0].Outputs[?OutputKey==`DatabaseEndpoint`].OutputValue' \
  --output text)

# Test connection (from EC2 instance)
mysql -h $DB_ENDPOINT -u admin -p qaappdb
```

### Check S3 Buckets

```bash
# List created buckets
aws s3 ls | grep production-infra-qa

# Expected buckets:
# production-infra-qa-app-588681235095
# production-infra-qa-logs-588681235095
```

## Step 5: Post-Deployment Configuration

### Update DNS Records

If using custom domain:

```bash
# Create Route 53 record pointing to load balancer
aws route53 change-resource-record-sets \
  --hosted-zone-id Z123456789 \
  --change-batch '{
    "Changes": [{
      "Action": "CREATE",
      "ResourceRecordSet": {
        "Name": "qa.example.com",
        "Type": "CNAME",
        "TTL": 300,
        "ResourceRecords": [{"Value": "'$ALB_DNS'"}]
      }
    }]
  }'
```

### Configure Application

Deploy application to the new infrastructure:

```bash
# Example: Deploy application using CodeDeploy or similar
aws deploy create-deployment \
  --application-name MyApp \
  --deployment-group-name qa-deployment-group \
  --s3-location bucket=my-app-deployments,key=qa/app-v1.0.zip
```

### Set Up Monitoring

Configure CloudWatch dashboards and alarms:

```bash
# Create custom dashboard
aws cloudwatch put-dashboard \
  --dashboard-name "QA-Infrastructure" \
  --dashboard-body file://qa-dashboard.json
```

## Expected Results

After successful deployment, you should have:

### Infrastructure Components

- **VPC**: `qa-vpc` with CIDR 10.2.0.0/16
- **Subnets**: 2 public (10.2.1.0/24, 10.2.2.0/24) and 2 private (10.2.10.0/24, 10.2.11.0/24)
- **NAT Gateway**: For private subnet internet access
- **Load Balancer**: Application Load Balancer with public access
- **Auto Scaling Group**: 2 t3.small instances (min: 1, max: 4)
- **RDS Database**: MySQL db.t3.small with 50GB storage
- **S3 Buckets**: Application and logging buckets with encryption

### Security Configuration

- **Security Groups**: Properly configured for web traffic and database access
- **IAM Roles**: EC2 instances with CloudWatch and SSM permissions
- **Encryption**: RDS and S3 encryption enabled
- **Network**: Private subnets for compute and database resources

### Monitoring and Backup

- **CloudWatch Alarms**: CPU, memory, and database monitoring
- **Auto Scaling Policies**: Scale up/down based on CPU utilization
- **RDS Backups**: 7-day retention with automated backups
- **S3 Lifecycle**: Automatic transition to cheaper storage classes

## Cost Estimation

Approximate monthly costs for QA environment:

- **EC2 Instances**: 2 × t3.small = ~$30/month
- **NAT Gateway**: ~$45/month
- **Application Load Balancer**: ~$22/month
- **RDS Database**: db.t3.small = ~$25/month
- **S3 Storage**: ~$5/month (estimated)
- **Data Transfer**: ~$10/month (estimated)

**Total**: ~$137/month

## Cleanup

To remove the QA environment:

```bash
# Delete stacks in reverse order
aws cloudformation delete-stack --stack-name qa-database-stack --region eu-north-1
aws cloudformation delete-stack --stack-name qa-compute-stack --region eu-north-1
aws cloudformation delete-stack --stack-name qa-storage-stack --region eu-north-1
aws cloudformation delete-stack --stack-name qa-vpc-stack --region eu-north-1
```

## Troubleshooting

### Common Issues

1. **Stack Creation Failed**
   - Check CloudFormation events for specific error
   - Verify parameter values are correct
   - Ensure service limits aren't exceeded

2. **Load Balancer Health Checks Failing**
   - Check security group rules
   - Verify application is running on port 80
   - Check instance user data script

3. **Database Connection Issues**
   - Verify security group allows database port
   - Check VPC and subnet configuration
   - Ensure database is in available state

### Getting Help

```bash
# Check stack events
aws cloudformation describe-stack-events \
  --stack-name qa-vpc-stack \
  --region eu-north-1

# Check resource status
aws cloudformation describe-stack-resources \
  --stack-name qa-compute-stack \
  --region eu-north-1
```