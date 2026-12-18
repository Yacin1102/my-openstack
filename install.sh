#!/usr/bin/env bash
#
# install.sh - Installs OpenStack 2026.1 on one Ubuntu 24.04 machine with Kolla-Ansible.
#
# Usage (from your normal user, inside tmux so a lost connection doesn't stop it):
#   sudo bash install.sh
#
# Safe to run again: if a step fails, fix the cause and run the same command.
# Machine-specific settings (network cards, OpenStack address) are in config/lab.yml.

# Stop at the first failing command, on any unset variable,
# and when any part of a "a | b" pipeline fails.
set -euo pipefail

# --- Settings used throughout the script ---------------------------------------

# Folder of the Python virtual environment that holds Kolla-Ansible and Ansible.
VENV=/opt/kolla-venv

# List of machines and their roles. "all-in-one" = this machine plays every role.
# For a multinode setup later, point this to another inventory file.
INVENTORY=/etc/kolla/all-in-one

# Full path of the folder containing this script, so config/lab.yml is found
# whatever folder the script is started from.
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# SUDO_USER is the name of the person who typed "sudo". Stop with a clear message
# if it is empty (script not started with sudo, or started directly as root).
: "${SUDO_USER:?Run this with sudo from your normal user}"

# Home folder of that person, read from Ubuntu's user list (6th field of their line).
# Used in part 9 to give them their own copy of the login file.
USER_HOME="$(getent passwd "$SUDO_USER" | cut -d: -f6)"

# --- 1. System packages --------------------------------------------------------
# Refresh Ubuntu's package list, then install what Kolla-Ansible needs:
#   git                  download Kolla-Ansible from its Git repository (part 3)
#   python3-dev, gcc     compile Python packages that contain C code
#   libffi-dev, libssl-dev, libdbus-glib-1-dev   libraries those packages build against
#   python3-venv         create the virtual environment (part 2)
# -y answers "yes" to every question so the script never stops to wait.
apt-get update -y
apt-get install -y git python3-dev libffi-dev gcc libssl-dev libdbus-glib-1-dev python3-venv

# --- 2. Python virtual environment ---------------------------------------------
# Create a separate Python folder so Kolla-Ansible's packages never conflict with
# Ubuntu's own (re-running reuses the existing one), switch it on for the rest of
# the script, then update pip, since Ubuntu's version is too old for some packages.
python3 -m venv "$VENV" 
source "$VENV"/bin/activate
pip install -U pip

# --- 3. Kolla-Ansible ----------------------------------------------------------
# Install Kolla-Ansible from the stable/2026.1 branch, matching OpenStack 2026.1
# and the 2026.1 documentation.
pip install "git+https://opendev.org/openstack/kolla-ansible@stable/2026.1"
pip install docker dbus-python -c "https://releases.openstack.org/constraints/upper/2026.1"

# --- 4. Configuration folder and example files ---------------------------------
# /etc/kolla holds everything Kolla-Ansible reads: settings, passwords, inventory.
mkdir -p /etc/kolla

# Copy the example settings and password files only if they are not there yet.
# Copying passwords.yml again would replace the real passwords with an empty
# template, and the running cloud would no longer match them.
[ -f /etc/kolla/globals.yml ]   || cp "$VENV"/share/kolla-ansible/etc_examples/kolla/globals.yml /etc/kolla/
[ -f /etc/kolla/passwords.yml ] || cp "$VENV"/share/kolla-ansible/etc_examples/kolla/passwords.yml /etc/kolla/

# The one-machine inventory is never edited, so it is safe to copy every time.
cp "$VENV"/share/kolla-ansible/ansible/inventory/all-in-one "$INVENTORY"

# --- 5. Ansible requirements ---------------------------------------------------
# Download the extra Ansible modules ("collections") that Kolla-Ansible's playbooks use.
kolla-ansible install-deps

# --- 6. Passwords --------------------------------------------------------------
# Fill every empty value in /etc/kolla/passwords.yml with a random password,
# including the admin password. Values already filled are kept.
kolla-genpwd

# --- 7. Machine-specific settings ----------------------------------------------
# Kolla-Ansible reads every .yml file in globals.d on top of globals.yml.
# Copy this repository's settings (system, network cards, address, hypervisor)
# there, so the long globals.yml stays untouched.
mkdir -p /etc/kolla/globals.d
cp "$HERE/config/lab.yml" "/etc/kolla/globals.d/lab.yml"

# --- 8. Install OpenStack ------------------------------------------------------
#   bootstrap-servers   prepare Ubuntu: install Docker, adjust system settings
#   prechecks           look for problems (card names, busy ports) before going further.
#                       --use-test-images: accept the project's public test images from
#                       quay.io, which are meant for labs like this one, not production
#   deploy              download the containers, configure and start every service (the long part)
# Then install the "openstack" command to check the cloud from the terminal,
# pinned to the package versions tested with 2026.1 (-c = constraints file),
#   post-deploy         write the admin login files, including /etc/kolla/clouds.yaml
kolla-ansible bootstrap-servers -i "$INVENTORY"
kolla-ansible prechecks -i "$INVENTORY" --use-test-images
kolla-ansible deploy -i "$INVENTORY"

pip install python-openstackclient -c "https://releases.openstack.org/constraints/upper/2026.1"
kolla-ansible post-deploy -i "$INVENTORY"

# --- 9. Login file for the normal user -----------------------------------------
# clouds.yaml belongs to root, so Terraform and "openstack" (run as the normal user)
# cannot read it. Copy it to ~/.config/openstack, where both look for it:
#   mkdir     create the folder (as root, since the script runs as root)
#   install   copy the file, owned by the user, readable by them only (600),
#             because it contains the admin password
#   chown     make the folders created above belong to the user, not root
mkdir -p "$USER_HOME/.config/openstack"
install -m 600 -o "$SUDO_USER" -g "$SUDO_USER" /etc/kolla/clouds.yaml "$USER_HOME/.config/openstack/clouds.yaml"
chown "$SUDO_USER:" "$USER_HOME/.config" "$USER_HOME/.config/openstack"

# --- 10. How to log in ---------------------------------------------------------
# Read OpenStack's address (the VIP, where Horizon answers) from config/lab.yml:
# awk splits the line at the double quotes and keeps the 2nd piece, the address.
VIP="$(awk -F'"' '/^kolla_internal_vip_address:/ {print $2}' "$HERE/config/lab.yml")"

# Print where to log in, and the command that shows the admin password,
# rather than the password itself.
echo
echo "OpenStack is installed."
echo "Dashboard: http://$VIP"
echo "User:      admin"
echo "Password:  sudo grep keystone_admin_password /etc/kolla/passwords.yml"