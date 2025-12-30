# AWS Production Infrastructure Deployment

A comprehensive, production-ready AWS infrastructure deployment solution using CloudFormation, GitHub Actions, and OIDC authentication.

## 🏗️ Architecture Overview

- **CloudFormation** for Infrastructure as Code with modular design
- **GitHub Actions** for CI/CD automation with OIDC authentication
- **Option-driven deployment** for flexible resource provisioning
- **Reusable and scalable** architecture supporting both new and existing environments
- **Cross-account ready** for enterprise deployments

## 📋 Project Structure

```
aws-production-infra/
├── .github/workflows/           # GitHub Actions workflows
│   ├── deploy-infrastructure.yml
│   └── validate-templates.yml
├── cloudformation/             # CloudFormation templates
│   ├── templates/
│   │   ├── network/           # VPC, Subnets, IGW, NAT
│   │   ├── compute/           # EC2, Auto Scaling, ECS
│   │   ├── storage/           # S3, EBS
│   │   ├── database/          # RDS
│   │   └── iam/              # IAM roles and policies
│   └── parameters/           # Environment-specific parameters
├── scripts/                   # Utility scripts
├── docs/                     # Documentation
└── examples/                 # Usage examples
```

## 🚀 Quick Start

### Prerequisites
- AWS Account: 588681235095
- Region: eu-north-1
- GitHub repository with admin access
- AWS CLI configured

### Deployment Options
- **New Environment**: Deploy complete infrastructure from scratch
- **Existing Environment**: Update or scale existing resources
- **Component-specific**: Deploy only selected components (VPC, EC2, RDS, etc.)

## 🔐 Security Features

- OIDC-based authentication (no access keys)
- Least-privilege IAM policies
- Cross-account deployment ready
- Repository and branch restrictions

## 📈 Scalability Features

- Modular CloudFormation templates
- Option-driven resource creation
- Parameter-based configuration
- Stack update support without replacement
- Cross-stack references and outputs

## 🎯 Target Environment

- **AWS Account**: 588681235095
- **Region**: eu-north-1
- **IAM Role**: arn:aws:iam::588681235095:role/GitHubActionsCloudFormationRole

## 📚 Documentation

See the `docs/` directory for comprehensive guides and examples.