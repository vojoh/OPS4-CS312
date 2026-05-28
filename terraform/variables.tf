# Variables for ops4 k8s infra

variable "onid" {
  description = "ONID username — used to name/tag resources"
  type        = string
}

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "EC2 instance size (t3.small = 2 GiB, enough for MC + k3s)"
  type        = string
  default     = "t3.small"
}

variable "root_volume_size" {
  description = "Root EBS volume size in GB"
  type        = number
  default     = 20
}

variable "ssh_public_key_path" {
  description = "Path to SSH public key"
  type        = string
  default     = "~/.ssh/cs312-key.pub"
}

variable "ssh_private_key_path" {
  description = "Path to SSH private key (for Ansible)"
  type        = string
  default     = "~/.ssh/cs312-key.pem"
}

# TODO: Replace 0.0.0.0/0 with your actual IP before deploying
variable "ssh_allowed_cidr" {
  description = "CIDR allowed for SSH — set to your IP/32"
  type        = string
  default     = "0.0.0.0/0"
}

variable "ecr_registry" {
  description = "ECR registry URI"
  type        = string
}

variable "ecr_repo" {
  description = "ECR repository name"
  type        = string
  default     = "minecraft-server"
}

variable "minecraft_image_tag" {
  description = "Pinned image tag from ECR (don't use latest)"
  type        = string
  default     = "mc-1.21.1-build1"
}

variable "s3_backup_bucket" {
  description = "S3 bucket for world backups"
  type        = string
}

variable "server_motd" {
  description = "Minecraft MOTD"
  type        = string
  default     = "Johnny Vo - CS312"
}
