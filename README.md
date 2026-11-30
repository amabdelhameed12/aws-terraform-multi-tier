# Multi-Tier Java App on AWS - Terraform

Terraform code that builds the AWS infrastructure for a multi-tier Java web app: an Application Load Balancer in front of a Tomcat server on EC2, with managed backend services (RDS MySQL, ElastiCache Memcached, Amazon MQ RabbitMQ).

Before this I did the same setup manually from the AWS console (lift & shift, then moving the backend to managed services). This project does it all as code with `terraform apply`.

Part of the Senior Academy DevOps workshop (2026). The app is the open source [vprofile project](https://github.com/hkhcoder/vprofile-project).

## Architecture

```mermaid
flowchart LR
    U[Users] -->|80| ALB[Application Load Balancer]
    ALB -->|8080| EC2[EC2 - Tomcat<br/>Amazon Linux 2023]
    EC2 -->|3306| RDS[(RDS MySQL)]
    EC2 -->|11211| EC[ElastiCache Memcached]
    EC2 -->|5671| MQ[Amazon MQ RabbitMQ]
```

Security groups are chained: the ALB is open on 80, the app server only accepts 8080 from the ALB SG, and the backend services only accept traffic from the app SG.

## Files

| File | What's in it |
|------|--------------|
| `providers.tf` | AWS provider (region from variables) |
| `variables.tf` | region, project name, passwords, ssh cidr |
| `main.tf` | default VPC/subnets lookup, ALB + app security groups, ALB, target group (health check on `/login`), listener |
| `backend.tf` | backend SG, RDS MySQL, ElastiCache Memcached, Amazon MQ |
| `ec2.tf` | Amazon Linux 2023 AMI lookup, EC2 app server, target group attachment |
| `user_data.sh` | first-boot script: Java 11, Tomcat 9, builds the WAR, loads the schema into RDS |
| `outputs.tf` | ALB DNS name |

The EC2 gets the RDS, ElastiCache and MQ endpoints through `templatefile()`, so nothing is hard-coded in the script.

## How to run

```bash
cp terraform.tfvars.example terraform.tfvars   # put your passwords and IP
terraform init
terraform plan
terraform apply
```

Wait a few minutes for user_data to finish (maven build), then open the `alb_dns_name` output in the browser.

**Don't forget:** `terraform destroy` when you finish, Amazon MQ and RDS are not free.

## Result

App running behind the ALB created by Terraform:

![app on aws](screenshots/app-running-behind-alb.jpg)

## Notes

- Passwords are variables marked `sensitive`, `terraform.tfvars` and state files are in `.gitignore`.
- Using the default VPC to keep the lab simple. For production I'd create a custom VPC with private subnets for the backend and a NAT gateway.
- State is local here. For a team it should go to an S3 backend with DynamoDB locking.
