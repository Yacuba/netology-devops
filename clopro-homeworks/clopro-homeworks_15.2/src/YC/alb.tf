resource "yandex_alb_backend_group" "lamp_bg" {
  count = var.enable_alb ? 1 : 0
  name  = "lamp-backend-group"

  http_backend {
    name             = "lamp-http-backend"
    weight           = 1
    port             = 80
    target_group_ids = [yandex_compute_instance_group.lamp_group.application_load_balancer[0].target_group_id]

    load_balancing_config {
      panic_threshold = 50
    }

    healthcheck {
      timeout             = "5s"
      interval            = "10s"
      healthcheck_port    = 80
      healthy_threshold   = 2
      unhealthy_threshold = 2

      http_healthcheck {
        path = "/"
      }
    }
  }
}

resource "yandex_alb_http_router" "lamp_router" {
  count = var.enable_alb ? 1 : 0
  name  = "lamp-http-router"
}

resource "yandex_alb_virtual_host" "lamp_vhost" {
  count          = var.enable_alb ? 1 : 0
  name           = "lamp-virtual-host"
  http_router_id = yandex_alb_http_router.lamp_router[0].id

  route {
    name = "root-route"
    http_route {
      http_match {
        path {
          prefix = "/"
        }
      }
      http_route_action {
        backend_group_id = yandex_alb_backend_group.lamp_bg[0].id
        timeout          = "10s"
      }
    }
  }
}

resource "yandex_alb_load_balancer" "lamp_alb" {
  count      = var.enable_alb ? 1 : 0
  name       = "lamp-application-lb"
  network_id = yandex_vpc_network.vpc.id

  allocation_policy {
    location {
      zone_id   = var.default_zone
      subnet_id = yandex_vpc_subnet.public.id
    }
  }

  listener {
    name = "http-listener"
    endpoint {
      address {
        external_ipv4_address {}
      }
      ports = [80]
    }
    http {
      handler {
        http_router_id = yandex_alb_http_router.lamp_router[0].id
      }
    }
  }
}