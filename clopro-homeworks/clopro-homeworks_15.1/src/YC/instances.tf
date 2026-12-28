data "yandex_compute_image" "ubuntu" {
  family = var.vm_image_family
}

resource "yandex_compute_instance" "nat_instance" {
  name        = "nat-instance"
  hostname    = "nat-instance"
  platform_id = "standard-v3"
  zone        = var.default_zone

  resources {
    cores         = var.vms_resources.nat.cores
    memory        = var.vms_resources.nat.memory
    core_fraction = var.vms_resources.nat.core_fraction
  }

  boot_disk {
    initialize_params {
      image_id = var.nat_instance_image_id
      size     = var.vms_resources.nat.hdd_size
      type     = var.vms_resources.nat.hdd_type
    }
  }

  scheduling_policy {
    preemptible = true
  }

  network_interface {
    subnet_id  = yandex_vpc_subnet.public.id
    ip_address = var.nat_instance_ip
    nat        = true
  }

  metadata = {
    serial-port-enable = 1
    ssh-keys           = "ubuntu:${file(pathexpand(var.ssh_public_key_path))}"
  }
}

# Публичная тестовая ВМ
resource "yandex_compute_instance" "public_vm" {
  name        = "public-vm"
  hostname    = "public-vm"
  platform_id = "standard-v3"
  zone        = var.default_zone

  resources {
    cores         = var.vms_resources.public_vm.cores
    memory        = var.vms_resources.public_vm.memory
    core_fraction = var.vms_resources.public_vm.core_fraction
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.image_id
      size     = var.vms_resources.public_vm.hdd_size
      type     = var.vms_resources.public_vm.hdd_type
    }
  }

  scheduling_policy {
    preemptible = true
  }

  network_interface {
    subnet_id = yandex_vpc_subnet.public.id
    nat       = true
  }

  metadata = {
    serial-port-enable = 1
    ssh-keys           = "ubuntu:${file(pathexpand(var.ssh_public_key_path))}"
  }
}

# Приватная тестовая ВМ
resource "yandex_compute_instance" "private_vm" {
  name        = "private-vm"
  hostname    = "private-vm"
  platform_id = "standard-v3"
  zone        = var.default_zone

  resources {
    cores         = var.vms_resources.private_vm.cores
    memory        = var.vms_resources.private_vm.memory
    core_fraction = var.vms_resources.private_vm.core_fraction
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.image_id
      size     = var.vms_resources.private_vm.hdd_size
      type     = var.vms_resources.private_vm.hdd_type
    }
  }

  scheduling_policy {
    preemptible = true
  }

  network_interface {
    subnet_id = yandex_vpc_subnet.private.id
    nat       = false
  }

  metadata = {
    serial-port-enable = 1
    ssh-keys           = "ubuntu:${file(pathexpand(var.ssh_public_key_path))}"
  }
}