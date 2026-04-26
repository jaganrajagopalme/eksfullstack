# EKS Full-Stack: Terraform + GitHub Actions CI/CD

Production-ready AWS EKS cluster with a React frontend, Node.js backend,
RDS MySQL, and a complete GitHub Actions CI/CD pipeline — built for the
Indian DevOps learner community by **CloudAI Ventures**.

---

## 🏗️ Architecture Overview

```
Internet
    │
    ▼
[ALB Ingress]  ── HTTPS → /       → frontend pods (Nginx, port 80)
               ── HTTPS → /api/*  → backend pods  (Node.js, port 3000)
                                          │
                                          ▼
                                    [RDS MySQL 8.0]
                                   (private subnets)
```

### AWS Resources Created by Terraform

| Resource | Details |
|----------|---------|
| VPC | 10.0.0.0/16, 3 AZs |
| Subnets | 3 public, 3 private (EKS nodes), 3 database |
| NAT Gateways | 1 per AZ (HA) |
| EKS Cluster | v1.29, private + public endpoint |
| Node Group | t3.medium, min 2 / max 6 / desired 3 |
| EKS Add-ons | vpc-cni, coredns, kube-proxy, ebs-csi |
| ALB Controller | Helm chart v1.7.1 |
| ECR | frontend + backend repositories |
| RDS MySQL | 8.0.35, Multi-AZ in prod |
| IAM / OIDC | GitHub Actions keyless auth |
| SSM | DB credentials stored securely |

---

## 📁 Project Structure

```
eks-fullstack/
├── terraform/                  # Infrastructure as Code
│   ├── versions.tf             # Provider + backend config
│   ├── variables.tf            # All input variables
│   ├── main.tf                 # Locals + data sources
│   ├── vpc.tf                  # VPC, subnets, NAT, SGs
│   ├── eks.tf                  # EKS cluster, node groups, OIDC, ALB
│   ├── rds.tf                  # RDS MySQL + SSM params
│   ├── ecr.tf                  # ECR repositories
│   ├── iam.tf                  # GitHub Actions OIDC role
│   ├── outputs.tf              # Key outputs
│   └── terraform.tfvars.example
│
├── k8s/                        # Kubernetes manifests
│   ├── namespace.yaml
│   ├── frontend/
│   │   └── deployment.yaml     # Deployment + Service + HPA
│   ├── backend/
│   │   ├── configmap.yaml      # Config + Secret
│   │   └── deployment.yaml     # Deployment + SA + Service + HPA
│   └── ingress/
│       └── ingress.yaml        # ALB Ingress
│
├── apps/
│   ├── frontend/
│   │   ├── Dockerfile          # Multi-stage React → Nginx
│   │   └── nginx.conf
│   └── backend/
│       └── Dockerfile          # Multi-stage Node.js
│
├── .github/workflows/
│   ├── deploy-infra.yml        # Terraform plan / apply / destroy
│   ├── deploy-app.yml          # Build → Push ECR → Deploy EKS
│   └── pr-validation.yml       # Tests + lint on every PR
│
└── bootstrap.sh                # One-time S3 + DynamoDB state setup
```

---

## 🚀 Quick Start

### Prerequisites

- AWS CLI v2 configured
- Terraform >= 1.5.0
- kubectl
- Docker
- GitHub repository

### Step 1 — Bootstrap Remote State

```bash
chmod +x bootstrap.sh
./bootstrap.sh ap-south-1 cloudai-fullstack
```

Copy the printed bucket name and lock table into `terraform/versions.tf`.

### Step 2 — Configure Variables

```bash
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
# Edit terraform.tfvars — set your region, github_org, github_repo
```

### Step 3 — Deploy Infrastructure

```bash
cd terraform

# Set DB password as environment variable (never in tfvars!)
export TF_VAR_db_password="YourSecurePassword123!"

terraform init
terraform plan -var-file="terraform.tfvars"
terraform apply -var-file="terraform.tfvars"
```

