# value_wo : écriture seule. La valeur n'est stockée ni dans le plan ni dans le state.
# Pour changer le secret : nouvelle valeur dans les secrets du dépôt + incrémenter app_secret_version.
resource "aws_ssm_parameter" "app_secret" {
  name             = local.secret_parameter_name
  description      = "Secret applicatif ${var.project} (${var.environment})"
  type             = "SecureString"
  value_wo         = var.app_secret
  value_wo_version = var.app_secret_version
}
