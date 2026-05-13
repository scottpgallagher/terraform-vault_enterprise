#!/bin/bash
set -e

# Log all output
exec > >(tee /var/log/user-data.log)
exec 2>&1

echo "Starting Vault Enterprise installation..."

# Update system
echo "Updating system packages..."
sudo dnf update -y

# Install required packages
echo "Installing required packages..."
sudo dnf install -y wget unzip jq

# Create vault user
echo "Creating vault user..."
sudo useradd --system --home /etc/vault.d --shell /bin/false vault

# Download and install Vault Enterprise
VAULT_VERSION="${vault_version}"
echo "Downloading Vault Enterprise version $VAULT_VERSION..."
cd /tmp
wget https://releases.hashicorp.com/vault/$${VAULT_VERSION}/vault_$${VAULT_VERSION}_linux_amd64.zip
unzip vault_$${VAULT_VERSION}_linux_amd64.zip
sudo mv vault /usr/local/bin/
sudo chmod +x /usr/local/bin/vault
rm vault_$${VAULT_VERSION}_linux_amd64.zip

# Verify installation
vault version

# Create directories
echo "Creating Vault directories..."
sudo mkdir -p /etc/vault.d
sudo mkdir -p /opt/vault/data
sudo mkdir -p /opt/vault/logs

# Format and mount data volume
echo "Setting up data volume..."
while [ ! -e /dev/xvdf ]; do
  echo "Waiting for EBS volume to attach..."
  sleep 5
done

# Check if volume is already formatted
if ! sudo file -s /dev/xvdf | grep -q ext4; then
  echo "Formatting data volume..."
  sudo mkfs.ext4 /dev/xvdf
fi

# Mount the volume
sudo mount /dev/xvdf /opt/vault/data

# Add to fstab for persistence
if ! grep -q "/dev/xvdf" /etc/fstab; then
  echo "/dev/xvdf /opt/vault/data ext4 defaults,nofail 0 2" | sudo tee -a /etc/fstab
fi

# Set ownership
sudo chown -R vault:vault /opt/vault
sudo chown -R vault:vault /etc/vault.d

# Create Vault configuration
echo "Creating Vault configuration..."
%{ if enable_auto_unseal }
cat <<EOF | sudo tee /etc/vault.d/vault.hcl
ui = true
disable_mlock = false

storage "file" {
  path = "/opt/vault/data"
}

listener "tcp" {
  address       = "0.0.0.0:8200"
  tls_disable   = 1
}

seal "awskms" {
  region     = "${aws_region}"
  kms_key_id = "${kms_key_id}"
}

api_addr = "http://$(curl -s http://169.254.169.254/latest/meta-data/local-ipv4):8200"
cluster_addr = "https://$(curl -s http://169.254.169.254/latest/meta-data/local-ipv4):8201"

log_level = "info"
EOF
%{ else }
cat <<EOF | sudo tee /etc/vault.d/vault.hcl
ui = true
disable_mlock = false

storage "file" {
  path = "/opt/vault/data"
}

listener "tcp" {
  address       = "0.0.0.0:8200"
  tls_disable   = 1
}

api_addr = "http://$(curl -s http://169.254.169.254/latest/meta-data/local-ipv4):8200"
cluster_addr = "https://$(curl -s http://169.254.169.254/latest/meta-data/local-ipv4):8201"

log_level = "info"
EOF
%{ endif }

sudo chown vault:vault /etc/vault.d/vault.hcl
sudo chmod 640 /etc/vault.d/vault.hcl

# Create Vault license file
echo "Creating Vault license file..."
cat <<EOF | sudo tee /etc/vault.d/license.hclic
${vault_license}
EOF
sudo chown vault:vault /etc/vault.d/license.hclic
sudo chmod 640 /etc/vault.d/license.hclic

# Set Vault license environment variable
echo "VAULT_LICENSE_PATH=/etc/vault.d/license.hclic" | sudo tee -a /etc/environment

# Create systemd service
echo "Creating Vault systemd service..."
cat <<EOF | sudo tee /etc/systemd/system/vault.service
[Unit]
Description=HashiCorp Vault Enterprise
Documentation=https://www.vaultproject.io/docs/
Requires=network-online.target
After=network-online.target
ConditionFileNotEmpty=/etc/vault.d/vault.hcl

[Service]
Type=notify
User=vault
Group=vault
ProtectSystem=full
ProtectHome=read-only
PrivateTmp=yes
PrivateDevices=yes
SecureBits=keep-caps
AmbientCapabilities=CAP_IPC_LOCK
CapabilityBoundingSet=CAP_SYSLOG CAP_IPC_LOCK
NoNewPrivileges=yes
Environment="VAULT_LICENSE_PATH=/etc/vault.d/license.hclic"
ExecStart=/usr/local/bin/vault server -config=/etc/vault.d/vault.hcl
ExecReload=/bin/kill --signal HUP \$MAINPID
KillMode=process
KillSignal=SIGINT
Restart=on-failure
RestartSec=5
TimeoutStopSec=30
LimitNOFILE=65536
LimitMEMLOCK=infinity

[Install]
WantedBy=multi-user.target
EOF

# Set capabilities for mlock
sudo setcap cap_ipc_lock=+ep /usr/local/bin/vault

# Enable and start Vault service
echo "Starting Vault service..."
sudo systemctl daemon-reload
sudo systemctl enable vault
sudo systemctl start vault

# Wait for Vault to start
echo "Waiting for Vault to start..."
sleep 10

# Set Vault address for CLI
echo "export VAULT_ADDR='http://127.0.0.1:8200'" | sudo tee -a /etc/profile.d/vault.sh
echo "export VAULT_ADDR='http://127.0.0.1:8200'" >> /home/ec2-user/.bashrc

# Check Vault status
echo "Checking Vault status..."
export VAULT_ADDR='http://127.0.0.1:8200'
vault status || true

echo "Vault Enterprise installation complete!"
echo "Vault is running but not initialized."
echo "To initialize Vault, run: vault operator init"
echo "Access Vault UI at: http://$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4):8200"

# Made with Bob
