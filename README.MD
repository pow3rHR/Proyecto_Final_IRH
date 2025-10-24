# Proyecto Final: Continuidad del Negocio con Recuperación ante Desastres (DR) Híbrida

Solución híbrida de **Continuidad del Negocio** y **Recuperación ante Desastres (DR)** para el portal `noticias.local`.  
El sitio primario se ejecuta **on-premise** con Docker Compose (NGINX, Flask, PostgreSQL) y el sitio de recuperación (DR) se **simula localmente** con **Terraform** (Docker Provider).  
La **conmutación por error** (failover) se automatiza con **Ansible** y la conectividad entre “sitios” se cifra con **IPsec/strongSwan**.

---

## ✨ Objetivos

- Reducir el **RTO** a minutos mediante failover automatizado.
- Mantener la **integridad de datos** con replicación de PostgreSQL.
- Asegurar la conectividad **site-to-site** con **IPsec (ESP)**.
- Proveer IaC reproducible (Terraform) y automatización (Ansible).

---

## 🧰 Tecnologías

- **Docker & Docker Compose**
- **Terraform** (provider `kreuzwerker/docker`)
- **Ansible**
- **strongSwan (IPsec)**
- **NGINX** (TLS 1.3)
- **PostgreSQL** (streaming/logical replication)
- **Debian 13**

---

## 📁 Estructura del repositorio

```text
proyecto_final_dr_hibrida/
├── app/                  # Código Flask (app.py, Dockerfile, requirements.txt)
├── nginx.local/          # Config NGINX (default.conf)
├── certs/                # Certificados TLS (server.crt, server.key)
├── gateway-img/          # Dockerfile/recursos para gateways IPsec
├── site.local/           # Config strongSwan del sitio local
├── site.cloud/           # Config strongSwan del “sitio cloud”
├── docker-compose.yml    # Despliegue on-prem
├── main.tf               # Terraform (recursos DR simulados)
├── deploy.yml            # Playbook Ansible (failover)
├── cleanup_cloud.sh      # Limpieza de recursos DR
├── terraform.tfvars.example # Ejemplo de variables para Terraform
└── README.md             # Este documento
```
## ⚙️ Requisitos previos

Sistema base recomendado: Debian 13 (o equivalente).

sudo apt update
sudo apt install -y docker.io docker-compose-plugin terraform ansible strongswan curl jq
# Permisos de Docker para tu usuario (relogin requerido)
sudo usermod -aG docker "$USER"
newgrp docker

# DNS local / hosts
Añade noticias.local a tu /etc/hosts apuntando a la IP correspondiente (primario o DR según la prueba):
echo "127.0.0.1 noticias.local" | sudo tee -a /etc/hosts

# Certificados TLS
Coloca tus llaves en certs/server.crt y certs/server.key.
Para pruebas, puedes generar una CA propia y firmar un cert autofirmado.

### 🔒 Seguridad / Variables sensibles

# ⚠️ Importante: No incluyas secretos en este repositorio (claves privadas, contraseñas, tokens).

Terraform: Usa un archivo terraform.tfvars (que no se debe subir al repositorio).
Se incluye terraform.tfvars.example como plantilla.

Ejemplo (terraform.tfvars.example):
db_user     = "appuser"
db_password = "supersecreto"
db_name     = "appdb"

Copia el archivo y modifícalo localmente:

cp terraform.tfvars.example terraform.tfvars

# Docker Compose: Variables sensibles (usuario/clave DB) deben extraerse a un archivo .env y referenciarse en docker-compose.yml.
Ejemplo (.env.example → .env):

POSTGRES_USER=appuser
POSTGRES_PASSWORD=supersecreto
POSTGRES_DB=appdb

# Ansible: Variables sensibles deben manejarse en group_vars/ o mediante ansible-vault.
Ejemplo:
db_password: !vault |
  $ANSIBLE_VAULT;1.1;AES256...

## 🚀 Puesta en marcha
# 1) Desplegar el sitio primario (on-prem)

docker compose up -d
docker compose ps
curl -k https://noticias.local/health

Deberías ver {"status":"ok"}.

# 2) Verificar gateways e IPsec
docker exec -it gateway ipsec status
sudo tcpdump -nni any proto 50

# 3) Levantar el DR simulado con Terraform
terraform init
terraform apply -auto-approve
terraform output

# 4) Ejecutar failover automatizado con Ansible
ansible-playbook deploy.yml

# 5) Simular caída y conmutación

docker stop nginx
ansible-playbook deploy.yml

## 📝 Licencia

Este proyecto se distribuye bajo la licencia MIT. Consulta el archivo LICENSE para más detalles.

## 🙌 Créditos

Autor: Diego Herrera

Universidad de El Salvador — Facultad de Ingeniería y Arquitectura — Escuela de Posgrado