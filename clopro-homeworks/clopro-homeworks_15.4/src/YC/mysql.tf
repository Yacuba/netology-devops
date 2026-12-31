resource "yandex_mdb_mysql_cluster" "mysql" {
  name                = var.mysql_cluster_name
  environment         = var.mysql_environment
  network_id          = yandex_vpc_network.vpc.id
  version             = var.mysql_version
  security_group_ids  = [yandex_vpc_security_group.mysql_sg.id]
  deletion_protection = var.mysql_deletion_protection

  resources {
    resource_preset_id = var.mysql_resource_preset_id
    disk_type_id       = var.mysql_disk_type
    disk_size          = var.mysql_disk_size
  }

  maintenance_window {
    type = "ANYTIME"
  }

  backup_window_start {
    hours   = var.mysql_backup_hour
    minutes = var.mysql_backup_minute
  }

  mysql_config = {
    default_authentication_plugin = var.mysql_auth_plugin
  }

  dynamic "host" {
    for_each = yandex_vpc_subnet.private
    content {
      zone             = host.value.zone
      subnet_id        = host.value.id
      assign_public_ip = false
    }
  }
}

resource "yandex_mdb_mysql_database" "netology_db" {
  cluster_id = yandex_mdb_mysql_cluster.mysql.id
  name       = var.mysql_db_name
}

resource "yandex_mdb_mysql_user" "app_user" {
  cluster_id = yandex_mdb_mysql_cluster.mysql.id
  name       = var.mysql_user
  password   = var.mysql_password

  permission {
    database_name = yandex_mdb_mysql_database.netology_db.name
    roles         = ["ALL"]
  }
}