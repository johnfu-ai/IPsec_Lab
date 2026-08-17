#!/usr/bin/env bash
set -euo pipefail

echo "=== Installing Docker in WSL2 ==="

# Install docker.io (Ubuntu native package)
sudo apt-get update -qq
sudo apt-get install -y docker.io

# Start Docker daemon
sudo dockerd &>/dev/null &
sleep 3

# Add user to docker group (avoids needing sudo for docker commands)
sudo usermod -aG docker $USER

echo ""
echo "Docker installed and started."
echo "NOTE: You may need to log out and back in for the 'docker' group to take effect."
echo "      Or run: newgrp docker"
echo ""
echo "Then run: cd /home/john/IPsec_Lab && sudo ./scripts/docker-build.sh"
