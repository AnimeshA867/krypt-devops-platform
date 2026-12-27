#!/usr/bin/env bash

set -euo pipefail

ENDPOINT_URL=http://localhost:4566
BUCKET_NAME=krypt-tf-state
REGION=us-east-1

export AWS_ACCESS_KEY_ID=test
export AWS_SECRET_ACCESS_KEY=test
export AWS_DEFAULT_REGION="$REGION"

STATUS=$(curl -sL -o /dev/null -w "%{http_code}\n" "$ENDPOINT_URL"/_localstack/health)

if [ "$STATUS" -ne 200 ]; then
    echo "LocalStack is not running. Please start LocalStack before running this script."
    exit 1
fi

if aws --endpoint-url="$ENDPOINT_URL" s3api head-bucket --bucket "$BUCKET_NAME" --region "$REGION" 2>/dev/null; then
    echo "S3 bucket '"$BUCKET_NAME"' already exists."
else
    echo "Creating S3 bucket '"$BUCKET_NAME"'..."
    aws --endpoint-url="$ENDPOINT_URL" s3api create-bucket --bucket "$BUCKET_NAME" --region "$REGION"
fi


# Turn on Versioning for the bucket
aws --endpoint-url="$ENDPOINT_URL" s3api put-bucket-versioning --bucket "$BUCKET_NAME" --versioning-configuration Status=Enabled



