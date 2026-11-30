# Amorçage de la CI : fédération OIDC GitHub -> AWS (aucune clé stockée dans GitHub).
# Appliqué UNE fois, à la main, depuis le poste du référent (la CI ne peut pas créer
# l'identité qui lui permet de se connecter). Son state est dans le même bucket partagé.

terraform {
  required_version = ">= 1.14.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  backend "s3" {
    bucket       = "novasphere-tfstate-453899703215"
    key          = "novasphere/bootstrap/terraform.tfstate"
    region       = "eu-north-1"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region = "eu-north-1"

  default_tags {
    tags = {
      Project   = "novasphere"
      ManagedBy = "terraform"
      Component = "ci-bootstrap"
    }
  }
}

variable "github_repo" {
  description = "Dépôt autorisé à endosser le rôle de CI (propriétaire/nom)."
  type        = string
  default     = "Yinlong05@139439343/novasphere@1477882401"

  validation {
    condition     = can(regex("^[A-Za-z0-9-]+(@[0-9]+)?/[A-Za-z0-9._-]+(@[0-9]+)?$", var.github_repo))
    error_message = "github_repo doit être de la forme proprietaire/depot."
  }
}

data "aws_caller_identity" "current" {}

resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

# Qui peut endosser le rôle : uniquement ce dépôt, et seulement depuis
# une pull request, la branche main, ou les environnements GitHub dev et prod.
data "aws_iam_policy_document" "ci_trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values = [
        "repo:${var.github_repo}:pull_request",
        "repo:${var.github_repo}:ref:refs/heads/main",
        "repo:${var.github_repo}:environment:dev",
        "repo:${var.github_repo}:environment:prod",
      ]
    }
  }
}

resource "aws_iam_role" "ci" {
  name                 = "novasphere-ci"
  assume_role_policy   = data.aws_iam_policy_document.ci_trust.json
  max_session_duration = 3600
}

# Services de l'infrastructure (EC2, ELB, Auto Scaling, SSM...), sans IAM.
resource "aws_iam_role_policy_attachment" "ci_power_user" {
  role       = aws_iam_role.ci.name
  policy_arn = "arn:aws:iam::aws:policy/PowerUserAccess"
}

# IAM limité aux rôles et profils d'instance du projet (novasphere-dev-web, novasphere-prod-web).
data "aws_iam_policy_document" "ci_iam" {
  statement {
    sid = "GererLesRolesDuProjet"
    actions = [
      "iam:CreateRole", "iam:DeleteRole", "iam:GetRole", "iam:TagRole", "iam:UntagRole",
      "iam:UpdateAssumeRolePolicy", "iam:ListRolePolicies", "iam:ListAttachedRolePolicies",
      "iam:PutRolePolicy", "iam:GetRolePolicy", "iam:DeleteRolePolicy",
      "iam:AttachRolePolicy", "iam:DetachRolePolicy", "iam:ListInstanceProfilesForRole",
      "iam:PassRole",
    ]
    resources = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:role/novasphere-*-web"]
  }

  statement {
    sid = "GererLesProfilsDuProjet"
    actions = [
      "iam:CreateInstanceProfile", "iam:DeleteInstanceProfile", "iam:GetInstanceProfile",
      "iam:AddRoleToInstanceProfile", "iam:RemoveRoleFromInstanceProfile",
      "iam:TagInstanceProfile", "iam:UntagInstanceProfile",
    ]
    resources = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:instance-profile/novasphere-*-web"]
  }

  statement {
    sid       = "RoleLieAuxServicesAutoScaling"
    actions   = ["iam:CreateServiceLinkedRole"]
    resources = ["*"]

    condition {
      test     = "StringLike"
      variable = "iam:AWSServiceName"
      values   = ["autoscaling.amazonaws.com", "elasticloadbalancing.amazonaws.com"]
    }
  }
}

resource "aws_iam_role_policy" "ci_iam" {
  name   = "iam-projet-uniquement"
  role   = aws_iam_role.ci.id
  policy = data.aws_iam_policy_document.ci_iam.json
}

output "ci_role_arn" {
  description = "À enregistrer dans la variable GitHub AWS_ROLE_ARN."
  value       = aws_iam_role.ci.arn
}
