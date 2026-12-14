# 03 — Gestión de Configuración y Hardening con Ansible

[Volver al Índice General](00-indice-general.md) | [Anterior: Aprovisionamiento con OpenTofu](02-aprovisionamiento-tofu.md) | [Siguiente: Entorno Local para Equipos](04-entorno-local-desarrolladores.md)

---

## 1. Filosofía Operativa de Ansible

Ansible opera como el motor de configuración del sistema operativo bajo una arquitectura estrictamente **agentless**:
* No requiere la instalación de agentes ni demonios residentes en el servidor de destino que consuman memoria RAM.
* La comunicación se realiza exclusivamente a través de **SSH seguro** sobre el puerto configurado (puerto 22 por defecto).
* Todas las tareas implementadas son **idempotentes**: ejecutar el playbook una o cien veces produce con exactitud el mismo estado final en el servidor.

---

## 2. Optimización de Conexión SSH (`ansible.cfg`)

Para acelerar las ejecuciones y evitar latencias por aperturas repetitivas de conexiones SSH, [`ansible/ansible.cfg`](../ansible/ansible.cfg) implementa:
* **Pipelining:** Transfiere módulos Python directamente por la tubería SSH en lugar de copiarlos a disco en el host remoto.
* **ControlMaster y ControlPersist:** Mantiene un socket SSH abierto en segundo plano durante 60 segundos para reutilizar el túnel en tareas consecutivas.

---

## 3. Soporte Multi-Bóveda con Vault IDs

Para garantizar el aislamiento de secretos entre contextos corporativos y personales, la configuración soporta **Vault IDs** nativos. 

> [!IMPORTANT]
> Prohibido utilizar una única clave de cifrado compartida. Cada contexto utiliza su propia identidad:
> * **Identidad Corporativa:** `work`
> * **Identidad Personal:** `personal`

### Cifrado de Cadenas Individuales
```bash
# Para secretos personales:
ansible-vault encrypt_string 'mi_secreto' --name 'db_password' --vault-id personal@~/.vault-personal

# Para secretos corporativos:
ansible-vault encrypt_string 'mi_secreto_empresa' --name 'api_key' --vault-id work@~/.vault-work
```

---

## 4. Catálogo de Roles Modulares Reutilizables

Los roles residen en `ansible/roles/` y están diseñados de forma desacoplada para ser consumidos por cualquier inventario mediante inyección de variables:

### A. Rol `swap`
Asegura que el servidor cuente con memoria virtual de intercambio para proteger los procesos ante picos de carga:
1. Verifica si el archivo de swap ya existe con `stat` y crea el archivo contiguo con `fallocate` únicamente si no existe.
2. Aplica permisos estrictos `0600` (solo lectura y escritura para root).
3. Comprueba los dispositivos swap activos (`swapon --show=NAME --noheadings`) y ejecuta `mkswap`/`swapon` solo si el archivo no está activo.
4. Registra la entrada correspondiente en `/etc/fstab` con opciones `sw` para persistencia tras reinicios.
5. Ajusta `vm.swappiness` (por defecto `10`) y `vm.vfs_cache_pressure` (por defecto `50`) en `/etc/sysctl.d/99-infra-swap.conf`.

### B. Rol `base_hardening`
Endurece la seguridad perimetral, el kernel y el acceso administrativo del servidor:
1. Configura la zona horaria (`timezone`), instala paquetes esenciales y de seguridad (`sudo`, `ufw`, `nftables`, `fail2ban`, `python3-systemd`, `unattended-upgrades`, `apt-listchanges`, `needrestart`, `curl`, `htop`, `git`, `ca-certificates`, `gnupg`), habilita las actualizaciones automáticas en `/etc/apt/apt.conf.d/20auto-upgrades`, despliega el drop-in `/etc/apt/apt.conf.d/51infra-unattended-upgrades` (limpieza de kernels y dependencias sin uso, reinicio programado parametrizable mediante `unattended_upgrades_auto_reboot` y `unattended_upgrades_reboot_time`) y configura `/etc/needrestart/conf.d/99-infra-auto.conf` para reiniciar automáticamente servicios que mantengan librerías compartidas obsoletas en RAM.
2. Asegura el usuario administrativo configurado en `deploy_user` en el grupo `sudo`, restringe su directorio personal a `0750` y genera `/etc/sudoers.d/{{ deploy_user }}` validado con `visudo -cf`.
3. Despliega el archivo modular prioritario `/etc/ssh/sshd_config.d/00-infra-hardening.conf` (que prevalece sobre `50-cloud-init.conf` en Debian 13 y Ubuntu 26.04), valida con `/usr/sbin/sshd -t` y, en Ubuntu con puerto SSH personalizado (`ssh_port != 22`), sincroniza `/etc/systemd/system/ssh.socket.d/override.conf` para compatibilidad con *socket activation*:
   * `Port {{ ssh_port }}`, `PermitRootLogin no`, `PasswordAuthentication no`, `KbdInteractiveAuthentication no`, `PubkeyAuthentication yes`
   * `X11Forwarding no`, `AllowAgentForwarding no`, `AllowTcpForwarding no`, `AllowStreamLocalForwarding no`, `PermitTunnel no`
   * `MaxAuthTries 3`, `LoginGraceTime 30`, `ClientAliveInterval 120`, `ClientAliveCountMax 2`, `DebianBanner no`
