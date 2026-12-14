# 05 — Cargas de Trabajo y Enrutamiento Perimetral Edge

[Volver al Índice General](00-indice-general.md) | [Anterior: Entorno Local para Equipos](04-entorno-local-desarrolladores.md) | [Siguiente: Seguridad y Políticas](06-seguridad-y-politica-de-secretos.md)

---

## 1. Modelo de Cargas de Trabajo con Docker Compose

Todas las aplicaciones, APIs y servicios se ejecutan de manera aislada utilizando **Docker Compose**.
* No se exponen puertos directamente al host salvo los puertos web universales `80` (HTTP) y `443` (HTTPS) que pertenecen a Traefik.
* Todos los contenedores de aplicación se conectan a una red puente externa predefinida llamada `web_gateway`.

```mermaid
flowchart TD
    Internet["Internet (Trafico 80 / 443)"] --> CloudFW["Cloud Firewall (AWS SG / GCP / OCI) + UFW"]
    CloudFW --> Traefik["Traefik v3 Reverse Proxy (:80 / :443)"]
    Traefik -.->|"Solo lectura (tcp:2375)"| SocketProxy["docker-socket-proxy (red interna)"]
    SocketProxy -.->|"/var/run/docker.sock:ro"| DockerDaemon["Docker Engine"]

    subgraph "Red Docker Externa: web_gateway"
        Traefik -->|Host: api.empresa.com| AppWork["Contenedor: work_api_prod (:80)"]
        Traefik -->|Host: app.personal.dev| AppPers["Contenedor: personal_example_app (:80)"]
    end
```

---

## 2. Arquitectura del Proxy Perimetral Traefik v3

Traefik actúa como el **Ingress Controller** de la máquina. En lugar de montar directamente `/var/run/docker.sock` en el contenedor expuesto a Internet, consulta la API de Docker de solo lectura a través de `tecnativa/docker-socket-proxy` sobre una red bridge aislada (`socket_proxy_net` con `internal: true`).

