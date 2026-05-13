# Vault Enterprise on AWS RHEL EC2

This Terraform configuration deploys a single HashiCorp Vault Enterprise instance on a RHEL 9 EC2 instance in AWS.

## Features

- **RHEL 9 EC2 Instance**: Latest Red Hat Enterprise Linux AMI
- **Vault Enterprise**: Automated installation and configuration
- **AWS KMS Auto-Unseal**: Optional automatic unsealing using AWS KMS
- **Persistent Storage**: Dedicated EBS volume for Vault data
- **Security Groups**: Pre-configured for Vault API, UI, and cluster communication
- **IAM Roles**: Proper IAM configuration for KMS access
- **Elastic IP**: Optional public IP assignment
- **Systemd Service**: Vault runs as a managed service

## Prerequisites

1. **AWS Account** with appropriate permissions
2. **Terraform** >= 1.0 installed
3. **AWS CLI** configured with credentials
4. **Vault Enterprise License** key
5. **EC2 Key Pair** for SSH access
6. **VPC and Subnet** already created in AWS

## Quick Start

### 1. Clone or Create the Configuration

Ensure all files are in the same directory:
- `main.tf` - Terraform and provider configuration, data sources
- `compute.tf` - EC2 instance and Elastic IP resources
- `security.tf` - Security group configuration
- `iam.tf` - IAM roles, policies, and instance profile
- `kms.tf` - KMS key for auto-unseal
- `storage.tf` - EBS volumes and attachments
- `variables.tf` - Input variable definitions
- `outputs.tf` - Output value definitions
- `user_data.sh` - Vault installation and configuration script
- `terraform.tfvars.example` - Example variable values

### 2. Configure Variables

Copy the example variables file and customize it:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your values:

```hcl
aws_region        = "us-east-1"
availability_zone = "us-east-1a"
vpc_id            = "vpc-xxxxx"
subnet_id         = "subnet-xxxxx"
key_name          = "my-key-pair"
vault_license     = "02MV4UU43BK5HGYYTOJZWFQMTMNNEWU33JLJVVU..."
```

**Important**: Keep your `terraform.tfvars` file secure and never commit it to version control!

### 3. Initialize Terraform

```bash
terraform init
```

### 4. Review the Plan

```bash
terraform plan
```

### 5. Deploy

```bash
terraform apply
```

Type `yes` when prompted to confirm.

## Post-Deployment

### Access the Instance

After deployment, Terraform will output important information:

```bash
terraform output
```

SSH into the instance:

```bash
ssh -i /path/to/your-key.pem ec2-user@<public_ip>
```

### Initialize Vault

1. SSH into the instance
2. Set the Vault address:
   ```bash
   export VAULT_ADDR='http://127.0.0.1:8200'
   ```

3. Check Vault status:
   ```bash
   vault status
   ```

4. Initialize Vault:
   ```bash
   vault operator init
   ```

5. **IMPORTANT**: Save the unseal keys and root token securely! You'll need these to access Vault.

### Access Vault UI

Open your browser and navigate to:
```
http://<public_ip>:8200
```

Login with the root token from the initialization step.

## Configuration Details

### Vault Configuration

The Vault configuration is located at `/etc/vault.d/vault.hcl` on the instance:

- **Storage Backend**: File storage at `/opt/vault/data`
- **Listener**: HTTP on port 8200 (TLS disabled for simplicity)
- **UI**: Enabled
- **Auto-Unseal**: AWS KMS (if enabled)

### Security Groups

The security group allows:
- **Port 8200**: Vault API and UI
- **Port 8201**: Vault cluster communication
- **Port 22**: SSH access

**Production Recommendation**: Restrict `allowed_cidr_blocks` and `allowed_ssh_cidr_blocks` to specific IP ranges.

### Storage

- **Root Volume**: 50 GB GP3 (encrypted)
- **Data Volume**: Configurable size (default 100 GB), GP3 (encrypted)
- **Mount Point**: `/opt/vault/data`

### IAM Permissions

The EC2 instance has an IAM role with permissions to:
- Encrypt/Decrypt with the KMS key (if auto-unseal is enabled)
- Describe the KMS key

## Variables Reference

