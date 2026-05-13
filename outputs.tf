output "vault_instance_id" {
  description = "EC2 instance ID of the Vault server"
  value       = aws_instance.vault.id
}

output "vault_private_ip" {
  description = "Private IP address of the Vault server"
  value       = aws_instance.vault.private_ip
}

output "vault_public_ip" {
  description = "Public IP address of the Vault server (if EIP is enabled)"
  value       = var.associate_public_ip ? aws_eip.vault[0].public_ip : aws_instance.vault.public_ip
}

output "vault_url" {
  description = "URL to access Vault UI and API"
  value       = "https://${var.associate_public_ip ? aws_eip.vault[0].public_ip : aws_instance.vault.public_ip}:8200"
}

output "vault_security_group_id" {
  description = "Security group ID for the Vault instance"
  value       = aws_security_group.vault.id
}

output "vault_iam_role_arn" {
  description = "IAM role ARN for the Vault instance"
  value       = aws_iam_role.vault.arn
}

output "vault_kms_key_id" {
  description = "KMS key ID for Vault auto-unseal (if enabled)"
  value       = var.enable_auto_unseal ? aws_kms_key.vault[0].id : null
}

output "vault_data_volume_id" {
  description = "EBS volume ID for Vault data"
  value       = aws_ebs_volume.vault_data.id
}

output "ssh_command" {
  description = "SSH command to connect to the Vault instance"
  value       = "ssh -i /path/to/${var.key_name}.pem ec2-user@${var.associate_public_ip ? aws_eip.vault[0].public_ip : aws_instance.vault.public_ip}"
}

output "initialization_instructions" {
  description = "Instructions for initializing Vault"
  value       = <<-EOT
    1. SSH into the instance: ssh -i /path/to/${var.key_name}.pem ec2-user@${var.associate_public_ip ? aws_eip.vault[0].public_ip : aws_instance.vault.public_ip}
    2. Check Vault status: vault status
    3. Initialize Vault: vault operator init
    4. Save the unseal keys and root token securely
    5. Access Vault UI: https://${var.associate_public_ip ? aws_eip.vault[0].public_ip : aws_instance.vault.public_ip}:8200
    
    Note: If auto-unseal is enabled, Vault will automatically unseal after initialization.
  EOT
}