#!/bin/bash

# ==============================================================================
# SETUP SCRIPT FOR UBUNTU (Proxmox VM)
# Target: Ruby on Rails environment with `rv` (Rust Version Manager)
# Usage: Run as root: ./setup_server.sh
# ==============================================================================

set -e  # Exit immediately if a command exits with a non-zero status.

# --- 1. CONFIGURATION ---
DEPLOY_USER="deploy"
RUBY_VERSION="3.4.2"  # The version we want to test with

echo ">>> Starting Server Setup..."

# --- 2. SYSTEM UPDATE & DEPENDENCIES ---
echo ">>> Updating system and installing base dependencies..."
apt-get update -y
apt-get upgrade -y

# Install essential build tools (needed for compiling gems later)
# git: for pulling code
# curl: for installing rv
# build-essential: GCC, Make, etc.
# libssl-dev, libreadline-dev, zlib1g-dev: Common Ruby library dependencies
apt-get install -y git curl build-essential libssl-dev libreadline-dev zlib1g-dev

# --- 3. CREATE DEPLOY USER ---
echo ">>> Setting up deploy user: $DEPLOY_USER"
if id "$DEPLOY_USER" &>/dev/null; then
    echo "    User $DEPLOY_USER already exists. Skipping creation."
else
    # Create user with home directory and bash shell
    useradd -m -s /bin/bash "$DEPLOY_USER"
    # Add to sudoers (optional, but useful for debugging)
    usermod -aG sudo "$DEPLOY_USER"
    # Set a temporary password (CHANGE THIS LATER or use SSH keys)
    echo "$DEPLOY_USER:password123" | chpasswd
    echo "    User created with password: password123"
fi

# --- 4. INSTALL RV (AS DEPLOY USER) ---
echo ">>> Installing rv for $DEPLOY_USER..."

# We run this block AS the deploy user so rv is installed in THEIR home dir
sudo -u "$DEPLOY_USER" bash <<EOF
    # 1. Download and install rv
    # (This is the official install command from rv's docs)
    curl -fsSL https://rv.spinel.coop/install.sh | bash

    # 2. Add rv to shell configuration (bashrc)
    # The installer usually does this, but we force it to be sure
    if ! grep -q "rv/bin" ~/.bashrc; then
        echo 'export PATH="\$HOME/.rv/bin:\$PATH"' >> ~/.bashrc
    fi

    # 3. Source the config immediately for this script session
    export PATH="\$HOME/.rv/bin:\$PATH"

    # 4. Install the target Ruby version
    echo ">>> Installing Ruby $RUBY_VERSION using rv..."
    rv install $RUBY_VERSION

    # 5. Verify installation
    echo ">>> Verification:"
    rv list
    rv exec $RUBY_VERSION -- ruby -v
EOF

echo "============================================================"
echo ">>> SETUP COMPLETE!"
echo ">>> IP Address: $(hostname -I | awk '{print $1}')"
echo ">>> User: $DEPLOY_USER"
echo ">>> Ruby: $RUBY_VERSION (Installed via rv)"
echo "============================================================"