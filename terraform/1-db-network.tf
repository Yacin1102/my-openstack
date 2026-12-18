# The DB network, isolated for now: nothing connects it to the rest yet
resource "openstack_networking_network_v2" "db" {
  name = "DB-IRS3-Cloud-Network"
}

resource "openstack_networking_subnet_v2" "db" {
  name       = "DB-SubNet"
  network_id = openstack_networking_network_v2.db.id
  cidr       = "10.100.100.0/24"
  gateway_ip = "10.100.100.1"
}