# ─── Copy to terraform.tfvars (never commit with real values) ─────────────────
aws_region   = "us-east-1"
project_name = "cloudai-fullstack"
environment  = "dev"

# VPC
vpc_cidr              = "10.0.0.0/16"
availability_zones    = ["ap-south-1a", "ap-south-1b", "ap-south-1c"]
public_subnet_cidrs   = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
private_subnet_cidrs  = ["10.0.10.0/24", "10.0.11.0/24", "10.0.12.0/24"]
database_subnet_cidrs = ["10.0.20.0/24", "10.0.21.0/24", "10.0.22.0/24"]

# EKS
cluster_version     = "1.29"
node_instance_types = ["t3.medium"]
node_min_size       = 2
node_max_size       = 6
node_desired_size   = 3

# RDS
db_instance_class    = "db.t3.micro"
db_name              = "appdb"
db_username          = "admin"
# db_password        = set via TF_VAR_db_password env variable — NEVER commit

# GitHub
github_org  = "learnswithai"
github_repo = "eksfullstack"