4. Renderiza `/etc/fail2ban/jail.local` con `banaction = nftables` (respaldado por el paquete `nftables` para evitar fallos silenciosos `exit 127` en Debian 13), `backend = systemd` y penalización exponencial (`bantime.increment = true`, factor `2`, máximo `1w`) para el jail `[sshd]`.
5. Despliega el perfil completo `/etc/sysctl.d/99-infra-hardening.conf` (`tcp_syncookies`, `tcp_rfc1337`, `rp_filter` en `all`, `default` y la interfaz IPv4 activa para sobrescribir `50-default.conf` de Debian 13 — configurable con `sysctl_rp_filter`: `1` estricto por defecto, `2` *loose* en `onprem` para VPNs —, bloqueo de redirecciones y *source routing* IPv4/IPv6, `kptr_restrict`, `dmesg_restrict`, `yama.ptrace_scope`, `randomize_va_space`, `suid_dumpable = 0` y protección de enlaces simbólicos/duros).
6. Deshabilita core dumps en `/etc/security/limits.d/99-infra-hardening.conf` (`* hard core 0`), limita el disco de `systemd-journald` en `/etc/systemd/journald.conf.d/99-infra-size.conf` (`SystemMaxUse=100M` por defecto) y deshabilita `LLMNR` y `MulticastDNS` en `systemd-resolved` cuando el servicio está presente.
7. Configura el cortafuegos `ufw`:
   * Garantiza `IPV6=yes` en `/etc/default/ufw`.
   * Políticas por defecto: entrante `deny`, saliente `allow`, enrutado (`routed`) `deny`.
   * Regla `limit` exclusivamente sobre `{{ ssh_port }}/tcp`.
   * Regla `allow` sobre `80/tcp` y `443/tcp` aplicada exclusivamente a nodos de los grupos `edge_servers` o `nginx_edge_servers` (`ufw_allow_web`).
8. En proveedores sin soporte nativo de IMDSv2 (como AWS Lightsail, controlado por `block_cloud_imds_non_root: true`), despliega una tabla aislada `nftables` (`/etc/nftables.d/imds-guard.nft`, validada con `nft -c -f`) persistida vía `infra-imds-guard.service` que bloquea el acceso a `169.254.169.254` para procesos no-root y contenedores Docker sin interferir con UFW ni las cadenas de Docker.

### C. Rol `docker`
Instala y configura el motor de contenedores oficial con soporte para arquitecturas `amd64` y `arm64`:
1. Instala dependencias (`ca-certificates`, `curl`, `python3-debian` y `python3-docker`, requeridos por `deb822_repository` y los módulos `community.docker`).
2. Descarga la clave GPG oficial de Docker en `/etc/apt/keyrings/docker.asc` y registra el repositorio APT oficial en formato DEB822 (`ansible.builtin.deb822_repository`) traduciendo `x86_64 -> amd64` y `aarch64 -> arm64`.
3. Instala `docker-ce`, `docker-ce-cli`, `containerd.io`, `docker-buildx-plugin` y `docker-compose-plugin`.
4. Escribe `/etc/docker/daemon.json` con `"icc": false`, `"live-restore": true` y rotación obligatoria de registros (`json-file`, `max-size`, `max-file`).
5. Habilita el servicio `docker`, añade los usuarios de `docker_users` al grupo `docker` y despliega `docker-prune.timer` (`systemd.timer`, sin `--volumes`, configurable mediante `docker_enable_prune_timer`) para limpiar semanalmente contenedores detenidos e imágenes huérfanas con más de `168h`.

