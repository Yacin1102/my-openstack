resource "openstack_compute_instance_v2" "irs" {
  name       = "IRS-instance"
  image_id   = openstack_images_image_v2.cirros.id
  flavor_id  = openstack_compute_flavor_v2.tiny.id
  network {
    uuid = openstack_networking_network_v2.private.id
  }
  depends_on = [openstack_networking_router_interface_v2.router1_private]
}

output "irs_instance_ip" {
  value = openstack_compute_instance_v2.irs.access_ip_v4
}