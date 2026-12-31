resource "yandex_kubernetes_cluster" "k8s" {
  name                    = var.k8s_cluster_name
  description             = "Regional Managed Kubernetes cluster"
  network_id              = yandex_vpc_network.vpc.id
  cluster_ipv4_ranges     = [var.k8s_cluster_ipv4_range]
  service_ipv4_range      = var.k8s_service_ipv4_range
  service_account_id      = yandex_iam_service_account.k8s_sa.id
  node_service_account_id = yandex_iam_service_account.k8s_sa.id
  release_channel         = var.k8s_release_channel
  network_policy_provider = "CALICO"

  master {
    version   = var.k8s_version
    public_ip = true

    regional {
      region = var.region

      dynamic "location" {
        for_each = yandex_vpc_subnet.public
        content {
          zone      = location.value.zone
          subnet_id = location.value.id
        }
      }
    }
  }

  kms_provider {
    key_id = yandex_kms_symmetric_key.k8s_key.id
  }

  depends_on = [
    yandex_resourcemanager_folder_iam_member.k8s_clusters_agent,
    yandex_resourcemanager_folder_iam_member.k8s_vpc_public_admin,
    yandex_resourcemanager_folder_iam_member.k8s_lb_admin,
    yandex_resourcemanager_folder_iam_member.k8s_images_puller,
    yandex_kms_symmetric_key_iam_member.k8s_sa_kms
  ]
}

resource "yandex_kubernetes_node_group" "workers" {
  cluster_id = yandex_kubernetes_cluster.k8s.id
  name       = var.k8s_node_group_name
  version    = var.k8s_version

  instance_template {
    platform_id = var.k8s_node_platform_id

    resources {
      cores         = var.k8s_node_cores
      core_fraction = var.k8s_node_core_fraction
      memory        = var.k8s_node_memory
    }

    boot_disk {
      type = var.k8s_node_disk_type
      size = var.k8s_node_disk_size
    }

    network_interface {
      nat        = true
      subnet_ids = [yandex_vpc_subnet.public[var.k8s_node_subnet_key].id]
    }

    scheduling_policy {
      preemptible = var.k8s_node_preemptible
    }

    container_runtime {
      type = "containerd"
    }

    metadata = {
      ssh-keys = "ubuntu:${file(pathexpand(var.ssh_public_key_path))}"
    }
  }

  scale_policy {
    auto_scale {
      min     = var.k8s_node_min
      initial = var.k8s_node_initial
      max     = var.k8s_node_max
    }
  }

  allocation_policy {
    location {
      zone = var.public_subnets[var.k8s_node_subnet_key].zone
    }
  }

  maintenance_policy {
    auto_upgrade = true
    auto_repair  = true
  }
}