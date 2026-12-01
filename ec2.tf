# latest amazon linux 2023
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# app server - endpoints are passed to user_data with templatefile
resource "aws_instance" "vprofile_web" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = "t3.micro"
  vpc_security_group_ids = [aws_security_group.web_sg.id]

  user_data = templatefile("user_data.sh", {
    db_endpoint  = aws_db_instance.vprofile_rds.address
    mc_endpoint  = aws_elasticache_cluster.vprofile_memcached.cluster_address
    # endpoint looks like amqps://b-xxxx.mq.region.amazonaws.com:5671, keep the host only
    rmq_endpoint = split(":", trimprefix(aws_mq_broker.vprofile_mq.instances[0].endpoints[0], "amqps://"))[0]
    db_password  = var.db_password
    mq_password  = var.mq_password
  })

  tags = {
    Name = "${var.project_name}-web-server"
  }
}

# register the instance in the alb target group
resource "aws_lb_target_group_attachment" "vprofile_tg_attach" {
  target_group_arn = aws_lb_target_group.vprofile_tg.arn
  target_id        = aws_instance.vprofile_web.id
  port             = 8080
}