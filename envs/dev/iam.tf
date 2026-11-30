# Rôle IAM des instances, au moindre privilège :
# - lire UNIQUEMENT le secret de son propre environnement (/<projet>/<env>/*) ;
# - être joignable par Session Manager (pas de SSH).

data "aws_caller_identity" "current" {}

data "aws_iam_policy_document" "ec2_trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "web" {
  name               = "${var.project}-${var.environment}-web"
  assume_role_policy = data.aws_iam_policy_document.ec2_trust.json
}

data "aws_iam_policy_document" "read_own_secret" {
  statement {
    sid       = "LireSonSecretUniquement"
    actions   = ["ssm:GetParameter"]
    resources = ["arn:aws:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter/${var.project}/${var.environment}/*"]
  }
}

resource "aws_iam_role_policy" "read_own_secret" {
  name   = "read-own-secret"
  role   = aws_iam_role.web.id
  policy = data.aws_iam_policy_document.read_own_secret.json
}

resource "aws_iam_role_policy_attachment" "ssm_core" {
  role       = aws_iam_role.web.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "web" {
  name = "${var.project}-${var.environment}-web"
  role = aws_iam_role.web.name
}
