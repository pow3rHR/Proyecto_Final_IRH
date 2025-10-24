terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {
  host = "unix:///var/run/docker.sock"
}

########################
# Redes "cloud" (omitimos creación, solo se usan)
########################

# resource "docker_network" "app_net_internal_cloud" {
#   name   = "app_net_internal_cloud"
#   driver = "bridge"
#   internal = true
#   ipam_config {
#     subnet = "172.16.20.0/24"
#   }
# }

# resource "docker_network" "lan_net_cloud" {
#   name   = "lan_net_cloud"
#   driver = "bridge"
#   ipam_config {
#     subnet = "192.168.20.0/24"
#   }
# }

########################
# Contenedor DB (PostgreSQL)
########################

resource "docker_image" "postgres" {
  name = "postgres:16-alpine"
}

resource "docker_volume" "pgdata" {
  name = "pgdata_cloud"
}

resource "docker_container" "db_cloud" {
  name     = "db_cloud"
  image    = docker_image.postgres.name
  hostname = "db_cloud"

  env = [
    "POSTGRES_USER=appuser",
    "POSTGRES_PASSWORD=supersecreto",
    "POSTGRES_DB=appdb"
  ]

  volumes {
    volume_name    = docker_volume.pgdata.name
    container_path = "/var/lib/postgresql/data"
  }

  networks_advanced {
    name = "app_net_internal_cloud"   # red existente
  }

  healthcheck {
    test     = ["CMD-SHELL", "pg_isready -U appuser -d appdb"]
    interval = "10s"
    timeout  = "5s"
    retries  = 5
  }
}

########################
# Contenedor APP (Flask/Python)
########################

resource "docker_image" "app" {
  name = "app:latest"

  build {
    context    = "${path.module}/app"
    dockerfile = "${path.module}/app/Dockerfile"
    tag        = ["app:latest"]
  }
}

resource "docker_container" "app_cloud" {
  name     = "app_cloud"
  image    = docker_image.app.name
  hostname = "app_cloud"

  env = [
    "DB_HOST=db_cloud",
    "DB_USER=appuser",
    "DB_PASSWORD=supersecreto",
    "DB_NAME=appdb"
  ]

  depends_on = [docker_container.db_cloud]

  networks_advanced {
    name = "app_net_internal_cloud"   # red existente
  }

  healthcheck {
    test     = ["CMD", "curl", "-f", "http://localhost:8080/health"]
    interval = "10s"
    timeout  = "5s"
    retries  = 5
  }
}

########################
# Contenedor NGINX (Reverse Proxy)
########################

resource "docker_image" "nginx" {
  name = "nginx:1.27-alpine"
}

resource "docker_container" "nginx_cloud" {
  name     = "nginx_cloud"
  image    = docker_image.nginx.name
  hostname = "nginx_cloud"

  depends_on = [docker_container.app_cloud]

  ports {
    internal = 443
    external = 443
  }

  volumes {
    host_path      = "./nginx.local/default.conf"
    container_path = "/etc/nginx/conf.d/default.conf"
    read_only      = true
  }

  volumes {
    host_path      = "./certs/server.crt"
    container_path = "/etc/ssl/certs/server.crt"
    read_only      = true
  }

  volumes {
    host_path      = "./certs/server.key"
    container_path = "/etc/ssl/private/server.key"
    read_only      = true
  }

  networks_advanced {
    name = "app_net_internal_cloud"   # red existente
  }

  # NGINX esperará a que la app esté healthy
  #depends_on = [docker_container.app_cloud]
}

########################
# Contenedor CLIENT
########################

resource "docker_image" "debian_client" {
  name = "debian:stable-slim"
}

resource "docker_container" "client_cloud" {
  name       = "client_cloud"
  image      = docker_image.debian_client.name
  hostname   = "client_cloud"
  privileged = true

capabilities {
  add = ["NET_ADMIN"]
}
  command = "sleep infinity"
  tty     = true

  networks_advanced {
    name         = "lan_net_cloud"    # se agrega a la LAN cloud
    ipv4_address = "192.168.20.10"    # opcional, IP fija
  }
}

########################
# Outputs
########################

output "nginx_cloud_ip" {
  value = docker_container.nginx_cloud.network_data[0].ip_address
}

output "app_cloud_ip" {
  value = docker_container.app_cloud.network_data[0].ip_address
}

output "db_cloud_ip" {
  value = docker_container.db_cloud.network_data[0].ip_address
}

output "client_cloud_ip" {
  value = docker_container.client_cloud.network_data[0].ip_address
}
