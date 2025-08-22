terraform {
  required_version = ">= 1.3.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    github = {
      source  = "integrations/github"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "eu-west-2"
}

# --- Default VPC & default subnets ---
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
  filter {
    name   = "default-for-az"
    values = ["true"]
  }
}

locals {
  subnet_id = data.aws_subnets.default.ids[0]
}

# --- Security group: SSH only from your IP ---
resource "aws_security_group" "ssh_only" {
  name        = "ssh-only-sg"
  description = "Allow SSH only from my IP"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description = "SSH from my IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["88.97.167.102/32"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# --- Register your SSH key in AWS ---
resource "aws_key_pair" "dev_admin" {
  key_name   = "dev-admin-key"
  public_key = file("~/.ssh/dev-admin-ec2.pub") # if this fails, use the full path
}

# --- AMI lookup: Amazon Linux 2023 ---
data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-6.1-x86_64"
}

# --- EC2 instance ---
resource "aws_instance" "example" {
  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = "t3.micro"
  subnet_id                   = local.subnet_id
  vpc_security_group_ids      = [aws_security_group.ssh_only.id]
  key_name                    = aws_key_pair.dev_admin.key_name
  associate_public_ip_address = true

  tags = { Name = "infracost-lab" }
}

# --- Outputs ---
output "public_ip"     { value = aws_instance.example.public_ip }
output "ssh_command"   { value = "ssh -i ~/.ssh/dev-admin-ec2 ec2-user@${aws_instance.example.public_ip}" }
