# EBS volume for Vault data
resource "aws_ebs_volume" "vault_data" {
  availability_zone = var.availability_zone
  size              = var.vault_data_volume_size
  type              = "gp3"
  encrypted         = true

  tags = merge(
    var.tags,
    {
      Name = "${var.prefix}-vault-data"
    }
  )
}

# Attach EBS volume to instance
resource "aws_volume_attachment" "vault_data" {
  device_name = "/dev/sdf"
  volume_id   = aws_ebs_volume.vault_data.id
  instance_id = aws_instance.vault.id
}