### D. Rol `traefik_bootstrap`
Prepara y despliega el proxy perimetral Traefik v3 de forma segura:
1. Crea `/opt/traefik/data` y el archivo `/opt/traefik/data/acme.json` con permisos `0600`.
2. Renderiza `/opt/traefik/data/traefik.yml` inyectando `traefik_acme_email`, el método de reto ACME (`traefik_acme_challenge`: `"tls"` por defecto o `"http"` para compatibilidad con proxies como Cloudflare), tiempos de espera anti-Slowloris (`respondingTimeouts`), `ping: {}` para healthcheck interno y el endpoint del proxy de socket (`tcp://socket-proxy:2375`).
3. Renderiza `/opt/traefik/docker-compose.yaml` con `tecnativa/docker-socket-proxy:3.4` (red interna aislada, `cap_drop: [ALL]`, límites de memoria y `pids`) y `traefik:v3.8` (`read_only: true`, `cap_drop: [ALL]`, `cap_add: [NET_BIND_SERVICE]`, `healthcheck` y límites de memoria y `pids`).
4. Crea la red Docker externa `web_gateway`, levanta el stack con `community.docker.docker_compose_v2` y reinicia Traefik automáticamente mediante el handler `Reiniciar Traefik` cuando cambia `traefik.yml`.

### E. Rol `nginx_edge`
Alternativa perimetral basada en un único contenedor **Nginx (`nginx:1.27-alpine`)** endurecido (`read_only: true`, `cap_drop: [ALL]`, `deploy.resources.limits.pids: 128`, `tmpfs` acotados) para servidores que combinan sitios estáticos SPA (Angular/React) servidos directo desde disco y backends Docker:
1. Crea `/opt/nginx-edge/{conf.d,snippets,certs}` y `/opt/www/<root_subdir>` (propiedad de `nginx_edge_deploy_user` para despliegues por `rsync`).
2. Soporta inyectar certificados TLS reales desde Ansible Vault (`nginx_edge_tls_cert_content` / `nginx_edge_tls_key_content` con `no_log: true`) o generar un certificado autofirmado inicial en `/opt/nginx-edge/certs/origin.{crt,key}` (`0644`/`0600`). Cuando `nginx_edge_cloudflare_mtls: true`, descarga la CA oficial de Cloudflare Authenticated Origin Pulls y habilita verificación mTLS (`ssl_verify_client on`, `error_page 495 496 = @mtls_reject` con `return 444`).
3. Centraliza las directivas reutilizables en `/opt/nginx-edge/snippets/security-headers.conf` (`X-Frame-Options`, `X-Content-Type-Options`, `Referrer-Policy`, `Cross-Origin-Opener-Policy` y `Strict-Transport-Security` configurable) y `/opt/nginx-edge/snippets/server-hardening.conf` (TLS 1.2/1.3, mTLS opcional y timeouts anti-Slowloris). El snippet de cabeceras se incluye a nivel `server` y dentro de cada `location` que declare `add_header` para evitar la pérdida por herencia propia de Nginx.
4. Renderiza `00-default.conf` (`server_tokens off`, `ssl_session_tickets off`, zonas compartidas de rate limiting y límite de conexiones por IP usando `$http_cf_connecting_ip` únicamente con mTLS activo, y `return 444` en puertos `80` y `443` para IPs directas o hosts desconocidos), los bloques `static-*.conf` (`nginx_edge_static_sites`) y los bloques `proxy-*.conf` (`nginx_edge_proxy_sites`, con `resolver 127.0.0.11` y redirección `80 -> 443` restringida a dominios declarados).
5. Recarga la configuración en caliente sin cortes mediante `nginx -t && nginx -s reload`.

---

## 5. Perfiles de Servidor (Grupos), `tags` y Estructura de Inventarios

El playbook maestro [`ansible/playbooks/site.yaml`](../ansible/playbooks/site.yaml) separa las responsabilidades por perfil de servidor y permite ejecuciones parciales mediante `tags`:

