variable "aws_region" {
  description = "AWS region where resources will be created"
  type        = string
  default     = "us-east-1"
}

variable "prefix" {
  description = "Prefix for resource names"
  type        = string
  default     = "vault"
}

variable "vpc_id" {
  description = "VPC ID where Vault instance will be deployed"
  type        = string
}

variable "subnet_id" {
  description = "Subnet ID where Vault instance will be deployed"
  type        = string
}

variable "availability_zone" {
  description = "Availability zone for EBS volume (must match subnet AZ)"
  type        = string
}

variable "key_name" {
  description = "EC2 key pair name for SSH access"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type for Vault"
  type        = string
  default     = "t3.medium"
}

variable "vault_version" {
  description = "Vault Enterprise version to install"
  type        = string
  default     = "1.15.6+ent"
}

variable "vault_license" {
  description = "Vault Enterprise license key"
  type        = string
  sensitive   = true
}

variable "vault_data_volume_size" {
  description = "Size of the EBS volume for Vault data in GB"
  type        = number
  default     = 100
}

variable "allowed_cidr_blocks" {
  description = "CIDR blocks allowed to access Vault API (port 8200)"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "allowed_ssh_cidr_blocks" {
  description = "CIDR blocks allowed SSH access"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "associate_public_ip" {
  description = "Whether to associate an Elastic IP with the instance"
  type        = bool
  default     = true
}

variable "enable_auto_unseal" {
  description = "Enable AWS KMS auto-unseal for Vault"
  type        = bool
  default     = true
}

variable "tags" {
  description = "Additional tags to apply to resources"
  type        = map(string)
  default = {
    Environment = "production"
    ManagedBy   = "terraform"
  }
}