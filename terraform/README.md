# PsychadelicsAI AWS Infrastructure

This directory contains Terraform configuration for deploying the PsychadelicsAI application on AWS.

## Architecture

```
Internet → ALB → ECS (Fargate) → Next.js Application
                ↓
        CloudFront → S3 (Static Assets)
```

### Components

- **VPC**: Custom VPC with public/private subnets across 2 AZs
- **ECS Fargate**: Containerized Next.js application
- **ALB**: Application Load Balancer for traffic distribution
- **ECR**: Container registry for Docker images
- **CloudFront**: CDN for static assets
- **S3**: Bucket for static assets (JS, CSS, images)
- **Security Groups**: Network security rules
- **IAM**: Roles and policies for ECS tasks and GitHub Actions

## Prerequisites

1. **AWS CLI** configured with appropriate permissions
2. **Docker** for building container images
3. **Terraform Cloud** account with appropriate workspace access

## State Management

This project uses **Terraform Cloud** for remote state management and collaboration. State is stored in Terraform Cloud workspace:

- `psychadelics-ai-production` - Production environment

No local Terraform installation is required for infrastructure deployments via GitHub Actions.

## Deployment Overview

This project has **two separate deployment processes**:

1. **Infrastructure Deployment** (Terraform) - Provisions AWS resources (VPC, ECS, ALB, CloudFront, S3, etc.)
2. **Application Deployment** (Docker/ECS) - Builds and deploys application code to existing infrastructure

### Infrastructure Deployment (Terraform)

Manages the underlying AWS infrastructure via Terraform Cloud and GitHub Actions.

#### Automated Planning (Pull Requests)

When you open a pull request with changes to the `terraform/` directory, GitHub Actions automatically:

1. Runs a **speculative plan** for the production environment
2. Posts the plan output as a comment on your PR
3. **Does not hold a lock** - multiple PRs can be planned simultaneously
4. Provides a link to view the full plan in Terraform Cloud

This allows you to review infrastructure changes before merging.

#### Manual Apply (Infrastructure Changes)

After your PR is approved and you're ready to apply infrastructure changes:

**Deploy Infrastructure to Production:**

Production infrastructure can **only** be deployed from the `main` branch:

1. Merge your PR to `main`
2. Go to **Actions** tab in GitHub
3. Select **"Terraform Apply"** workflow
4. Click **"Run workflow"**
5. Confirm the apply

**Safety**: The workflow will fail with an error if you attempt to deploy production infrastructure from any branch other than `main`.

### Application Deployment (Docker/ECS)

Builds Docker images and deploys application code to ECS services.

#### Automatic Deployment

**Production:**

- Automatically deploys when PRs are merged to `main`

#### Manual Deployment

**Deploy Application to Production:**

Production applications can only be deployed from `main`:

1. Ensure your changes are merged to `main`
2. Go to **Actions** tab in GitHub
3. Select **"Deploy to Production"** workflow
4. Click **"Run workflow"**
5. Confirm

**Note**: Application deployment requires that the infrastructure already exists. Always run Terraform first for new environments.

### Local Development (Optional)

For local testing with Terraform CLI:

```bash
# Install Terraform >= 1.0
# Configure Terraform Cloud authentication
terraform login

# Initialize
terraform init

# Plan for production
terraform plan -var-file=environments/production.tfvars
```

**Note**: Production deployments via local Terraform should be avoided. Use GitHub Actions for consistency and audit trails.

## GitHub Actions Workflows

This project includes GitHub Actions workflows for both infrastructure and application deployment:

### Infrastructure Workflows

#### Terraform Plan (`.github/workflows/terraform-plan.yml`)

- **Trigger**: Automatically runs on pull requests that modify `terraform/` files
- **Behavior**:
  - Runs speculative plan for production
  - Posts plan results as PR comments
  - Does not hold Terraform locks (multiple PRs can run simultaneously)
  - Provides links to detailed plans in Terraform Cloud
- **Purpose**: Preview infrastructure changes before merging

#### Terraform Apply (`.github/workflows/terraform-apply.yml`)

- **Trigger**: Manual workflow dispatch only
- **Behavior**:
  - **Only** runs from `main` branch (enforced with validation step)
  - Applies infrastructure changes via Terraform Cloud
  - Includes branch and commit information in apply comments
- **Purpose**: Deploy approved infrastructure changes

### Application Deployment Workflows

#### Deploy to Production (`.github/workflows/deploy-production.yml`)

- **Trigger**:
  - Automatically when PRs are merged to `main`
  - Manual workflow dispatch from `main` branch only
