# Example: Scaling Existing Environment

This example demonstrates how to scale and update an existing environment without disruption.

## Scenario

An existing development environment needs to be scaled up to handle increased load:

**Current State:**
- 1 t3.micro instance
- No load balancer
- Basic S3 storage
- No database

**Target State:**
- 3 t3.small instances with auto scaling
- Application Load Balancer
- Enhanced S3 storage with versioning
- MySQL RDS database

## Prerequisites

Existing infrastructure:
- `dev-vpc-stack` - VPC with subnets
- `dev-compute-stack` - Single EC2 instance
- `dev-storage-stack` - Basic S3 bucket

## Step 1: Update Compute Infrastructure

### Current Compute Parameters

```json
[
  {
    "ParameterKey": "InstanceType",
    "ParameterValue": "t3.micro"
  },
  {
    "ParameterKey": "MinSize",
    "ParameterValue": "1"
  },
  {
    "ParameterKey": "MaxSize",
    "ParameterValue": "1"
  },
  {
    "ParameterKey": "DesiredCapacity",
    "ParameterValue": "1"
  },
  {
    "ParameterKey": "EnableLoadBalancer",
    "ParameterValue": "false"
  }
]
```

### Updated Compute Parameters

Edit `cloudformation/parameters/dev/compute-parameters.json`:

```json
[
  {
    "ParameterKey": "Environment",
    "ParameterValue": "dev"
  },
  {
    "ParameterKey": "VpcStackName",
    "ParameterValue": "dev-vpc-stack"
  },
  {
    "ParameterKey": "InstanceType",
    "ParameterValue": "t3.small"
  },
  {
    "ParameterKey": "MinSize",
    "ParameterValue": "2"
  },
  {
    "ParameterKey": "MaxSize",
    "ParameterValue": "5"
  },
  {
    "ParameterKey": "DesiredCapacity",
    "ParameterValue": "3"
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
    "ParameterValue": "DevOps"
  }
]
```

### Deploy Compute Updates

#### Option A: GitHub Actions

1. Go to GitHub Actions → "Deploy AWS Infrastructure"
2. Configure inputs:
   - **Environment**: `dev`
   - **Deploy VPC**: `false`
   - **Deploy EC2**: `true`
   - **Deploy RDS**: `false`
   - **Deploy Storage**: `false`

#### Option B: AWS CLI

```bash
# Create change set to preview changes
aws cloudformation create-change-set \
  --stack-name dev-compute-stack \
  --template-body file://cloudformation/templates/compute/ec2.yml \
  --parameters file://cloudformation/parameters/dev/compute-parameters.json \
  --change-set-name scale-up-$(date +%Y%m%d-%H%M%S) \
  --capabilities CAPABILITY_IAM \
  --region eu-north-1

# Review the changes
aws cloudformation describe-change-set \
  --stack-name dev-compute-stack \
  --change-set-name scale-up-$(date +%Y%m%d-%H%M%S) \
  --region eu-north-1

# Execute the change set
aws cloudformation execute-change-set \
  --stack-name dev-compute-stack \
  --change-set-name scale-up-$(date +%Y%m%d-%H%M%S) \
  --region eu-north-1

# Wait for completion
aws cloudformation wait stack-update-complete \
  --stack-name dev-compute-stack \
  --region eu-north-1
```

### Monitor Rolling Update

The Auto Scaling Group will perform a rolling update:

```bash
# Monitor Auto Scaling Group activities
aws autoscaling describe-scaling-activities \
  --auto-scaling-group-name dev-asg \
  --region eu-north-1

# Check instance health
aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names dev-asg \
  --region eu-north-1 \
  --query 'AutoScalingGroups[0].Instances[*].[InstanceId,HealthStatus,LifecycleState]'
```

## Step 2: Add Database

### Create Database Parameters

Create `cloudformation/parameters/dev/database-parameters.json`:

```json
[
  {
    "ParameterKey": "Environment",
    "ParameterValue": "dev"
  },
  {
    "ParameterKey": "VpcStackName",
    "ParameterValue": "dev-vpc-stack"
  },
  {
    "ParameterKey": "DBEngine",
    "ParameterValue": "mysql"
  },
  {
    "ParameterKey": "DBInstanceClass",
    "ParameterValue": "db.t3.micro"
  },
  {
    "ParameterKey": "DBName",
    "ParameterValue": "devappdb"
  },
  {
    "ParameterKey": "DBUsername",
    "ParameterValue": "admin"
  },
  {
    "ParameterKey": "DBPassword",
    "ParameterValue": "DevPassword123"
  },
  {
    "ParameterKey": "AllocatedStorage",
    "ParameterValue": "20"
  },
  {
    "ParameterKey": "MaxAllocatedStorage",
    "ParameterValue": "50"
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
    "ParameterValue": "3"
  },
  {
    "ParameterKey": "ProjectName",
    "ParameterValue": "ProductionInfra"
  },
  {
    "ParameterKey": "Owner",
    "ParameterValue": "DevOps"
  }
]
```

### Deploy Database Stack

