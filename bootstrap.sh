#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# bootstrap.sh — Run ONCE before first `terraform init`
# Creates S3 state bucket + DynamoDB lock table
# Usage:  chmod +x bootstrap.sh && ./bootstrap.sh ap-south-1 cloudai-fullstack
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

REGION=${1:-"ap-south-1"}
PROJECT=${2:-"cloudai-fullstack"}
BUCKET="${PROJECT}-terraform-state-$(aws sts get-caller-identity --query Account --output text)"
LOCK_TABLE="${PROJECT}-terraform-lock"

echo "▶ Region:      ${REGION}"
echo "▶ Bucket:      ${BUCKET}"
echo "▶ Lock table:  ${LOCK_TABLE}"

# ─── S3 State Bucket ──────────────────────────────────────────────────────────
if aws s3api head-bucket --bucket "${BUCKET}" 2>/dev/null; then
  echo "✅ Bucket already exists: ${BUCKET}"
else
  echo "Creating S3 bucket..."
  if [ "${REGION}" = "us-east-1" ]; then
    aws s3api create-bucket \
      --bucket "${BUCKET}" \
      --region "${REGION}"
  else
    aws s3api create-bucket \
      --bucket "${BUCKET}" \
      --region "${REGION}" \
      --create-bucket-configuration LocationConstraint="${REGION}"
  fi

  # Enable versioning
  aws s3api put-bucket-versioning \
    --bucket "${BUCKET}" \
    --versioning-configuration Status=Enabled

  # Enable encryption
  aws s3api put-bucket-encryption \
    --bucket "${BUCKET}" \
    --server-side-encryption-configuration '{
      "Rules": [{
        "ApplyServerSideEncryptionByDefault": {
          "SSEAlgorithm": "AES256"
        }
      }]
    }'

  # Block public access
  aws s3api put-public-access-block \
    --bucket "${BUCKET}" \
    --public-access-block-configuration \
      "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"

  echo "✅ Bucket created: ${BUCKET}"
fi

# ─── DynamoDB Lock Table ──────────────────────────────────────────────────────
if aws dynamodb describe-table --table-name "${LOCK_TABLE}" --region "${REGION}" 2>/dev/null; then
  echo "✅ DynamoDB table already exists: ${LOCK_TABLE}"
else
  echo "Creating DynamoDB table..."
  aws dynamodb create-table \
    --table-name "${LOCK_TABLE}" \
    --attribute-definitions AttributeName=LockID,AttributeType=S \
    --key-schema AttributeName=LockID,KeyType=HASH \
    --billing-mode PAY_PER_REQUEST \
    --region "${REGION}"

  aws dynamodb wait table-exists \
    --table-name "${LOCK_TABLE}" \
    --region "${REGION}"

  echo "✅ DynamoDB table created: ${LOCK_TABLE}"
fi

echo ""
echo "════════════════════════════════════════════════════════"
echo "  Bootstrap complete. Update terraform/versions.tf:"
echo "  bucket         = \"${BUCKET}\""
echo "  dynamodb_table = \"${LOCK_TABLE}\""
echo "════════════════════════════════════════════════════════"
