output "alb_dns_name" {
  description = "Application Load Balancer DNS URL"
  value       = aws_lb.vprofile_alb.dns_name
}