| Grupo de Inventario | Roles Aplicados | Tags Disponibles | Uso Típico |
|---|---|---|---|
| `all` | `swap`, `base_hardening`, `docker` | `base`, `swap`, `hardening`, `docker` | Todo servidor aprovisionado (app, db, ci, edge). |
| `edge_servers` | `traefik_bootstrap` | `edge`, `traefik` | Servidores con exposición pública HTTP/HTTPS basada en Traefik v3. |
| `nginx_edge_servers` | `nginx_edge` | `edge`, `nginx` | Servidores con exposición pública HTTP/HTTPS basada en Nginx único (estáticos SPA en `/opt/www` + proxy a Docker). |

```text
ansible/inventories/
├── entrepreneurship/
│   └── prod/
│       ├── hosts.yaml              # Servidor AWS Lightsail (usuario admin, grupo nginx_edge_servers)
│       └── group_vars/all.yaml     # Variables entrepreneurship (swap: 2 GB, sitios estaticos y proxies Nginx)
├── personal/
│   └── prod/
│       ├── hosts.yaml              # Servidor personal en nube (AWS / GCP / OCI)
│       └── group_vars/all.yaml     # Variables personales (swap: 4 GB, traefik_acme_email)
├── onprem/
│   └── prod/
│       ├── hosts.yaml              # Servidor fisico propio (bare-metal / LAN / VPN)
│       └── group_vars/all.yaml     # Variables on-premise (swap: 8 GB)
└── work/
    ├── staging/
    │   ├── hosts.yaml              # Servidor staging AWS (work-srv-staging-01 en edge_servers)
    │   └── group_vars/all.yaml     # Variables staging
    └── prod/
        ├── hosts.yaml              # Servidor produccion AWS (work-srv-prod-01 en edge_servers)
        └── group_vars/all.yaml     # Variables prod (swap: 8 GB, logs: 100m x 5)
```

> [!NOTE]
> **Bootstrap de servidor físico propio (`onprem/prod`):** al instalar Debian 13 manualmente en hardware propio, crea el usuario `deploy` con tu llave pública SSH y permisos `sudo` (o ejecuta `site.yaml` la primera vez pasando `-u root --ask-pass` antes de que `base_hardening` deshabilite el acceso `root`).

---

## 6. Procedimiento Operativo de Ejecución

### Instalación de Colecciones Requeridas
Antes de la primera ejecución en una estación de control nueva:
```bash
cd ansible
ansible-galaxy collection install -r requirements.yml
```

### Comprobación de Conectividad (Ping SSH)
```bash
# Probar servidores personales en nube:
ansible -i inventories/personal/prod/hosts.yaml all -m ping

# Probar servidor fisico propio (on-premise):
ansible -i inventories/onprem/prod/hosts.yaml all -m ping

# Probar servidores de produccion corporativa:
ansible -i inventories/work/prod/hosts.yaml all -m ping
```

### Ejecución del Playbook Maestro de Aprovisionamiento
```bash
# Para proyectos personales en nube:
ansible-playbook -i inventories/personal/prod/hosts.yaml playbooks/site.yaml \
  --vault-id personal@~/.vault-personal

# Para servidor fisico propio (on-premise):
ansible-playbook -i inventories/onprem/prod/hosts.yaml playbooks/site.yaml \
  --vault-id personal@~/.vault-personal

# Para staging corporativo:
ansible-playbook -i inventories/work/staging/hosts.yaml playbooks/site.yaml \
  --vault-id work@~/.vault-work

# Para produccion corporativa:
ansible-playbook -i inventories/work/prod/hosts.yaml playbooks/site.yaml \
  --vault-id work@~/.vault-work

# Ejemplo de ejecucion selectiva por tag (solo hardening SSH/UFW/Fail2ban):
ansible-playbook -i inventories/work/prod/hosts.yaml playbooks/site.yaml \
  --tags hardening --vault-id work@~/.vault-work
```

### Despliegue de Cargas de Trabajo (`deploy-apps.yaml`)
```bash
ansible-playbook -i inventories/work/staging/hosts.yaml playbooks/deploy-apps.yaml \
  -e workload_name=api \
  -e workload_src=../workloads/work/staging

# En inventarios multi-host, acotar el nodo destino con target_hosts (o -l):
ansible-playbook -i inventories/personal/prod/hosts.yaml playbooks/deploy-apps.yaml \
  -e target_hosts=personal-srv-prod-01 \
  -e workload_name=mi-proyecto \
  -e workload_src=../workloads/personal/apps/mi-proyecto
```
