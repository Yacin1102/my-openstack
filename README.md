# My OpenStack

Your own private cloud on one virtual machine. A single script installs
OpenStack 2026.1 with Kolla-Ansible, so the whole setup can be repeated on
any machine.

> **Status:** early stage. The install script is written and reviewed, and is
> being tested on its first real machine.

## What you get

- OpenStack's core services: Keystone, Nova, Neutron, Glance, Placement and the
  Horizon dashboard
- Every service in its own container, managed by Kolla-Ansible
- An `admin` account with a random password, and a login file ready for
  Terraform or the `openstack` command

## Requirements

- A computer with 16 GB of RAM and VirtualBox
- A virtual machine with Ubuntu Server **24.04**, 8 GB of RAM or more, 4 CPUs
  and 60 GB of disk
- Three network cards on that machine:

| Card | VirtualBox type | Address | Used for |
| --- | --- | --- | --- |
| 1 | NAT | Automatic | Internet access |
| 2 | Host-only | Fixed, `192.168.56.10` | Management, SSH and the dashboard |
| 3 | Host-only, promiscuous mode "Allow All" | None | OpenStack's public network |

Card 3 must be switched on but have no address: Neutron takes it over to
connect the cloud's virtual networks to the outside.

## Quick start

On the virtual machine:

```bash
git clone https://github.com/USERNAME/openstack-homelab.git
cd my-openstack
```

Check your network card names with `ip -br link`, and update
`config/lab.yml`. Then:

```bash
tmux                     # keeps the install running if you disconnect
sudo bash install.sh
```

At the end, the script prints the dashboard address. The user is `admin`,
and this shows the password:

```bash
sudo grep keystone_admin_password /etc/kolla/passwords.yml
```

## Configuration

Everything specific to your machine is in `config/lab.yml`:

| Setting | Default | Meaning |
| --- | --- | --- |
| `kolla_base_distro` | `ubuntu` | System the containers are built on |
| `network_interface` | `enp0s8` | Management card (card 2) |
| `neutron_external_interface` | `enp0s9` | Card handed to Neutron (card 3) |
| `kolla_internal_vip_address` | `192.168.56.11` | Address where OpenStack answers. Must be free |
| `nova_compute_virt_type` | `qemu` | `qemu` works everywhere; `kvm` is faster if it is enabled |

To change a setting after the install, edit the file, copy it again to
`/etc/kolla/globals.d/` and run `kolla-ansible reconfigure`.

## How it works

`install.sh` follows the official Kolla-Ansible quick start, adapted so it can
be run again safely:

1. Installs the system packages and a Python virtual environment
2. Installs Kolla-Ansible 2026.1 and its Ansible requirements
3. Generates random passwords, keeping existing ones on a second run
4. Copies `config/lab.yml` into Kolla-Ansible's settings
5. Prepares the machine, checks it, deploys OpenStack and creates the login file
6. Gives your user a private copy of the login file in `~/.config/openstack`

If a step fails, fix the cause and run the same command again.

## Limits

- This is a cloud for learning and testing, not for real data. Everything runs
on one machine, so nothing takes over if it fails, and the dashboard uses plain
HTTP.
- Uses the Kolla project's public test images, which are not meant for production.

## Credits

Built with the help of the
[Kolla-Ansible documentation](https://docs.openstack.org/kolla-ansible/2026.1/user/quickstart.html).

## License

[MIT](LICENSE)
