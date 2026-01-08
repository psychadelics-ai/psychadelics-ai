# ========================================
# AWS Secrets Manager for Application Secrets
# ========================================
# This data source references a manually created secret in AWS Secrets Manager
# You need to create this secret manually with the following structure:
#
# aws secretsmanager create-secret \
#   --name production/app \
#   --secret-string '{
#     "NEXT_PUBLIC_SUPABASE_URL": "https://your-project.supabase.co",
#     "NEXT_PUBLIC_SUPABASE_ANON_KEY": "your-anon-key",
#     "SUPABASE_SERVICE_ROLE_KEY": "your-service-role-key",
#     "DATABASE_URL": "postgresql://postgres.[PROJECT-REF]:[PASSWORD]@aws-0-[REGION].pooler.supabase.com:6543/postgres"
#   }'
#
# Or create it via AWS Console:
# 1. Go to AWS Secrets Manager
# 2. Click "Store a new secret"
# 3. Select "Other type of secret"
# 4. Select "Plaintext" and paste the JSON above
# 5. Name it: production/app
# ========================================

# Data source for application secrets from Secrets Manager
# Matches SignalDashboard pattern: prod/app or staging/app
data "aws_secretsmanager_secret" "app_secrets" {
  name = "production/app"
}

data "aws_secretsmanager_secret_version" "app_secrets" {
  secret_id = data.aws_secretsmanager_secret.app_secrets.id
}

