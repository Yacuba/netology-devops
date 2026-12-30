output "kms_key_id" {
  description = "ID of KMS symmetric key used for bucket encryption"
  value       = yandex_kms_symmetric_key.bucket_key.id
}

output "image_public_url" {
  description = "Public URL of uploaded image in Object Storage"
  value       = "https://storage.yandexcloud.net/${yandex_storage_bucket.images.bucket}/${yandex_storage_object.picture.key}"
}

output "nlb_external_ip" {
  description = "External IP address of Network Load Balancer"
  value       = var.enable_alb ? null : one([for s in one(yandex_lb_network_load_balancer.lamp_nlb[0].listener).external_address_spec : s.address])
}

output "alb_external_ip" {
  description = "External IP address of Application Load Balancer"
  value       = var.enable_alb ? yandex_alb_load_balancer.lamp_alb[0].listener[0].endpoint[0].address[0].external_ipv4_address[0].address : null
}

output "instance_group_vms" {
  description = "VMs created by Instance Group"
  value = [
    for i in yandex_compute_instance_group.lamp_group.instances : {
      name        = i.name
      internal_ip = i.network_interface[0].ip_address
      external_ip = i.network_interface[0].nat_ip_address
      status      = i.status
    }
  ]
}