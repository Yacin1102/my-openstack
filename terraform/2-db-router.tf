# A second router linking the DB network and the private network
resource "openstack_networking_router_v2" "db" {
  name = "DB-IRS-Router"
}

# Its leg on the DB network: takes the subnet's gateway, 10.100.100.1
resource "openstack_networking_router_interface_v2" "db_side" {
  router_id = openstack_networking_router_v2.db.id
  subnet_id = openstack_networking_subnet_v2.db.id
}

# Its leg on the private network: 10.0.0.1 already belongs to router1,
# so we create a port with the address we choose, 10.0.0.3
resource "openstack_networking_port_v2" "db_router_private" {
  name       = "DB-IRS-Router-private"
  network_id = openstack_networking_network_v2.private.id
  fixed_ip {
    subnet_id  = openstack_networking_subnet_v2.private.id
    ip_address = "10.0.0.3"
  }
  lifecycle { # Neutron fills these in when the router takes the port
    ignore_changes = [device_id, device_owner]
  }
}

# Plugs that port into the router
resource "openstack_networking_router_interface_v2" "private_side" {
  router_id = openstack_networking_router_v2.db.id
  port_id   = openstack_networking_port_v2.db_router_private.id
}