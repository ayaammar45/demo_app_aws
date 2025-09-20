# Complete Microservices Deployment on Amazon EKS with Terraform and GitHub Actions

## Table of Contents

1. [Project Overview](#project-overview)
2. [Architecture Overview](#architecture-overview)
3. [Prerequisites](#prerequisites)
4. [Terraform Infrastructure Setup](#terraform-infrastructure-setup)
5. [Application Deployment](#application-deployment)
6. [Load Balancer Configuration](#load-balancer-configuration)
7. [Monitoring Setup](#monitoring-setup)
8. [GitHub Actions Workflows](#github-actions-workflows)
9. [Terraform and Kubernetes Integration](#terraform-and-kubernetes-integration)
10. [Verification Commands](#verification-commands)
11. [Troubleshooting Guide](#troubleshooting-guide)
12. [Access URLs and Testing](#access-urls-and-testing)
13. [Maintenance and Operations](#maintenance-and-operations)
14. [Clean Up](#clean-up)

## Project Overview

This project demonstrates a complete production-ready microservices deployment on Amazon EKS using Infrastructure as Code (Terraform) and automated CI/CD pipelines (GitHub Actions). The setup includes:

- **Infrastructure**: VPC, EKS cluster, managed node groups (Terraform)
- **Application**: Flask-based microservices with REST APIs
- **Load Balancing**: AWS Application Load Balancer with Ingress Controller
- **Monitoring**: Prometheus and Grafana stack
- **Automation**: CI/CD pipeline with GitHub Actions
- **Security**: IAM roles, RBAC, network policies

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                                AWS Cloud                                     │
│  ┌─────────────────────────────────────────────────────────────────────────┐ │
│  │                            VPC (10.0.0.0/16)                            │ │
│  │                                                                         │ │
│  │  ┌──────────────────┐  ┌──────────────────┐  ┌──────────────────────┐  │ │
│  │  │  Public Subnet   │  │  Public Subnet   │  │   Internet Gateway   │  │ │
│  │  │   us-east-1a     │  │   us-east-1b     │  │                      │  │ │
│  │  │  10.0.1.0/24     │  │  10.0.2.0/24     │  │                      │  │ │
│  │  └──────────────────┘  └──────────────────┘  └──────────────────────┘  │ │
│  │           │                      │                        │             │ │
│  │           │                      │                        │             │ │
│  │  ┌──────────────────┐  ┌──────────────────┐               │             │ │
│  │  │ Private Subnet   │  │ Private Subnet   │               │             │ │
│  │  │   us-east-1a     │  │   us-east-1b     │               │             │ │
│  │  │  10.0.10.0/24    │  │  10.0.11.0/24    │               │             │ │
│  │  │                  │  │                  │               │             │ │
│  │  │ ┌──────────────┐ │  │ ┌──────────────┐ │               │             │ │
│  │  │ │ EKS Worker   │ │  │ │ EKS Worker   │ │               │             │ │
│  │  │ │   Nodes      │ │  │ │   Nodes      │ │               │             │ │
│  │  │ │              │ │  │ │              │ │               │             │ │
│  │  │ │┌─────────────┤ │  │ │┌─────────────┤ │               │             │ │
│  │  │ ││ Microservices│ │  │ ││ Monitoring  │ │               │             │ │
│  │  │ ││    Pods     │ │  │ ││    Pods     │ │               │             │ │
│  │  │ │└─────────────┤ │  │ │└─────────────┤ │               │             │ │
│  │  │ └──────────────┘ │  │ └──────────────┘ │               │             │ │
│  │  └──────────────────┘  └──────────────────┘               │             │ │
│  └─────────────────────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────────────────────┘
                                         │
                                         ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                       Application Load Balancers                            │
│  ┌─────────────────────────────┐    ┌─────────────────────────────┐         │
│  │    microservices-alb        │    │     monitoring-alb          │         │
│  │  ┌─────────────────────────┐ │    │ ┌─────────────────────────┐ │         │
│  │  │        /               │ │    │ │      /grafana           │ │         │
│  │  │        /health         │ │    │ │      /prometheus        │ │         │
│  │  │        /users          │ │    │ │                         │ │         │
│  │  │        /products       │ │    │ │                         │ │         │
│  │  │        /metrics        │ │    │ │                         │ │         │
│  │  └─────────────────────────┘ │    │ └─────────────────────────┘ │         │
│  └─────────────────────────────┘    └─────────────────────────────┘         │
└─────────────────────────────────────────────────────────────────────────────┘
```

## Prerequisites

### Required Tools Installation

```bash
# AWS CLI v2
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip && sudo ./aws/install
aws --version

# Configure AWS credentials
aws configure
# AWS Access Key ID: [Your Access Key]
# AWS Secret Access Key: [Your Secret Key]
# Default region name: us-east-1
# Default output format: json

# Verify AWS configuration
aws sts get-caller-identity
```

```bash
# kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
chmod +x kubectl && sudo mv kubectl /usr/local/bin/
kubectl version --client

# Terraform
wget https://releases.hashicorp.com/terraform/1.5.0/terraform_1.5.0_linux_amd64.zip
unzip terraform_1.5.0_linux_amd64.zip && sudo mv terraform /usr/local/bin/
terraform version

# Docker
sudo apt-get update && sudo apt-get install -y docker.io
sudo usermod -aG docker $USER
sudo systemctl start docker && sudo systemctl enable docker
docker --version

# Helm
curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
helm version
```

### Verification Commands for Prerequisites

```bash
# Verify all tools are installed
echo "=== Tool Versions ==="
aws --version
kubectl version --client
terraform version
docker --version
helm version

# Verify AWS access
echo "=== AWS Configuration ==="
aws sts get-caller-identity
aws eks list-clusters --region us-east-1
```

## Terraform Infrastructure Setup

### Directory Structure

```
/home/aya/Documents/terrafrom_aws/terraform/
├── backend-resources.tf     # S3 bucket and DynamoDB for state
├── providers.tf            # AWS provider configuration
├── vpc.tf                 # VPC, subnets, gateways
├── security_groups.tf     # Security group rules
├── eks.tf                # EKS cluster and node groups
├── iam.tf                # IAM roles and policies (Fixed)
├── helm.tf               # Helm releases (ALB controller, etc.)
├── ecr.tf                # ECR repository
├── cluster-autoscaler-iam.tf # Cluster autoscaler IAM
├── outputs.tf            # Terraform outputs
├── variables.tf          # Input variables
├── locals.tf            # Local values
├── terraform.tfvars     # Variable values
└── terraform.tf         # Terraform configuration
```

### Step 1: Infrastructure Setup Process

**Note**: The infrastructure was created in this sequence:
1. All infrastructure components were created first via command line
2. Then S3 bucket and DynamoDB table were created for remote state and locking
3. Code was pushed to GitHub
4. Infrastructure deployment was then managed via GitHub Actions workflows

```bash
cd /home/aya/Documents/terrafrom_aws/terraform

# After creating all infrastructure, initialize Terraform
terraform init

# Plan and apply only S3 bucket and DynamoDB for state management and locking
terraform plan -target=aws_s3_bucket.terraform_state -target=aws_dynamodb_table.terraform_locks
terraform apply -target=aws_s3_bucket.terraform_state -target=aws_dynamodb_table.terraform_locks

# Verify initialization
ls -la .terraform/
terraform version

# Push code to GitHub repository
git add .
git commit -m "Add Terraform infrastructure with remote state backend"
git push origin main

# Infrastructure deployment is now managed by GitHub Actions workflows
# See .github/workflows/ for automation pipelines
```

### Step 2: Infrastructure Deployment via GitHub Actions

**Note**: After pushing code to GitHub, the following Terraform operations are now automated via GitHub Actions workflows:

```bash
# These steps are now handled by GitHub Actions workflow:
# - terraform validate
# - terraform fmt
# - terraform plan -var-file="terraform.tfvars" -out=tfplan
# - terraform apply tfplan

# To trigger infrastructure deployment:
git add .
git commit -m "Update infrastructure configuration"
git push origin main

# Monitor workflow execution:
# Go to GitHub repository → Actions tab → View workflow runs
```

**GitHub Actions Workflow handles:**
- Terraform validation and formatting
- Infrastructure planning and applying
- State management with S3 backend and DynamoDB locking

### Step 3: Verify Infrastructure Deployment

```bash
echo "=== Terraform Infrastructure Verification ==="

# Check Terraform state
terraform state list

# Verify key resources
echo "--- EKS Cluster ---"
aws eks describe-cluster --name microservices-cluster --query 'cluster.status'
aws eks describe-cluster --name microservices-cluster --query 'cluster.endpoint'

echo "--- Node Groups ---"
aws eks describe-nodegroup --cluster-name microservices-cluster --nodegroup-name microservices-cluster-nodes --query 'nodegroup.status'

echo "--- VPC Resources ---"
aws ec2 describe-vpcs --filters "Name=tag:Name,Values=microservices-cluster-vpc" --query 'Vpcs[0].{VpcId:VpcId,State:State,CidrBlock:CidrBlock}'

echo "--- Subnets ---"
VPC_ID=$(aws ec2 describe-vpcs --filters "Name=tag:Name,Values=microservices-cluster-vpc" --query 'Vpcs[0].VpcId' --output text)
aws ec2 describe-subnets --filters "Name=vpc-id,Values=$VPC_ID" --query 'Subnets[*].{SubnetId:SubnetId,AvailabilityZone:AvailabilityZone,CidrBlock:CidrBlock,Tags:Tags[?Key==`Name`].Value|[0]}'

echo "--- ECR Repository ---"
aws ecr describe-repositories --repository-names microservices-app --query 'repositories[0].{repositoryName:repositoryName,repositoryUri:repositoryUri}'

echo "--- IAM Roles ---"
aws iam get-role --role-name microservices-cluster-alb-controller-role --query 'Role.{RoleName:RoleName,Arn:Arn}'
```

### Step 4: Configure kubectl Access

```bash
# Update kubeconfig
aws eks update-kubeconfig --region us-east-1 --name microservices-cluster

# Note: EKS cluster access ConfigMap is deployed via GitHub Actions workflow
# The ConfigMap grants access to 'aya' user in admin group and root user
# Before this ConfigMap deployment, you couldn't describe or access the cluster
# After workflow deployment, cluster access is configured automatically

# Verify cluster access (works after ConfigMap is deployed via workflow)
kubectl cluster-info
kubectl get nodes -o wide
kubectl get pods -n kube-system

# Check ALB controller installation (installed by Terraform)
kubectl get pods -n kube-system | grep aws-load-balancer-controller
kubectl get deployment aws-load-balancer-controller -n kube-system
```

## Application Deployment via GitHub Actions

### Application Deployment Process

**Note**: Application deployment is fully automated using the `deploy-to-eks.yml` GitHub Actions workflow. The workflow handles:

1. **Container Build and Push** - Builds Docker image and pushes to ECR
2. **Kubernetes Deployment** - Deploys all Kubernetes manifests
3. **Monitoring Stack** - Deploys Prometheus and Grafana

```bash
# Application deployment is triggered by GitHub Actions workflow
# See .github/workflows/deploy-to-eks.yml for complete automation

# To trigger application deployment:
git add .
git commit -m "Deploy application updates"
git push origin main

# Monitor workflow execution:
# Go to GitHub repository → Actions tab → View "Deploy to EKS" workflow
```

### Verification Commands (After Workflow Completion)

```bash
cd /home/aya/Documents/project_demo

echo "=== Verify Application Deployment ==="

# Check namespaces
kubectl get namespaces | grep -E "microservices|monitoring"

# Verify application deployment
kubectl get all -n microservices

# Check ECR repository
aws ecr list-images --repository-name microservices-app
```

### Step 3: Verify Application Deployment

```bash
echo "=== Application Deployment Verification ==="

# Check pod status
echo "--- Pod Status ---"
kubectl get pods -n microservices -o wide
kubectl describe deployment microservices-app -n microservices

# Check service and endpoints
echo "--- Service Status ---"
kubectl get svc -n microservices
kubectl get endpoints -n microservices
kubectl describe svc microservices-service -n microservices

# Check HPA status
echo "--- HPA Status ---"
kubectl get hpa -n microservices
kubectl describe hpa microservices-hpa -n microservices

# Check ingress status
echo "--- Ingress Status ---"
kubectl get ingress -n microservices
kubectl describe ingress microservices-ingress -n microservices

# Wait for ALB ADDRESS to be populated
echo "--- Waiting for ALB ADDRESS ---"
kubectl wait --for=jsonpath='{.status.loadBalancer.ingress[0].hostname}' ingress/microservices-ingress -n microservices --timeout=300s
kubectl get ingress microservices-ingress -n microservices
```

## Load Balancer Configuration

### Verify ALB Controller and Permissions

```bash
echo "=== ALB Controller Verification ==="

# Check ALB controller pods
echo "--- ALB Controller Pods ---"
kubectl get pods -n kube-system | grep aws-load-balancer-controller
kubectl describe deployment aws-load-balancer-controller -n kube-system

```

### Verify Target Groups and Health

```bash
echo "=== Target Group Verification ==="

# Check microservices target groups
echo "--- Microservices Target Groups ---"
aws elbv2 describe-target-groups --query 'TargetGroups[?contains(TargetGroupName, `microser`)].{Name:TargetGroupName,Port:Port,Protocol:Protocol,HealthCheckPath:HealthCheckPath}' --output table

# Check target health
echo "--- Target Health Status ---"
TARGET_GROUP_ARN=$(aws elbv2 describe-target-groups --query 'TargetGroups[?contains(TargetGroupName, `microser`)].TargetGroupArn' --output text)
if [ -n "$TARGET_GROUP_ARN" ]; then
  aws elbv2 describe-target-health --target-group-arn $TARGET_GROUP_ARN
else
  echo "Microservices target group not found"
fi

# Check ALB configuration
echo "--- ALB Status ---"
aws elbv2 describe-load-balancers --names microservices-alb --query 'LoadBalancers[0].{State:State.Code,DNSName:DNSName}' --output table

echo "--- ALB Listeners ---"
aws elbv2 describe-listeners --load-balancer-arn $(aws elbv2 describe-load-balancers --names microservices-alb --query 'LoadBalancers[0].LoadBalancerArn' --output text) --query 'Listeners[*].{Port:Port,Protocol:Protocol}' --output table
```

## Monitoring Setup

### Deploy Monitoring Stack

**Note**: Monitoring stack deployment is automated via GitHub Actions workflow (`deploy-to-eks.yml`). The workflow handles deployment of Prometheus, Grafana, and monitoring ingress.

```bash
# Monitoring deployment is triggered by workflow, not manual commands
# To deploy monitoring stack:
git add .
git commit -m "Deploy monitoring stack updates"
git push origin main

# Verify monitoring deployment after workflow completion
echo "=== Verify Monitoring Stack Deployment ==="

# Check monitoring pods status
kubectl get pods -n monitoring

# Check monitoring services
kubectl get services -n monitoring

# Check monitoring ingress
kubectl get ingress -n monitoring
```

### Verify Monitoring Deployment

```bash
echo "=== Monitoring Stack Verification ==="

# Check monitoring pods
echo "--- Monitoring Pods ---"
kubectl get pods -n monitoring -o wide
kubectl describe deployment prometheus -n monitoring
kubectl describe deployment grafana -n monitoring

# Check monitoring services
echo "--- Monitoring Services ---"
kubectl get svc -n monitoring
kubectl get endpoints -n monitoring

# Check monitoring ingress
echo "--- Monitoring Ingress ---"
kubectl get ingress -n monitoring
kubectl describe ingress monitoring-ingress -n monitoring

# Wait for monitoring ALB
echo "--- Waiting for Monitoring ALB ---"
kubectl wait --for=jsonpath='{.status.loadBalancer.ingress[0].hostname}' ingress/monitoring-ingress -n monitoring --timeout=300s
kubectl get ingress monitoring-ingress -n monitoring

# Check Prometheus configuration
echo "--- Prometheus Configuration ---"
kubectl get configmap prometheus-config -n monitoring -o yaml | grep -A 10 "scrape_configs"

# Check Grafana environment variables
echo "--- Grafana Configuration ---"
kubectl describe deployment grafana -n monitoring | grep -A 10 "Environment"
```

**Note:** The application includes `PrometheusMetrics(app)` in `app/__init__.py:11` to enable metrics collection. Without this line, Prometheus would not be able to scrape application metrics from the `/metrics` endpoint, resulting in missing application-level monitoring data in Grafana dashboards.

### Verify Monitoring ALB

```bash
echo "=== Monitoring ALB Verification ==="

# Check monitoring ALB in AWS
aws elbv2 describe-load-balancers --names monitoring-alb --query 'LoadBalancers[0].{State:State.Code,DNSName:DNSName,Scheme:Scheme}'

# List all monitoring target groups
echo "--- Monitoring Target Groups ---"
aws elbv2 describe-target-groups --query 'TargetGroups[?contains(TargetGroupName, `k8s-monitori`)].{Name:TargetGroupName,Port:Port,Protocol:Protocol}' --output table

# Check target health for monitoring services
echo "--- Grafana Target Health ---"
GRAFANA_TG_ARN=$(aws elbv2 describe-target-groups --query 'TargetGroups[?contains(TargetGroupName, `grafanas`)].TargetGroupArn' --output text)
if [ -n "$GRAFANA_TG_ARN" ] && [ "$GRAFANA_TG_ARN" != "None" ]; then
  aws elbv2 describe-target-health --target-group-arn $GRAFANA_TG_ARN
else
  echo "Grafana target group not found"
fi

echo "--- Prometheus Target Health ---"
PROMETHEUS_TG_ARN=$(aws elbv2 describe-target-groups --query 'TargetGroups[?contains(TargetGroupName, `promethe`)].TargetGroupArn' --output text)
if [ -n "$PROMETHEUS_TG_ARN" ] && [ "$PROMETHEUS_TG_ARN" != "None" ]; then
  aws elbv2 describe-target-health --target-group-arn $PROMETHEUS_TG_ARN
else
  echo "Prometheus target group not found"
fi
```

## GitHub Actions Workflows

### Workflow Configuration

The GitHub Actions workflow `.github/workflows/deploy-to-eks.yml` automates:

1. **Build and Push**: Docker image to ECR
2. **Deploy**: Kubernetes manifests to EKS
3. **Verify**: Deployment health and status

### Monitoring Workflows

**Note**: The `deploy-to-eks.yml` workflow runs automatically when code is pushed to GitHub (triggered by push events).

```bash
# Trigger workflow by pushing code changes
git add .
git commit -m "Update application or infrastructure"
git push origin main

# Monitor workflow execution using GitHub CLI
gh run list --workflow=deploy-to-eks.yml

# View latest workflow run logs
gh run view --log

### Verify Workflow Deployment

```bash
echo "=== Workflow Deployment Verification ==="

# Check if new image was deployed
echo "--- Current Image in Deployment ---"
kubectl get deployment microservices-app -n microservices -o jsonpath='{.spec.template.spec.containers[0].image}'

# Check rollout history
echo "--- Deployment History ---"
kubectl rollout history deployment/microservices-app -n microservices

# Check latest image in ECR
echo "--- Latest Images in ECR ---"
aws ecr describe-images --repository-name microservices-app --query 'imageDetails[*].{imageTags:imageTags,imagePushedAt:imagePushedAt}' --output table
```

## Verification Commands

### Complete System Health Check

```bash
#!/bin/bash
echo "=========================================="
echo "       COMPLETE SYSTEM HEALTH CHECK      "
echo "=========================================="
### Individual Verification Commands

```bash
# Quick cluster status
kubectl get nodes,pods,svc,ingress -A

# Check all deployments
kubectl get deployments -A

# Check all services and their endpoints
kubectl get svc -A -o wide
kubectl get endpoints -A

# Check ingress status
kubectl get ingress -A -o wide

# Check HPA status
kubectl get hpa -A

# Check resource usage
kubectl top nodes
kubectl top pods -A --sort-by=memory

# Check events for issues
kubectl get events --sort-by='.lastTimestamp' -A | tail -20

# Check logs for specific pods
kubectl logs -f deployment/microservices-app -n microservices
kubectl logs -f deployment/grafana -n monitoring
kubectl logs -f deployment/prometheus -n monitoring


## Access URLs and Testing

(use script test_api.sh to test the full app access)
### Monitoring Verification

(use script verfiy_mointoring to test the mointoring)


## Troubleshooting Guide

### Issues Encountered and Solutions

This section documents the real issues encountered during the deployment and how they were resolved.

#### Issue 1: ALB Controller Authentication Failure

**Symptoms:**
```bash
kubectl logs -l app.kubernetes.io/name=aws-load-balancer-controller -n kube-system
# Error: "Not authorized to perform sts:AssumeRoleWithWebIdentity"
```

**Root Cause:**
The IAM trust policy for the ALB controller was using `sts:AssumeRole` instead of `sts:AssumeRoleWithWebIdentity` required for IRSA (IAM Roles for Service Accounts).

**Commands:**
```bash
# Check ALB controller logs
kubectl logs -l app.kubernetes.io/name=aws-load-balancer-controller -n kube-system --tail=50

# Check service account annotation
kubectl get serviceaccount aws-load-balancer-controller -n kube-system -o yaml

# Check IAM role trust policy
aws iam get-role --role-name microservices-cluster-alb-controller-role --query 'Role.AssumeRolePolicyDocument'
```

**Solution:**
**Terraform Code Fix in `iam.tf`:**
```diff
# In aws_iam_role.aws_load_balancer_controller assume_role_policy:
- Action = "sts:AssumeRole"
+ Action = "sts:AssumeRoleWithWebIdentity"
```

**Apply the change:**
```bash
#push code in github workflow will update it automatically 
kubectl rollout restart deployment/aws-load-balancer-controller -n kube-system
```

#### Issue 2: Missing ALB Controller IAM Permissions

**Symptoms:**
```bash
# ALB controller can create resources but fails when adding tags
kubectl logs -l app.kubernetes.io/name=aws-load-balancer-controller -n kube-system
# Error: User is not authorized to perform elasticloadbalancing:AddTags
```

**Root Cause:**
The IAM policy was missing specific permissions for adding tags to listener and rule resources.

**Commands:**
```bash
# Check IAM policy permissions
aws iam list-attached-role-policies --role-name microservices-cluster-alb-controller-role
aws iam get-policy-version --policy-arn POLICY_ARN --version-id v1
```

**Solution:**
**Terraform Code Fix in `iam.tf`:**
```diff
# In aws_iam_policy.aws_load_balancer_controller AddTags statement Resource list:
+ "arn:aws:elasticloadbalancing:*:*:listener/app/*/*/*"
+ "arn:aws:elasticloadbalancing:*:*:listener-rule/app/*/*/*"
+ "arn:aws:elasticloadbalancing:*:*:listener/net/*/*/*"
+ "arn:aws:elasticloadbalancing:*:*:listener-rule/net/*/*/*"
```

#### Issue 3: Missing ec2:GetSecurityGroupsForVpc Permission

**Symptoms:**
```bash
# ALB creation fails during security group configuration
kubectl describe ingress microservices-ingress -n microservices
# Error related to security group operations
```

**Root Cause:**
The ALB controller IAM policy was missing the `ec2:GetSecurityGroupsForVpc` permission.

**Solution:**
**Terraform Code Fix in `iam.tf`:**
```diff
# In aws_iam_policy.aws_load_balancer_controller EC2 permissions Action list:
+ "ec2:GetSecurityGroupsForVpc"
```

#### Issue 4: Cluster Autoscaler CrashLoopBackOff

**Symptoms:**
```bash
kubectl get pods -n kube-system | grep cluster-autoscaler
# cluster-autoscaler-aws-cluster-autoscaler-758c6dd85c-jdwmr   0/1     CrashLoopBackOff
```

**Root Cause:**
Same IRSA issue as ALB controller - the Cluster Autoscaler IAM role was using `sts:AssumeRole` instead of `sts:AssumeRoleWithWebIdentity`, and incorrect service account name in trust policy condition.

**Commands:**
```bash
# Check cluster autoscaler logs
kubectl logs -n kube-system deployment/cluster-autoscaler-aws-cluster-autoscaler --tail=50

# Check service account annotation
kubectl get serviceaccount cluster-autoscaler-aws-cluster-autoscaler -n kube-system -o yaml

# Check IAM role trust policy
aws iam get-role --role-name microservices-cluster-cluster-autoscaler-role --query 'Role.AssumeRolePolicyDocument'
```

**Solution:**
**Terraform Code Fix in `cluster-autoscaler-iam.tf`:**
```diff
# In cluster autoscaler IAM role assume_role_policy:
- Action = "sts:AssumeRole"
+ Action = "sts:AssumeRoleWithWebIdentity"

# And in Condition StringEquals:
- "system:serviceaccount:kube-system:cluster-autoscaler"
+ "system:serviceaccount:kube-system:cluster-autoscaler-aws-cluster-autoscaler"
```
**Apply the change:**
```bash
#push code in github workflow will update it automatically 
kubectl rollout restart deployment cluster-autoscaler-aws-cluster-autoscaler -n kube-system
```

#### Issue 5: Prometheus Target Health Checks Failing

**Symptoms:**
```bash
# Prometheus target group showing unhealthy
aws elbv2 describe-target-health --target-group-arn TARGET_GROUP_ARN
# Shows: "State": "unhealthy", "Reason": "Target.ResponseCodeMismatch", "Description": "Health checks failed with these codes: [404]"
```

**Root Cause:**
ALB health check was configured for `/api/health` but Prometheus uses `/-/ready` endpoint, and due to subpath configuration, the correct path should be `/prometheus/-/ready`.

**Diagnosis Commands:**
```bash
# Check target group health check configuration
aws elbv2 describe-target-groups --query 'TargetGroups[?contains(TargetGroupName, `promethe`)].{Name:TargetGroupName,HealthCheckPath:HealthCheckPath}'
```

**Solution:**
**Service File Fixes:**

**`k8s/prometheus-service.yaml`:**
```diff
# Added annotation for correct health check path:
+ annotations:
+   alb.ingress.kubernetes.io/healthcheck-path: /prometheus/-/ready
```

**`k8s/grafana-service.yaml`:**
```diff
# Added annotation for correct health check path:
+ annotations:
+   alb.ingress.kubernetes.io/healthcheck-path: /grafana/api/health
```

**Deploy the fixes:**
```bash
# Push code changes to GitHub - workflow will deploy automatically
git add k8s/prometheus-service.yaml k8s/grafana-service.yaml
git commit -m "Fix monitoring health check paths"
git push origin main
```

#### Issue 6: EKS Cluster Access Configuration

**Symptoms:**
```bash
kubectl get nodes
# Error: You must be logged in to the server (Unauthorized)
```

**Root Cause:**
EKS cluster access required ConfigMap configuration to grant access to `aya` user and root user.

**Solution:**
```bash
# ConfigMap was created and deployed via GitHub Actions workflow
# The ConfigMap grants access to:
# - aya user in admin group (system:masters)
# - root user in admin group (system:masters)
# After ConfigMap deployment via workflow, cluster access works correctly
```

#### Issue 7: EKS Add-ons Installation Failure Due to Node Instance Type

**Symptoms:**
```bash
# During infrastructure deployment
terraform apply
# Add-ons fail to install with version compatibility errors
# EKS add-ons show failed status in AWS console
```

**Root Cause:**
Initial infrastructure was configured with `t2.micro` instance types for worker nodes, but EKS add-ons (CoreDNS, VPC CNI, kube-proxy, EBS CSI) require more resources than t2.micro provides. The instance type was insufficient for add-on requirements.

**Diagnosis Commands:**
```bash
# Check node instance types
kubectl get nodes -o wide

# Check add-on status in AWS
aws eks describe-addon --cluster-name microservices-cluster --addon-name vpc-cni
aws eks describe-addon --cluster-name microservices-cluster --addon-name coredns
aws eks describe-addon --cluster-name microservices-cluster --addon-name kube-proxy
aws eks describe-addon --cluster-name microservices-cluster --addon-name aws-ebs-csi-driver

# Check node resources
kubectl describe nodes
kubectl top nodes  # Requires metrics server
```

**Root Cause Investigation:**
During investigation, discovered that:
- t2.micro instances have limited CPU/memory (1 vCPU, 1GB RAM)
- EKS add-ons require more resources for proper operation
- Version compatibility issues were actually resource constraint issues

**Solution:**
```bash
# Update Terraform configuration to use larger instance type
# In terraform/eks.tf or terraform/variables.tf:
# Change instance_types from ["t2.micro"] to ["t2.small"] or higher

# Example fix in Terraform:
# node_group {
#   instance_types = ["t2.small"]  # Changed from t2.micro
#   scaling_config {
#     desired_size = 2
#     max_size     = 4
#     min_size     = 1
#   }
# }

# Apply the change
 
 #it will applied automatically after pushing the code to guthub using github actions

# Verify add-ons are now working
aws eks describe-addon --cluster-name microservices-cluster --addon-name vpc-cni
kubectl get pods -n kube-system  # Should show all add-on pods running
```

#### Issue 8: CoreDNS Failed to Create Due to ALB Controller Conflict

**Symptoms:**
```bash
# CoreDNS pods fail to start or remain in pending state
kubectl get pods -n kube-system | grep coredns
# coredns-xxxx   0/2     Pending   0   5m

# Check CoreDNS deployment status
kubectl describe deployment coredns -n kube-system
# Events show scheduling or resource conflicts
```

**Root Cause:**
CoreDNS addon installation was conflicting with ALB controller deployment. The ALB controller was consuming resources or creating conflicts that prevented CoreDNS from being properly scheduled and started.

**Diagnosis Commands:**
```bash
# Check CoreDNS status
kubectl get pods -n kube-system | grep coredns
kubectl describe pods -n kube-system -l k8s-app=kube-dns

# Check ALB controller status
kubectl get pods -n kube-system | grep aws-load-balancer-controller

# Check addon status
aws eks describe-addon --cluster-name microservices-cluster --addon-name coredns

# Check events for conflicts
kubectl get events -n kube-system --sort-by='.lastTimestamp' | grep -i coredns
```

**Root Cause Investigation:**
During investigation, discovered that:
- CoreDNS addon was trying to install while ALB controller was being deployed
- Resource conflicts or networking issues between the two components
- ALB controller needed to be deployed in specific sequence with CoreDNS

**Solution:**
**Terraform Code Fix in `helm.tf`:**
```diff
# Temporarily comment out ALB controller configuration to deploy CoreDNS first:
- resource "helm_release" "aws_load_balancer_controller" {
-   name       = "aws-load-balancer-controller"
-   repository = "https://aws.github.io/eks-charts"
-   chart      = "aws-load-balancer-controller"
-   namespace  = "kube-system"
-   # ... ALB controller configuration
- }

# Deploy CoreDNS first, then uncomment and deploy ALB controller
+ # resource "helm_release" "aws_load_balancer_controller" {
+ #   name       = "aws-load-balancer-controller"
+ #   repository = "https://aws.github.io/eks-charts"
+ #   chart      = "aws-load-balancer-controller"
+ #   namespace  = "kube-system"
+ #   # ... ALB controller configuration
+ # }
```

**Deployment Sequence:**
```bash
# Step 1: Deploy CoreDNS first (with ALB commented out)
git add terraform/helm.tf
git commit -m "Deploy CoreDNS first - ALB controller commented out"
git push origin main

# Wait for CoreDNS to be deployed and running
kubectl get pods -n kube-system | grep coredns

# Step 2: Uncomment ALB controller and deploy
# Uncomment the ALB controller configuration in helm.tf
git add terraform/helm.tf
git commit -m "Deploy ALB controller after CoreDNS is running"
git push origin main

# Verify both are running
kubectl get pods -n kube-system | grep -E "(coredns|aws-load-balancer-controller)"
```
### Application Clean Up

```bash
# Clean up applications only (keep infrastructure)
cleanup_applications() {
  echo "=== CLEANING UP APPLICATIONS ==="

  # Delete Kubernetes resources
  kubectl delete -f k8s/ 2>/dev/null || echo "Some resources already deleted"

  # Delete namespaces (this removes everything in them)
  kubectl delete namespace microservices monitoring 2>/dev/null || echo "Namespaces already deleted"

  # Verify cleanup
  kubectl get all -A | grep -E "(microservices|monitoring)"
}
```

### Infrastructure Clean Up

```bash
# Complete infrastructure cleanup
cleanup_infrastructure() {
  echo "=== CLEANING UP INFRASTRUCTURE ==="
  # Plan destroy
  terraform plan -destroy -var-file="terraform.tfvars"

  # Destroy infrastructure
  terraform destroy -var-file="terraform.tfvars" -auto-approve

  # Verify cleanup
  aws eks list-clusters --region us-east-1
  aws elbv2 describe-load-balancers | grep microservices || echo "No ALBs found"
}
```

---

This comprehensive README provides complete step-by-step instructions with verification commands for every stage of the deployment process. It includes detailed troubleshooting, testing procedures, and maintenance operations for a production-ready microservices platform on Amazon EKS.