#### Option A: GitHub Actions

1. Go to GitHub Actions → "Deploy AWS Infrastructure"
2. Configure inputs:
   - **Environment**: `dev`
   - **Deploy VPC**: `false`
   - **Deploy EC2**: `false`
   - **Deploy RDS**: `true`
   - **Deploy Storage**: `false`

#### Option B: AWS CLI

```bash
aws cloudformation deploy \
  --stack-name dev-database-stack \
  --template-file cloudformation/templates/database/rds.yml \
  --parameter-overrides file://cloudformation/parameters/dev/database-parameters.json \
  --capabilities CAPABILITY_IAM \
  --region eu-north-1 \
  --tags Environment=dev Project=ProductionInfra Component=Database
```

### Monitor Database Creation

```bash
# Check database creation progress
aws rds describe-db-instances \
  --db-instance-identifier dev-mysql-db \
  --region eu-north-1 \
  --query 'DBInstances[0].[DBInstanceStatus,Endpoint.Address]'

# Wait for database to be available
aws rds wait db-instance-available \
  --db-instance-identifier dev-mysql-db \
  --region eu-north-1
```

## Step 3: Enhance Storage

### Update Storage Parameters

Edit `cloudformation/parameters/dev/storage-parameters.json`:

```json
[
  {
    "ParameterKey": "Environment",
    "ParameterValue": "dev"
  },
  {
    "ParameterKey": "ProjectName",
    "ParameterValue": "production-infra"
  },
  {
    "ParameterKey": "Owner",
    "ParameterValue": "DevOps"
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
    "ParameterValue": "60"
  }
]
```

### Deploy Storage Updates

```bash
aws cloudformation deploy \
  --stack-name dev-storage-stack \
  --template-file cloudformation/templates/storage/s3.yml \
  --parameter-overrides file://cloudformation/parameters/dev/storage-parameters.json \
  --capabilities CAPABILITY_IAM \
  --region eu-north-1 \
  --no-fail-on-empty-changeset
```

## Step 4: Verify Scaled Environment

### Check Load Balancer

```bash
# Get load balancer DNS
ALB_DNS=$(aws cloudformation describe-stacks \
  --stack-name dev-compute-stack \
  --region eu-north-1 \
  --query 'Stacks[0].Outputs[?OutputKey==`LoadBalancerDNS`].OutputValue' \
  --output text)

echo "Load Balancer DNS: $ALB_DNS"

# Test load balancer
curl http://$ALB_DNS
```

### Check Auto Scaling Group

```bash
# Verify instance count
aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names dev-asg \
  --region eu-north-1 \
  --query 'AutoScalingGroups[0].[MinSize,MaxSize,DesiredCapacity,Instances[].InstanceId]'

# Check instance health
aws elbv2 describe-target-health \
  --target-group-arn $(aws cloudformation describe-stacks \
    --stack-name dev-compute-stack \
    --region eu-north-1 \
    --query 'Stacks[0].Outputs[?OutputKey==`TargetGroupArn`].OutputValue' \
    --output text)
```

### Check Database Connectivity

```bash
# Get database endpoint
DB_ENDPOINT=$(aws cloudformation describe-stacks \
  --stack-name dev-database-stack \
  --region eu-north-1 \
  --query 'Stacks[0].Outputs[?OutputKey==`DatabaseEndpoint`].OutputValue' \
  --output text)

echo "Database Endpoint: $DB_ENDPOINT"

# Test from EC2 instance (requires SSH access)
# mysql -h $DB_ENDPOINT -u admin -p devappdb
```

### Verify S3 Enhancements

```bash
# Check bucket versioning
aws s3api get-bucket-versioning \
  --bucket production-infra-dev-app-588681235095

# Check bucket encryption
aws s3api get-bucket-encryption \
  --bucket production-infra-dev-app-588681235095

# List all buckets
aws s3 ls | grep production-infra-dev
```

## Step 5: Performance Testing

### Load Testing

Test the scaled environment:

```bash
# Install Apache Bench (if not available)
# sudo yum install httpd-tools

# Run load test
ab -n 1000 -c 10 http://$ALB_DNS/

# Monitor during load test
watch -n 5 'aws cloudwatch get-metric-statistics \
  --namespace AWS/ApplicationELB \
  --metric-name RequestCount \
  --dimensions Name=LoadBalancer,Value=app/dev-alb/1234567890abcdef \
  --start-time $(date -u -d "5 minutes ago" +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Sum'
```

### Auto Scaling Verification

Trigger auto scaling:

```bash
# Generate CPU load on instances to trigger scaling
# (Run this on EC2 instances)
# stress --cpu 2 --timeout 600s

# Monitor scaling activities
aws autoscaling describe-scaling-activities \
  --auto-scaling-group-name dev-asg \
  --region eu-north-1 \
  --max-items 5
```

## Step 6: Application Configuration Updates

### Update Application for Load Balancer

If your application needs to be aware of the load balancer:

