# ---- backend SG (rds, memcached, mq) - only the app SG can reach it ----

resource "aws_security_group" "backend_sg" {
  name        = "${var.project_name}-backend-sg"
  description = "Security Group for Backend Services (RDS, ElastiCache, Amazon MQ)"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description     = "MySQL from App Server"
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.web_sg.id]
  }

  ingress {
    description     = "Memcached from App Server"
    from_port       = 11211
    to_port         = 11211
    protocol        = "tcp"
    security_groups = [aws_security_group.web_sg.id]
  }

  # amazon mq rabbitmq uses amqps on 5671
  ingress {
    description     = "RabbitMQ (AMQPS) from App Server"
    from_port       = 5671
    to_port         = 5671
    protocol        = "tcp"
    security_groups = [aws_security_group.web_sg.id]
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-backend-sg"
  }
}

# ---- rds mysql ----

resource "aws_db_subnet_group" "vprofile_rds_subnet_group" {
  name       = "${var.project_name}-rds-subnet-group"
  subnet_ids = data.aws_subnets.default.ids

  tags = {
    Name = "${var.project_name}-rds-subnet-group"
  }
}

resource "aws_db_instance" "vprofile_rds" {
  allocated_storage      = 20
  max_allocated_storage  = 100
  storage_type           = "gp2"
  engine                 = "mysql"
  engine_version         = "8.0"
  instance_class         = "db.t3.micro"
  db_name                = "accounts"
  username               = "admin"
  password               = var.db_password
  parameter_group_name   = "default.mysql8.0"
  publicly_accessible    = false
  skip_final_snapshot    = true
  vpc_security_group_ids = [aws_security_group.backend_sg.id]
  db_subnet_group_name   = aws_db_subnet_group.vprofile_rds_subnet_group.name

  tags = {
    Name = "${var.project_name}-rds"
  }
}

# ---- elasticache memcached ----

resource "aws_elasticache_subnet_group" "vprofile_ec_subnet_group" {
  name       = "${var.project_name}-ec-subnet-group"
  subnet_ids = data.aws_subnets.default.ids

  tags = {
    Name = "${var.project_name}-ec-subnet-group"
  }
}

resource "aws_elasticache_cluster" "vprofile_memcached" {
  cluster_id           = "${var.project_name}-memcached"
  engine               = "memcached"
  node_type            = "cache.t3.micro"
  num_cache_nodes      = 1
  port                 = 11211
  security_group_ids   = [aws_security_group.backend_sg.id]
  subnet_group_name    = aws_elasticache_subnet_group.vprofile_ec_subnet_group.name

  tags = {
    Name = "${var.project_name}-memcached"
  }
}

# ---- amazon mq (rabbitmq) ----

resource "aws_mq_broker" "vprofile_mq" {
  broker_name                = "${var.project_name}-mq"
  engine_type                = "RabbitMQ"
  engine_version             = "3.13"
  host_instance_type         = "mq.m7g.medium"
  auto_minor_version_upgrade = true
  security_groups            = [aws_security_group.backend_sg.id]
  subnet_ids                 = [data.aws_subnets.default.ids[0]]
  publicly_accessible        = false

  user {
    username = "admin"
    password = var.mq_password
  }

  tags = {
    Name = "${var.project_name}-mq"
  }
}