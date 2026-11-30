data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

locals {
  secret_parameter_name = "/${var.project}/${var.environment}/app_secret"
}

module "web" {
  source = "git::https://github.com/Yinlong05/terraform-aws-web-stack.git?ref=v1.0.0"

  project               = var.project
  environment           = var.environment
  aws_region            = var.aws_region
  vpc_id                = module.vpc.vpc_id
  subnet_ids            = module.vpc.public_subnets
  ami_id                = data.aws_ami.al2023.id
  instance_type         = var.instance_type
  instance_profile_name = aws_iam_instance_profile.web.name
  secret_parameter_name = local.secret_parameter_name
  app_message           = var.app_message

  # Le secret et les droits de lecture doivent exister avant que les instances démarrent.
  depends_on = [
    aws_ssm_parameter.app_secret,
    aws_iam_role_policy.read_own_secret,
    aws_iam_role_policy_attachment.ssm_core,
  ]
}
