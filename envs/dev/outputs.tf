output "alb_dns_name" {
  description = "URL de l'application : http://<alb_dns_name>/"
  value       = module.web.alb_dns_name
}

output "vpc_id" {
  description = "ID du VPC de l'environnement."
  value       = module.vpc.vpc_id
}

output "asg_name" {
  description = "Nom de l'ASG (utile pour Session Manager)."
  value       = module.web.asg_name
}
