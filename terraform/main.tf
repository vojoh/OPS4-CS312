# Ops 4 — Minecraft on k3s
# Johnny Vo — CS312

terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# Using default VPC + public subnet, same as ops3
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

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

resource "aws_key_pair" "minecraft" {
  key_name   = "minecraft-k8s-key-${var.onid}"
  public_key = file(var.ssh_public_key_path)

  tags = {
    Owner = var.onid
  }
}

# Minimal SG: SSH restricted to known source, 25565 for MC, everything else closed
resource "aws_security_group" "minecraft" {
  name        = "minecraft-k8s-sg-${var.onid}"
  description = "Allow SSH (restricted) and Minecraft traffic"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_allowed_cidr]
  }

  ingress {
    description = "Minecraft"
    from_port   = 25565
    to_port     = 25565
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name  = "minecraft-k8s-sg-${var.onid}"
    Owner = var.onid
  }
}

# Single-node k3s host. Uses LabInstanceProfile for AWS access (S3, ECR).
resource "aws_instance" "minecraft" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  key_name               = aws_key_pair.minecraft.key_name
  vpc_security_group_ids = [aws_security_group.minecraft.id]
  subnet_id              = data.aws_subnets.default.ids[0]
  iam_instance_profile   = "LabInstanceProfile"

  associate_public_ip_address = true

  root_block_device {
    volume_size = var.root_volume_size
    volume_type = "gp3"
  }

  user_data = file("${path.module}/../cloud-init/userdata.yml")

  tags = {
    Name  = "minecraft-k8s-${var.onid}"
    Owner = var.onid
  }
}

# Run ansible after the instance comes up
resource "null_resource" "ansible" {
  depends_on = [aws_instance.minecraft]

  triggers = {
    instance_id = aws_instance.minecraft.id
  }

  provisioner "local-exec" {
    working_dir = "${path.module}/../ansible"
    command     = <<-EOT
      # cloud-init + k3s install takes a bit longer than docker did
      echo "Waiting for instance to be ready..."
      sleep 90

      echo '[minecraft]' > inventory.ini
      echo '${aws_instance.minecraft.public_ip} ansible_user=ubuntu ansible_ssh_private_key_file=${var.ssh_private_key_path} ansible_ssh_common_args="-o StrictHostKeyChecking=accept-new"' >> inventory.ini

      ANSIBLE_HOST_KEY_CHECKING=False ansible-playbook \
        -i inventory.ini \
        playbook.yml \
        -e "ecr_registry=${var.ecr_registry}" \
        -e "ecr_repo=${var.ecr_repo}" \
        -e "minecraft_image_tag=${var.minecraft_image_tag}" \
        -e "s3_backup_bucket=${var.s3_backup_bucket}" \
        -e "aws_region=${var.aws_region}" \
        -e "server_motd=${var.server_motd}"
    EOT
  }
}