### Step 4 — Configure kubectl

```bash
aws eks update-kubeconfig \
  --region ap-south-1 \
  --name cloudai-fullstack-eks
```

### Step 5 — Set GitHub Secrets

Go to **GitHub → Repository → Settings → Secrets and Variables → Actions**
and add the following secrets:

| Secret Name | Value |
|-------------|-------|
| `AWS_GITHUB_ACTIONS_ROLE_ARN` | From `terraform output github_actions_role_arn` |
| `TF_STATE_BUCKET` | Your S3 bucket name from Step 1 |
| `TF_STATE_LOCK_TABLE` | Your DynamoDB table name from Step 1 |
| `ECR_FRONTEND_REPO` | `cloudai-fullstack/frontend` |
| `ECR_BACKEND_REPO` | `cloudai-fullstack/backend` |
| `DB_PASSWORD` | Your MySQL password |
| `JWT_SECRET` | Random 64-char secret |
| `REACT_APP_API_URL` | Your domain API URL |

### Step 6 — Push to Trigger Pipeline

```bash
git add .
git commit -m "feat: initial deployment"
git push origin main       # triggers deploy-infra + deploy-app
```

---

## 🔄 CI/CD Pipeline Flow

```
PR opened
   │
   ├── pr-validation.yml
   │   ├── Frontend unit tests
   │   ├── Backend unit tests (with MySQL container)
   │   ├── Dockerfile lint (hadolint)
   │   └── K8s manifest validation (kubeconform)
   │
Push to develop
   │
   ├── deploy-app.yml
   │   ├── Trivy security scan (filesystem)
   │   ├── Docker build + push to ECR
   │   ├── Trivy image scan
   │   └── Deploy to Dev EKS
   │
Push to main
   │
   ├── deploy-infra.yml
   │   ├── tf fmt + validate + tfsec
   │   ├── terraform plan (with PR comment)
   │   └── terraform apply (on main push)
   │
   └── deploy-app.yml
       ├── Build + push frontend image
       ├── Build + push backend image
       ├── Requires GitHub Environment approval (production)
       ├── Deploy to EKS (kubectl set image)
       ├── Inject DB secrets from SSM
       ├── Smoke test (health endpoints)
       └── Auto-rollback on failure
```

---

## 🌍 Environments

| Branch | Environment | Approval Required |
|--------|-------------|-------------------|
| `develop` | dev | ❌ Automatic |
| `main` | production | ✅ GitHub Environment review |

Create GitHub environments at:
**Settings → Environments → New environment → production** → add required reviewers.

---

## 🔒 Security Highlights

- **OIDC keyless auth** — no AWS keys stored in GitHub
- **Private EKS nodes** — workers only in private subnets
- **RDS in DB subnets** — no public access, SG restricts to EKS nodes only
- **Trivy scanning** — both filesystem and built Docker images
- **tfsec** — Terraform static analysis
- **SSM Parameter Store** — secrets never in plain text
- **Multi-stage Dockerfiles** — minimal production images
- **Non-root containers** — hardened runtime

---

## 🔧 Useful Commands

```bash
# Check all pods
kubectl get pods -n app -o wide

# Stream backend logs
kubectl logs -f -l app=backend -n app

# Scale manually
kubectl scale deployment frontend --replicas=4 -n app

# Rollback manually
kubectl rollout undo deployment/backend -n app

# Check HPA
kubectl get hpa -n app

# Get ALB DNS
kubectl get ingress app-ingress -n app \
  -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'

# Port-forward backend locally
kubectl port-forward svc/backend-svc 3000:80 -n app
```

---

## 🧹 Cleanup

```bash
# Delete all K8s resources first (to release ALB)
kubectl delete -f k8s/ --recursive

# Destroy infrastructure
cd terraform
terraform destroy -var-file="terraform.tfvars"
```

---

*Built by CloudAI Ventures — learnswithai.com*
