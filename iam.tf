# IAM Role for Vault EC2 instance
resource "aws_iam_role" "vault" {
  name_prefix = "${var.prefix}-vault-role-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = merge(
    var.tags,
    {
      Name = "${var.prefix}-vault-role"
    }
  )
}

# IAM Policy for Vault auto-unseal (AWS KMS)
resource "aws_iam_role_policy" "vault_kms" {
  count = var.enable_auto_unseal ? 1 : 0
  name  = "vault-kms-unseal"
  role  = aws_iam_role.vault.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "kms:Encrypt",
          "kms:Decrypt",
          "kms:DescribeKey"
        ]
        Resource = aws_kms_key.vault[0].arn
      }
    ]
  })
}

# IAM Instance Profile
resource "aws_iam_instance_profile" "vault" {
  name_prefix = "${var.prefix}-vault-profile-"
  role        = aws_iam_role.vault.name

  tags = merge(
    var.tags,
    {
      Name = "${var.prefix}-vault-profile"
    }
  )
}