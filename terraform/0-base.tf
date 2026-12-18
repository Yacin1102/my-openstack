# External network, bridged to enp0s9 (physnet1 = br-ex in Kolla)
resource "openstack_networking_network_v2" "public" {
  name     = "public"
  external = true
  segments {
    network_type     = "flat"
    physical_network = "physnet1"
  }
}

resource "openstack_networking_subnet_v2" "public" {
  name        = "public-subnet"
  network_id  = openstack_networking_network_v2.public.id
  cidr        = "192.168.56.0/24"
  gateway_ip  = "192.168.56.1"
  enable_dhcp = false
  allocation_pool { # floating IPs come from here
    start = "192.168.56.50"
    end   = "192.168.56.70"
  }
}

resource "openstack_networking_network_v2" "private" {
  name = "private"
}

resource "openstack_networking_subnet_v2" "private" {
  name       = "private-subnet"
  network_id = openstack_networking_network_v2.private.id
  cidr       = "10.0.0.0/26"
  gateway_ip = "10.0.0.1"
}

resource "openstack_networking_router_v2" "router1" {
  name                = "router1"
  external_network_id = openstack_networking_network_v2.public.id
  depends_on          = [openstack_networking_subnet_v2.public] # gateway needs a subnet
}

resource "openstack_networking_router_interface_v2" "router1_private" {
  router_id = openstack_networking_router_v2.router1.id
  subnet_id = openstack_networking_subnet_v2.private.id
}

# Glance downloads the image itself
resource "openstack_images_image_v2" "cirros" {
  name             = "cirros"
  image_source_url = "https://download.cirros-cloud.net/0.6.3/cirros-0.6.3-x86_64-disk.img"
  container_format = "bare"
  disk_format      = "qcow2"
  visibility       = "public"
}

resource "openstack_compute_flavor_v2" "tiny" {
  name  = "m1.tiny"
  ram   = 512
  vcpus = 1
  disk  = 1
}