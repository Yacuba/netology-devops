resource "yandex_vpc_network" "vpc" {
  name = var.vpc_name
}

resource "yandex_vpc_subnet" "public" {
  for_each       = var.public_subnets
  name           = each.key
  zone           = each.value.zone
  network_id     = yandex_vpc_network.vpc.id
  v4_cidr_blocks = [each.value.cidr]
}

resource "yandex_vpc_subnet" "private" {
  for_each       = var.private_subnets
  name           = each.key
  zone           = each.value.zone
  network_id     = yandex_vpc_network.vpc.id
  v4_cidr_blocks = [each.value.cidr]
}

resource "yandex_vpc_security_group" "mysql_sg" {
  name        = "mysql-private-sg"
  description = "Allow MySQL access only from public subnets and K8s pods"
  network_id  = yandex_vpc_network.vpc.id

  ingress {
    protocol       = "TCP"
    description    = "MySQL from public subnets and K8s pod CIDR"
    port           = 3306
    v4_cidr_blocks = concat([for s in values(var.public_subnets) : s.cidr], [var.k8s_cluster_ipv4_range])
  }

  egress {
    protocol       = "ANY"
    description    = "Allow all outbound traffic"
    from_port      = 0
    to_port        = 65535
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}