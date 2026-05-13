# EC2 Instance for Vault
resource "aws_instance" "vault" {
  ami                    = data.aws_ami.rhel.id
  instance_type          = var.instance_type
  key_name               = var.key_name
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [aws_security_group.vault.id]
  iam_instance_profile   = aws_iam_instance_profile.vault.name

  root_block_device {
    volume_type           = "gp3"
    volume_size           = 50
    encrypted             = true
    delete_on_termination = true
  }

  user_data = templatefile("${path.module}/user_data.sh", {
    vault_version      = var.vault_version
    vault_license      = var.vault_license
    enable_auto_unseal = var.enable_auto_unseal
    kms_key_id         = var.enable_auto_unseal ? aws_kms_key.vault[0].id : ""
    aws_region         = var.aws_region
  })

  tags = merge(
    var.tags,
    {
      Name = "${var.prefix}-vault-enterprise"
    }
  )

  lifecycle {
    ignore_changes = [ami]
  }
}

# Elastic IP for Vault instance
resource "aws_eip" "vault" {
  count    = var.associate_public_ip ? 1 : 0
  domain   = "vpc"
  instance = aws_instance.vault.id

  tags = merge(
    var.tags,
    {
      Name = "${var.prefix}-vault-eip"
    }
  )
}