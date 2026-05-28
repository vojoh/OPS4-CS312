# Outputs

output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.minecraft.id
}

output "public_ip" {
  description = "Public IP of the Minecraft server"
  value       = aws_instance.minecraft.public_ip
}

output "public_dns" {
  description = "Public DNS name"
  value       = aws_instance.minecraft.public_dns
}

output "security_group_id" {
  description = "Security group ID"
  value       = aws_security_group.minecraft.id
}

output "ami_id" {
  description = "AMI ID in use"
  value       = aws_instance.minecraft.ami
}

output "minecraft_connect" {
  description = "Connection string for MC client"
  value       = "${aws_instance.minecraft.public_ip}:25565"
}

output "ssh_command" {
  description = "SSH command"
  value       = "ssh -i ${var.ssh_private_key_path} ubuntu@${aws_instance.minecraft.public_ip}"
}

output "nmap_command" {
  description = "nmap check for MC port"
  value       = "nmap -sV -Pn -p T:25565 ${aws_instance.minecraft.public_ip}"
}

output "kubectl_command" {
  description = "Check pods via SSH"
  value       = "ssh -i ${var.ssh_private_key_path} ubuntu@${aws_instance.minecraft.public_ip} 'sudo kubectl get pods -n minecraft'"
}