| Variable | Description | Default | Required |
|----------|-------------|---------|----------|
| `aws_region` | AWS region | `us-east-1` | No |
| `prefix` | Resource name prefix | `vault` | No |
| `vpc_id` | VPC ID | - | Yes |
| `subnet_id` | Subnet ID | - | Yes |
| `availability_zone` | AZ for EBS volume | - | Yes |
| `key_name` | EC2 key pair name | - | Yes |
| `instance_type` | EC2 instance type | `t3.medium` | No |
| `vault_version` | Vault version | `1.15.6+ent` | No |
| `vault_license` | Vault license key | - | Yes |
| `vault_data_volume_size` | Data volume size (GB) | `100` | No |
| `allowed_cidr_blocks` | CIDR blocks for Vault access | `["0.0.0.0/0"]` | No |
| `allowed_ssh_cidr_blocks` | CIDR blocks for SSH | `["0.0.0.0/0"]` | No |
| `associate_public_ip` | Assign Elastic IP | `true` | No |
| `enable_auto_unseal` | Enable KMS auto-unseal | `true` | No |
| `tags` | Additional tags | `{}` | No |

## Outputs

After deployment, the following outputs are available:

- `vault_instance_id`: EC2 instance ID
- `vault_private_ip`: Private IP address
- `vault_public_ip`: Public IP address
- `vault_url`: Vault URL
- `vault_security_group_id`: Security group ID
- `vault_iam_role_arn`: IAM role ARN
- `vault_kms_key_id`: KMS key ID (if auto-unseal enabled)
- `vault_data_volume_id`: EBS volume ID
- `ssh_command`: SSH command to connect
- `initialization_instructions`: Step-by-step initialization guide

## Maintenance

### Viewing Logs

```bash
# Vault service logs
sudo journalctl -u vault -f

# User data logs
sudo cat /var/log/user-data.log
```

### Restarting Vault

```bash
sudo systemctl restart vault
```

### Checking Vault Status

```bash
vault status
```

### Backup

The Vault data is stored on a separate EBS volume. You can:
1. Create EBS snapshots for backups
2. Use Vault's built-in snapshot functionality

## Security Considerations

### Production Recommendations

1. **Enable TLS**: Configure TLS certificates for HTTPS
2. **Restrict Access**: Limit `allowed_cidr_blocks` to specific IPs
3. **Use Private Subnets**: Deploy in private subnet with bastion host
4. **Enable Audit Logging**: Configure Vault audit devices
5. **Backup Strategy**: Implement regular EBS snapshots
6. **Monitoring**: Set up CloudWatch alarms for instance health
7. **Secrets Management**: Use AWS Secrets Manager for the license key
8. **Network Segmentation**: Use security groups and NACLs effectively

### License Management

The Vault license is stored at `/etc/vault.d/license.hclic` on the instance. In production:
- Use AWS Secrets Manager or Parameter Store
- Rotate licenses before expiration
- Monitor license expiration dates

## Troubleshooting

### Vault Won't Start

Check the logs:
```bash
sudo journalctl -u vault -n 50
```

Common issues:
- License file not found or invalid
- Data directory permissions
- Port already in use

### Can't Access Vault UI

1. Check security group rules
2. Verify instance is running: `terraform output vault_instance_id`
3. Check Vault status: `vault status`
4. Verify firewall rules on the instance

### Auto-Unseal Not Working

1. Verify IAM role has KMS permissions
2. Check KMS key policy
3. Review Vault logs for KMS errors

## Cleanup

To destroy all resources:

```bash
terraform destroy
```

**Warning**: This will delete the Vault instance and all data. Make sure to backup any important data first!

## Cost Estimation

Approximate monthly costs (us-east-1):
- **t3.medium EC2**: ~$30/month
- **100 GB EBS GP3**: ~$8/month
- **Elastic IP**: Free (when attached)
- **KMS Key**: $1/month + API calls
- **Data Transfer**: Variable

**Total**: ~$40-50/month (excluding data transfer)

## Support

For issues with:
- **Terraform Configuration**: Check Terraform documentation
- **Vault Enterprise**: Consult HashiCorp Vault documentation
- **AWS Resources**: Refer to AWS documentation

## License

This Terraform configuration is provided as-is. Vault Enterprise requires a valid license from HashiCorp.

## Version History

- **v1.0.0**: Initial release with RHEL 9, Vault Enterprise, and AWS KMS auto-unseal support