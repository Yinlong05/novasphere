#!/usr/bin/env bash
# À lancer UNE fois par le référent AWS, connecté au compte par « aws login ».
# Crée le bucket de state (versionné, chiffré, privé) à la CLI
# (le bucket qui porte le state ne peut pas être géré par ce même state)
# et inscrit son nom dans les backends.
set -euo pipefail

REGION="${AWS_REGION:-eu-north-1}"
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
BUCKET="${1:-novasphere-tfstate-${ACCOUNT_ID}}"

cd "$(dirname "$0")/.."

if aws s3api head-bucket --bucket "$BUCKET" 2>/dev/null; then
  echo "Bucket $BUCKET déjà présent."
else
  if [ "$REGION" = "us-east-1" ]; then
    aws s3api create-bucket --bucket "$BUCKET" --region "$REGION"
  else
    aws s3api create-bucket --bucket "$BUCKET" --region "$REGION" \
      --create-bucket-configuration LocationConstraint="$REGION"
  fi
  echo "Bucket $BUCKET créé."
fi

aws s3api put-bucket-versioning --bucket "$BUCKET" \
  --versioning-configuration Status=Enabled

aws s3api put-bucket-encryption --bucket "$BUCKET" \
  --server-side-encryption-configuration \
  '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"},"BucketKeyEnabled":true}]}'

aws s3api put-public-access-block --bucket "$BUCKET" \
  --public-access-block-configuration \
  BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true

# Inscrit le nom du bucket dans les deux backends (le nom d'un bucket n'est pas un secret).
sed -i.bak -E "s#bucket( +)= \".*\"#bucket\1= \"${BUCKET}\"#" envs/dev/backend.tf envs/prod/backend.tf bootstrap/main.tf
rm -f envs/dev/backend.tf.bak envs/prod/backend.tf.bak bootstrap/main.tf.bak

echo "Backend prêt : s3://${BUCKET} (versionné, chiffré, accès public bloqué)."
echo "Pensez à commiter envs/*/backend.tf et bootstrap/main.tf."
