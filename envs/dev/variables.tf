variable "project" {
  description = "Nom court du projet."
  type        = string
  default     = "novasphere"
}

variable "environment" {
  description = "Nom de l'environnement (dev ou prod)."
  type        = string

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment doit valoir dev ou prod."
  }
}

variable "owner" {
  description = "Équipe propriétaire, reportée dans les tags."
  type        = string
}

variable "aws_region" {
  description = "Région AWS (seule région autorisée sur le compte : eu-north-1)."
  type        = string
  default     = "eu-north-1"
}

variable "vpc_cidr" {
  description = "Plage d'adresses du VPC de l'environnement."
  type        = string

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr doit être un CIDR valide, par exemple 10.0.0.0/16."
  }
}

variable "instance_type" {
  description = "Type d'instance EC2."
  type        = string
  default     = "t3.micro"
}

variable "app_message" {
  description = "Message affiché sur la page d'accueil."
  type        = string
  default     = "Bienvenue sur NovaSphere"
}

# Secret applicatif : éphémère (jamais écrit dans le plan ni dans le state),
# sans valeur par défaut, fourni par TF_VAR_app_secret depuis les secrets du dépôt.
variable "app_secret" {
  description = "Valeur du secret applicatif, écrite en écriture seule dans Parameter Store."
  type        = string
  sensitive   = true
  ephemeral   = true
}

variable "app_secret_version" {
  description = "À incrémenter pour réécrire le secret (value_wo ne laisse aucune trace dans le state)."
  type        = number
  default     = 1
}
