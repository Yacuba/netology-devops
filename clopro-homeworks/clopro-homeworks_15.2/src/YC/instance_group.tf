resource "yandex_compute_instance_group" "lamp_group" {
  name                         = "lamp-instance-group"
  folder_id                    = var.folder_id
  service_account_id           = yandex_iam_service_account.ig_sa.id
  deletion_protection          = false
  max_checking_health_duration = 120

  instance_template {
    platform_id = var.ig_vm_resources.platform_id

    resources {
      cores         = var.ig_vm_resources.cores
      memory        = var.ig_vm_resources.memory
      core_fraction = var.ig_vm_resources.core_fraction
    }

    boot_disk {
      mode = "READ_WRITE"
      initialize_params {
        image_id = var.lamp_image_id
        size     = var.ig_vm_resources.hdd_size
        type     = var.ig_vm_resources.hdd_type
      }
    }

    network_interface {
      network_id = yandex_vpc_network.vpc.id
      subnet_ids = [yandex_vpc_subnet.public.id]
      nat        = true
    }

    scheduling_policy {
      preemptible = true
    }

    metadata = {
      ssh-keys  = "ubuntu:${file(pathexpand(var.ssh_public_key_path))}"
      user-data = <<-EOF
        #!/bin/bash
        HOST=$(hostname)
        cat <<HTML > /var/www/html/index.html
        <!DOCTYPE html>
        <html lang="ru">
        <head>
          <meta charset="UTF-8">
          <title>Netology LAMP Cluster</title>
        </head>
        <body>
          <h1>Hello from $HOST</h1>
          <p><img src="https://storage.yandexcloud.net/${yandex_storage_bucket.images.bucket}/${yandex_storage_object.picture.key}" alt="Image from Object Storage" style="max-width:600px;"></p>
        </body>
        </html>
        HTML
        systemctl restart apache2 || true
      EOF
    }
  }

  scale_policy {
    fixed_scale {
      size = var.ig_size
    }
  }

  allocation_policy {
    zones = [var.default_zone]
  }

  deploy_policy {
    max_unavailable = 1
    max_creating    = 3
    max_expansion   = 0
    max_deleting    = 1
  }

  health_check {
    interval            = 10
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
    http_options {
      port = 80
      path = "/"
    }
  }

  dynamic "load_balancer" {
    for_each = var.enable_alb ? [] : [1]
    content {
      target_group_name        = "lamp-target-group"
      target_group_description = "Target group for LAMP instance group"
    }
  }

  dynamic "application_load_balancer" {
    for_each = var.enable_alb ? [1] : []
    content {
      target_group_name        = "lamp-alb-target-group"
      target_group_description = "ALB target group for LAMP instance group"
    }
  }

  depends_on = [
    yandex_resourcemanager_folder_iam_member.ig_compute_editor,
    yandex_resourcemanager_folder_iam_member.ig_lb_editor,
    yandex_resourcemanager_folder_iam_member.ig_alb_editor,
    yandex_resourcemanager_folder_iam_member.ig_vpc_public_admin,
    yandex_storage_object.picture
  ]
}