```bash
# Update application configuration
# Example: Update database connection string
DB_ENDPOINT=$(aws cloudformation describe-stacks \
  --stack-name dev-database-stack \
  --region eu-north-1 \
  --query 'Stacks[0].Outputs[?OutputKey==`DatabaseEndpoint`].OutputValue' \
  --output text)

# Update application config file
echo "DATABASE_HOST=$DB_ENDPOINT" >> /opt/app/config/.env
echo "DATABASE_NAME=devappdb" >> /opt/app/config/.env
echo "DATABASE_USER=admin" >> /opt/app/config/.env
```

### Update Health Check Endpoint

Ensure your application responds to health checks:

```bash
# Create health check endpoint
cat > /var/www/html/health << EOF
{
  "status": "healthy",
  "timestamp": "$(date -u +%Y-%m-%dT%H:%M:%SZ)",
  "version": "1.0.0"
}
EOF
```

## Step 7: Monitoring and Alerting

### Set Up CloudWatch Dashboard

```bash
# Create dashboard configuration
cat > dev-dashboard.json << EOF
{
  "widgets": [
    {
      "type": "metric",
      "properties": {
        "metrics": [
          ["AWS/ApplicationELB", "RequestCount", "LoadBalancer", "app/dev-alb/1234567890abcdef"],
          ["AWS/ApplicationELB", "TargetResponseTime", "LoadBalancer", "app/dev-alb/1234567890abcdef"]
        ],
        "period": 300,
        "stat": "Average",
        "region": "eu-north-1",
        "title": "Load Balancer Metrics"
      }
    },
    {
      "type": "metric",
      "properties": {
        "metrics": [
          ["AWS/AutoScaling", "GroupDesiredCapacity", "AutoScalingGroupName", "dev-asg"],
          ["AWS/AutoScaling", "GroupInServiceInstances", "AutoScalingGroupName", "dev-asg"]
        ],
        "period": 300,
        "stat": "Average",
        "region": "eu-north-1",
        "title": "Auto Scaling Metrics"
      }
    }
  ]
}
EOF

# Create dashboard
aws cloudwatch put-dashboard \
  --dashboard-name "Dev-Environment-Scaled" \
  --dashboard-body file://dev-dashboard.json
```

### Configure Alerts

```bash
# Create SNS topic for alerts
aws sns create-topic --name dev-infrastructure-alerts --region eu-north-1

# Subscribe to alerts (replace with your email)
aws sns subscribe \
  --topic-arn arn:aws:sns:eu-north-1:588681235095:dev-infrastructure-alerts \
  --protocol email \
  --notification-endpoint your-email@example.com

# Create high CPU alarm
aws cloudwatch put-metric-alarm \
  --alarm-name "dev-high-cpu" \
  --alarm-description "High CPU utilization in dev environment" \
  --metric-name CPUUtilization \
  --namespace AWS/EC2 \
  --statistic Average \
  --period 300 \
  --threshold 80 \
  --comparison-operator GreaterThanThreshold \
  --evaluation-periods 2 \
  --alarm-actions arn:aws:sns:eu-north-1:588681235095:dev-infrastructure-alerts \
  --dimensions Name=AutoScalingGroupName,Value=dev-asg
```

## Results Summary

### Before Scaling

- **Instances**: 1 × t3.micro
- **Availability**: Single point of failure
- **Load Balancing**: None
- **Database**: None
- **Storage**: Basic S3 bucket
- **Monitoring**: Basic CloudWatch metrics

### After Scaling

- **Instances**: 3 × t3.small (auto scaling 2-5)
- **Availability**: Multi-AZ with load balancer
- **Load Balancing**: Application Load Balancer
- **Database**: MySQL RDS with automated backups
- **Storage**: Enhanced S3 with versioning and encryption
- **Monitoring**: Comprehensive dashboards and alerts

### Performance Improvements

- **Capacity**: 3x increase in compute capacity
- **Reliability**: Eliminated single points of failure
- **Scalability**: Automatic scaling based on demand
- **Data Persistence**: Database for application data
- **Security**: Enhanced encryption and access controls

### Cost Impact

**Before**: ~$8/month (1 × t3.micro)
**After**: ~$85/month
- 3 × t3.small: ~$45/month
- Application Load Balancer: ~$22/month
- RDS db.t3.micro: ~$13/month
- Enhanced S3 storage: ~$5/month

## Rollback Plan

If issues occur, rollback to previous configuration:

```bash
# Rollback compute stack
aws cloudformation cancel-update-stack \
  --stack-name dev-compute-stack \
  --region eu-north-1

# Or continue rollback if needed
aws cloudformation continue-update-rollback \
  --stack-name dev-compute-stack \
  --region eu-north-1

# Remove database if needed
aws cloudformation delete-stack \
  --stack-name dev-database-stack \
  --region eu-north-1
```

## Best Practices Applied

1. **Change Sets**: Used change sets to preview updates
2. **Rolling Updates**: Maintained availability during scaling
3. **Monitoring**: Added comprehensive monitoring and alerting
4. **Incremental Changes**: Scaled components independently
5. **Testing**: Verified each component after deployment
6. **Documentation**: Documented all changes and configurations