### Características Implementadas:
1. **Redirección Forzada a HTTPS:** Todo tráfico recibido en el puerto 80 es redirigido con código HTTP 301 hacia el puerto seguro 443.
2. **Generación y Renovación de TLS (Let's Encrypt):** Traefik solicita automáticamente certificados criptográficos SSL a Let's Encrypt y los almacena en el archivo seguro `/acme.json` (con permisos `0600`).
3. **Aislamiento por Defecto:** Traefik tiene la directiva `exposedByDefault: false`. Un contenedor **nunca será expuesto a Internet** a menos que declare explícitamente la etiqueta `traefik.enable=true`.
4. **Mínimo Privilegio en Socket Docker:** `socket-proxy` deshabilita operaciones de escritura (`POST=0`, `AUTH=0`, `SECRETS=0`) y restringe el acceso a consulta de contenedores, redes y eventos.

---

## 3. Catálogo de Etiquetas de Enrutamiento (Docker Labels)

Para exponer cualquier contenedor a través de Traefik de forma segura, se declaran las siguientes etiquetas en el archivo `docker-compose.yaml` del servicio:

| Etiqueta Docker | Función Técnica | Ejemplo de Configuración |
|---|---|---|
| `traefik.enable` | Habilita el enrutamiento para el servicio | `"true"` |
| `traefik.http.routers.<name>.rule` | Regla de coincidencia de dominio (Host) | `"Host(\`api.empresa.com\`)"` |
| `traefik.http.routers.<name>.entrypoints` | Punto de entrada permitido | `"websecure"` |
| `traefik.http.routers.<name>.tls` | Activa cifrado TLS/SSL | `"true"` |
| `traefik.http.routers.<name>.tls.certresolver` | Asigna el emisor de certificados | `"letsencrypt"` |
| `traefik.http.services.<name>.loadbalancer.server.port` | Puerto interno en el que escucha el contenedor | `"80"` o `"3000"` |

---

## 4. Estructura de Cargas de Trabajo

```text
workloads/
├── entrepreneurship/
│   └── apps/                          # Cargas Docker del emprendimiento (detras de Nginx Edge)
│       ├── postgres/                  # PostgreSQL 18 en red interna entrepreneurship_internal
│       │   ├── docker-compose.yaml
│       │   └── .env.example
│       └── api-dotnet/                # Plantilla backend .NET en web_gateway + entrepreneurship_internal
│           ├── docker-compose.yaml
│           └── .env.example
│
├── personal/
│   └── apps/                          # Proyectos propios aislados (uno por subcarpeta)
│       └── example-app/
│           └── docker-compose.yaml    # Plantilla desplegable con deploy-apps.yaml
│
└── work/
    ├── staging/                       # Cargas de pre-produccion
    │   └── docker-compose.yaml
    ├── prod/                          # Cargas de produccion corporativa
    │   └── docker-compose.yaml
    └── local/                         # Pila local (Postgres 18, Valkey 9.0, RabbitMQ 4, RustFS, Mailpit)
        ├── docker-compose.local.yml
        ├── .env.example
        └── Makefile
```

> [!NOTE]
> **Fuente única de verdad del proxy perimetral:** La definición de Traefik y `docker-socket-proxy` reside exclusivamente en [`ansible/roles/traefik_bootstrap/templates/`](../ansible/roles/traefik_bootstrap/templates/) y se despliega en `/opt/traefik` sobre el grupo `edge_servers` mediante `site.yaml`, evitando duplicidad de manifiestos en `workloads/`.

---

## 5. Procedimiento Operativo de Despliegue en Servidor

### Paso 1: Proxy Perimetral (Traefik)
El rol `traefik_bootstrap` de Ansible despliega automáticamente `/opt/traefik` (con `socket-proxy`, `traefik.yml` y `acme.json` en `0600`) en todos los nodos del grupo `edge_servers`. Para operación o reinicio manual directo en el servidor:
```bash
cd /opt/traefik
docker compose up -d
```

### Paso 2: Desplegar o Actualizar una Aplicación (Multi-Proyecto)
Cada aplicación vive en su propia subcarpeta con su `docker-compose.yaml` (con endurecimiento por contenedor: `no-new-privileges:true`, `cap_drop: [ALL]`, límites de memoria y `pids` bajo `deploy.resources.limits`, `read_only: true` en servicios sin estado y red `internal: true` en bases de datos como PostgreSQL) y se despliega mediante Ansible (`deploy-apps.yaml`, que además aplica `0750` al directorio destino y fuerza `0600` sobre cualquier `.env` presente):
```bash
cd ansible
ansible-playbook -i inventories/personal/prod/hosts.yaml playbooks/deploy-apps.yaml \
  -e workload_name=<mi-proyecto> \
  -e workload_src=../workloads/personal/apps/<mi-proyecto>
```
Traefik detecta la nueva instancia inmediatamente sin necesidad de recargar la configuración ni reiniciar el proxy perimetral.

---

## 6. Alternativa Perimetral Nginx Edge (`nginx_edge_servers`)

En entornos como `entrepreneurship` donde conviven **páginas estáticas SPA (Angular/React)** con **aplicaciones fullstack en Docker (`.NET` + PostgreSQL)** sin duplicar servidores web:
- Los sitios estáticos se declaran en `nginx_edge_static_sites` dentro de `group_vars/all.yaml` y sus compilados (`dist/`) se sincronizan por `rsync` hacia `/opt/www/<root_subdir>/` con el usuario definido en `nginx_edge_deploy_user` (ej. `admin`).
- Los backends Docker se declaran en `nginx_edge_proxy_sites` apuntando al nombre de contenedor sobre la red externa `web_gateway` (ej. `http://entrepreneurship_api_dotnet:8080`) y se despliegan con `deploy-apps.yaml`.
- Incluye cabeceras de seguridad centralizadas en `/opt/nginx-edge/snippets/security-headers.conf` (incluidas también en bloques `location` con `add_header`), timeouts anti-Slowloris, rate limiting y límite de conexiones por IP, cierre `444` para hosts desconocidos en puertos `80` y `443`, y soporte opcional para **Cloudflare Authenticated Origin Pulls (mTLS)** activando `nginx_edge_cloudflare_mtls: true`.
- Para aplicar nuevos sitios o proxies sin reiniciar el servidor ni tocar otros roles:
  ```bash
  cd ansible
  ansible-playbook -i inventories/entrepreneurship/prod/hosts.yaml playbooks/site.yaml --tags nginx
  ```
