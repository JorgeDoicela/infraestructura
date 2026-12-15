# 02 — Workloads en Servidores y Proxies Perimetrales Edge

[Volver al Índice General](../00-indice-general.md) | [Anterior: Entorno Local](01-entorno-local-desarrolladores.md) | [Siguiente: Política de Secretos](../05-seguridad-y-politicas/01-politica-de-secretos-y-vault.md)

---

## 1. Modelo de Cargas de Trabajo con Docker Compose

Todas las aplicaciones y bases de datos en servidor se ejecutan de forma aislada mediante **Docker Compose**:
* No se exponen puertos de aplicación al host; los únicos puertos públicos en el servidor son `80/tcp` y `443/tcp` administrados por el proxy perimetral (`traefik_bootstrap` o `nginx_edge`).
* Los servicios HTTP se conectan a la red puente externa `web_gateway`.
* Las bases de datos se conectan únicamente a redes internas con `internal: true` (ej. `entrepreneurship_internal` para PostgreSQL), bloqueando cualquier salida a Internet.
* Todos los contenedores declaran endurecimiento por servicio: `no-new-privileges:true`, `cap_drop: [ALL]`, límites de memoria y `pids` bajo `deploy.resources.limits`, y `read_only: true` con `tmpfs` acotados en servicios sin estado.

```mermaid
flowchart TD
    Internet["Internet (80 / 443)"] --> CloudFW["Cloud Firewall (AWS SG / Lightsail / GCP / OCI) + UFW"]
    CloudFW --> Edge["Proxy Perimetral (Traefik v3 o Nginx Edge)"]

    subgraph "Red Docker Externa: web_gateway"
        Edge -->|Host: api.doicela.dev| ApiDotnet["entrepreneurship_api_dotnet (:8080)"]
        Edge -->|Host: api.empresa.com| AppWork["work_api_prod (:80)"]
        Edge -->|Host: app.personal.dev| AppPers["personal_example_app (:80)"]
    end

    subgraph "Red Interna Aislada (internal: true)"
        ApiDotnet -->|TCP 5432| Postgres["entrepreneurship_postgres"]
    end
```

---

## 2. Proxy Perimetral Traefik v3 (`edge_servers`)

Desplegado por [`ansible/roles/traefik_bootstrap/`](../../ansible/roles/traefik_bootstrap/) en `/opt/traefik`:
1. **Aislamiento del Socket Docker:** Traefik no monta `/var/run/docker.sock`; consulta la API en solo lectura vía `tecnativa/docker-socket-proxy` sobre la red interna `socket_proxy_net` (`POST=0`, `AUTH=0`, `SECRETS=0`).
2. **TLS Automático y Exposición Explícita:** Redirige `80 -> 443`, emite certificados Let's Encrypt en `/acme.json` (`0600`) y usa `exposedByDefault: false` (solo enruta contenedores con `traefik.enable=true`).
3. **Timeouts y Contenedor Endurecido:** Configura `respondingTimeouts`, `ping: {}` con `healthcheck`, `read_only: true`, `cap_drop: [ALL]` y límites de memoria/`pids`.

### Etiquetas Docker Requeridas para Traefik

| Etiqueta Docker | Función Técnica | Ejemplo |
|---|---|---|
| `traefik.enable` | Habilita el enrutamiento para el servicio | `"true"` |
| `traefik.http.routers.<name>.rule` | Regla de coincidencia de dominio | `"Host(\`api.empresa.com\`)"` |
| `traefik.http.routers.<name>.entrypoints` | Punto de entrada permitido | `"websecure"` |
| `traefik.http.routers.<name>.tls` | Activa TLS/SSL | `"true"` |
| `traefik.http.routers.<name>.tls.certresolver` | Emisor ACME asignado | `"letsencrypt"` |
| `traefik.http.services.<name>.loadbalancer.server.port` | Puerto interno del contenedor | `"80"` o `"8080"` |

---

## 3. Proxy Perimetral Nginx Edge (`nginx_edge_servers`)

Desplegado por [`ansible/roles/nginx_edge/`](../../ansible/roles/nginx_edge/) en `/opt/nginx-edge`, diseñado para entornos como `entrepreneurship` que combinan **SPAs estáticas (Angular/React)** con **backends Docker (`.NET` + PostgreSQL)**:
* **Sitios estáticos (`nginx_edge_static_sites`):** compilados en CI y sincronizados por `rsync` en `/opt/www/<root_subdir>/` con el usuario `nginx_edge_deploy_user`. `index.html` usa `no-cache, no-store, must-revalidate` y los assets con hash usan `public, max-age=2592000, immutable` (una única cabecera `Cache-Control`).
* **Backends Docker (`nginx_edge_proxy_sites`):** enrutados hacia contenedores en `web_gateway` mediante `resolver 127.0.0.11`.
* **Seguridad HTTP y mTLS:**
  * Cabeceras centralizadas en `/opt/nginx-edge/snippets/security-headers.conf`, incluidas en `server` y en cada `location` con `add_header`.
  * Cierre inmediato `444` en puertos `80` y `443` para IPs directas o hosts no declarados.
  * Timeouts anti-Slowloris, `ssl_session_tickets off`, rate limiting y límite de conexiones por IP.
  * Soporte opcional para **Cloudflare Authenticated Origin Pulls (mTLS)** activando `nginx_edge_cloudflare_mtls: true` (rechaza con `444` cualquier conexión a `:443` sin certificado cliente de Cloudflare).

---

## 4. Estructura de [`workloads/`](../../workloads/) y Despliegue

```text
workloads/
├── entrepreneurship/apps/
│   ├── postgres/                      # PostgreSQL 18 en red internal: true
│   └── api-dotnet/                    # Backend .NET en web_gateway + entrepreneurship_internal
├── personal/apps/
│   └── example-app/                   # Plantilla desplegable detras de Traefik
└── work/
    ├── staging/                       # Stack staging detras de Traefik
    ├── prod/                          # Stack produccion detras de Traefik
    └── local/                         # Pila local para desarrolladores
```

El despliegue en servidor se ejecuta siempre con [`ansible/playbooks/deploy-apps.yaml`](../../ansible/playbooks/deploy-apps.yaml), que asegura permisos `0750` en `/opt/workloads/<app>` y fuerza `0600` sobre el archivo `.env` antes de levantar los contenedores:

```bash
cd ansible
ansible-playbook -i inventories/entrepreneurship/prod/hosts.yaml playbooks/deploy-apps.yaml \
  -e workload_name=api-dotnet \
  -e workload_src=../workloads/entrepreneurship/apps/api-dotnet
```
