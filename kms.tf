# KMS Key for auto-unseal
resource "aws_kms_key" "vault" {
  count               = var.enable_auto_unseal ? 1 : 0
  description         = "KMS key for Vault auto-unseal"
  enable_key_rotation = true

  tags = merge(
    var.tags,
    {
      Name = "${var.prefix}-vault-kms"
    }
  )
}

resource "aws_kms_alias" "vault" {
  count         = var.enable_auto_unseal ? 1 : 0
  name          = "alias/${var.prefix}-vault-unseal"
  target_key_id = aws_kms_key.vault[0].key_id
}