- **Behavior**:
  - Builds Docker image for frontend
  - Pushes image to ECR (tagged with commit SHA and `latest`)
  - Extracts and uploads static assets to S3
  - Forces new ECS service deployment
- **Purpose**: Deploy application code to production environment

## Post-Deployment Configuration

### 1. Update ASSET_PREFIX in Deployment Workflow

After the first Terraform deployment, you need to update the CloudFront URL in the deployment workflow:

1. Get the CloudFront distribution URL from Terraform Cloud outputs:
   ```bash
   terraform output cloudfront_url
   ```
   Or view it in the Terraform Cloud workspace outputs.

2. Update `.github/workflows/deploy-production.yml`:
   - Find the `ASSET_PREFIX` environment variable in the `build-frontend` job
   - Replace `https://CHANGE_ME.cloudfront.net` with your actual CloudFront URL

### 2. Set Environment Variables

After deployment, set any required environment variables in AWS Systems Manager Parameter Store or Secrets Manager if needed.

### 2. Deploy Application

Application deployment is typically handled automatically by the GitHub Actions workflows (see "Application Deployment" section above).

For manual builds and pushes (if needed):

```bash
# Get ECR repository URL from Terraform Cloud outputs
# (or run locally: terraform output frontend_ecr_repository_url)

# Login to ECR
aws ecr get-login-password --region us-east-2 | docker login --username AWS --password-stdin <account-id>.dkr.ecr.us-east-2.amazonaws.com

# Build and push frontend
docker build -t <frontend-ecr-url>:latest .
docker push <frontend-ecr-url>:latest

# Force ECS service update
aws ecs update-service --cluster <cluster-name> --service <service-name> --force-new-deployment --region us-east-2
```

**Recommended**: Use the GitHub Actions workflows instead of manual builds for consistency and audit trails.

### 3. Access the Application

```bash
# Get the application URL from Terraform Cloud outputs
# (or run locally: terraform output application_url)
```

Visit the URL shown in the Terraform Cloud workspace outputs.

## Infrastructure Details

### Networking

- **VPC**: 10.0.0.0/16
- **Public Subnets**: 10.0.0.0/24, 10.0.1.0/24 (for ALB)
- **Private Subnets**: 10.0.10.0/24, 10.0.11.0/24 (for ECS)

### Security

- **ALB Security Group**: Allows HTTP/HTTPS from internet
- **ECS Security Group**: Allows traffic from ALB

### ECS Services

- **Frontend**: Next.js application on port 3000
- **Task CPU**: 512 units (configurable)
- **Task Memory**: 1024 MB (configurable)

### Static Assets

- **S3 Bucket**: Stores static assets (JS, CSS, images)
- **CloudFront**: CDN distribution for static assets
- **Cache Policy**: Long TTL for immutable Next.js static files

## Useful Commands

### View Logs

```bash
# ECS logs
aws logs tail /ecs/psychadelics-ai-production --follow
```

### Scale Services

To scale services, update the `ecs_desired_count` variable in the environment file (`environments/production.tfvars`), then create a PR. After the PR is merged, run the "Terraform Apply" workflow.

## Cleanup

To destroy resources:

1. Update the Terraform configuration to destroy specific resources, or
2. Use the Terraform Cloud UI to queue a destroy plan
3. Alternatively, run locally with proper authentication:
   ```bash
   terraform destroy -var-file=environments/production.tfvars
   ```

**Warning**: This will delete all resources. Ensure you have backups of any important data.

## Troubleshooting

### Common Issues

1. **ECS tasks failing to start**

   - Check CloudWatch logs: `/ecs/psychadelics-ai-production`
   - Verify container images are pushed to ECR
   - Check security group rules

2. **ALB health checks failing**
   - Verify ECS tasks are running
   - Check health check path: `/`
   - Verify security groups allow ALB → ECS traffic

3. **Static assets not loading**
   - Verify S3 bucket has files uploaded
   - Check CloudFront distribution status
   - Verify CloudFront origin access control configuration

### Monitoring

- **Terraform Cloud**: View run history, state changes, and apply logs
- **CloudWatch**: Application and infrastructure logs
- **ECS Console**: Service and task status
- **ALB Console**: Target group health
- **GitHub Actions**: Deployment history and workflow runs

## Cost Optimization

- Use `t3.micro` instances for development
- Enable Fargate Spot for non-critical workloads
- Set up CloudWatch alarms for cost monitoring
- Use lifecycle policies for ECR cleanup

## Security Best Practices

- Use IAM roles with minimal permissions
- Enable VPC Flow Logs for network monitoring
- Regular security group reviews
- Enable CloudTrail for API auditing

