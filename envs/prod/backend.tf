# Le bucket est créé à la CLI par scripts/bootstrap-backend.sh (pas de ressource aws_s3_bucket dans le lab).
# Seule la clé diffère entre dev et prod.
terraform {
  backend "s3" {
    bucket       = "novasphere-tfstate-453899703215"
    key          = "novasphere/prod/terraform.tfstate"
    region       = "eu-north-1"
    encrypt      = true
    use_lockfile = true
  }
}
