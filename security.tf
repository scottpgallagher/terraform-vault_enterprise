# Security Group for Vault
resource "aws_security_group" "vault" {
  name_prefix = "${var.prefix}-vault-sg-"
  description = "Security group for Vault Enterprise instance"
  vpc_id      = var.vpc_id

  # Vault API/UI
  ingress {
    from_port   = 8200
    to_port     = 8200
    protocol    = "tcp"
    cidr_blocks = var.allowed_cidr_blocks
    description = "Vault API and UI"
  }

  # Vault cluster communication (if clustering later)
  ingress {
    from_port   = 8201
    to_port     = 8201
    protocol    = "tcp"
    cidr_blocks = var.allowed_cidr_blocks
    description = "Vault cluster communication"
  }

  # SSH access
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.allowed_ssh_cidr_blocks
    description = "SSH access"
  }

  # Outbound internet access
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow all outbound traffic"
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.prefix}-vault-sg"
    }
  )
}