output "nat_instance_ip" {
  description = "NAT instance IPs"
  value = {
    internal_ip = yandex_compute_instance.nat_instance.network_interface[0].ip_address
    external_ip = yandex_compute_instance.nat_instance.network_interface[0].nat_ip_address
  }
}

output "public_vm_ip" {
  description = "Public VM IPs"
  value = {
    internal_ip = yandex_compute_instance.public_vm.network_interface[0].ip_address
    external_ip = yandex_compute_instance.public_vm.network_interface[0].nat_ip_address
  }
}

output "private_vm_ip" {
  description = "Private VM IPs"
  value = {
    internal_ip = yandex_compute_instance.private_vm.network_interface[0].ip_address
  }
}