# Le bucket est créé à la CLI par scripts/bootstrap-backend.sh (le bucket qui porte le state ne peut pas être géré par ce même state).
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
