# 01 — Catálogo de Roles Modulares y Hardening de Sistema Operativo

[Volver al Índice General](../00-indice-general.md) | [Anterior: Ambientes OpenTofu](../02-aprovisionamiento-tofu/02-ambientes-y-estado-remoto.md) | [Siguiente: Inventarios, Vault y Operación](02-inventarios-vault-y-operacion.md)

---

## 1. Filosofía Operativa de Ansible

Ansible opera como el motor de configuración del sistema operativo bajo una arquitectura estrictamente **agentless**:
* No requiere la instalación de agentes ni demonios residentes en el servidor de destino.
* La comunicación se realiza exclusivamente a través de **SSH seguro** sobre el puerto configurado (`22` por defecto).
* Todas las tareas implementadas son **idempotentes**: ejecutar el playbook múltiples veces converge al mismo estado final.

Los roles residen en [`ansible/roles/`](../../ansible/roles/) y están desacoplados para ser consumidos por cualquier inventario mediante variables.

---

## 2. Catálogo de Roles

### A. Rol `swap` ([`ansible/roles/swap/`](../../ansible/roles/swap/))
Asegura memoria virtual de intercambio para proteger los procesos ante picos de carga:
1. Verifica si el archivo de swap existe con `stat` y crea el archivo contiguo con `fallocate` únicamente si no existe.
2. Aplica permisos estrictos `0600` (`root:root`).
3. Comprueba los dispositivos swap activos (`swapon --show=NAME --noheadings`) y ejecuta `mkswap`/`swapon` solo si no está activo.
4. Registra la entrada persistente en `/etc/fstab` con opción `sw`.
5. Ajusta `vm.swappiness` (por defecto `10`) y `vm.vfs_cache_pressure` (por defecto `50`) en `/etc/sysctl.d/99-infra-swap.conf`.

### B. Rol `base_hardening` ([`ansible/roles/base_hardening/`](../../ansible/roles/base_hardening/))
Endurece la seguridad perimetral, el kernel y el acceso administrativo del servidor:
1. **Paquetes y parches automáticos:** Configura `timezone`, instala paquetes esenciales (`sudo`, `ufw`, `nftables`, `fail2ban`, `python3-systemd`, `unattended-upgrades`, `apt-listchanges`, `needrestart`, `curl`, `htop`, `git`, `ca-certificates`, `gnupg`), habilita `/etc/apt/apt.conf.d/20auto-upgrades`, despliega el drop-in `/etc/apt/apt.conf.d/51infra-unattended-upgrades` (limpieza de kernels y dependencias sin uso, reinicio programado parametrizable mediante `unattended_upgrades_auto_reboot` y `unattended_upgrades_reboot_time`) y configura `/etc/needrestart/conf.d/99-infra-auto.conf` (`$nrconf{restart} = 'a'`) para reiniciar servicios con librerías compartidas obsoletas en RAM.
2. **Usuario de despliegue:** Asegura el usuario configurado en `deploy_user` en el grupo `sudo`, restringe su directorio personal a `0750` y genera `/etc/sudoers.d/{{ deploy_user }}` validado con `visudo -cf`.
3. **Hardening SSH:** Despliega `/etc/ssh/sshd_config.d/00-infra-hardening.conf` (prioridad `00` sobre `50-cloud-init.conf` en Debian 13 y Ubuntu 26.04), valida con `/usr/sbin/sshd -t` y, en Ubuntu con puerto SSH personalizado (`ssh_port != 22`), sincroniza `/etc/systemd/system/ssh.socket.d/override.conf`:
   * `Port {{ ssh_port }}`, `PermitRootLogin no`, `PasswordAuthentication no`, `KbdInteractiveAuthentication no`, `PubkeyAuthentication yes`
   * `X11Forwarding no`, `AllowAgentForwarding no`, `AllowTcpForwarding no`, `AllowStreamLocalForwarding no`, `PermitTunnel no`
   * `MaxAuthTries 3`, `LoginGraceTime 30`, `ClientAliveInterval 120`, `ClientAliveCountMax 2`, `DebianBanner no`
4. **Fail2Ban funcional sobre `nftables`:** Renderiza `/etc/fail2ban/jail.local` con `banaction = nftables`, `banaction_allports = nftables[type=allports]`, `backend = systemd` y penalización exponencial (`bantime.increment = true`, factor `2`, máximo `1w`) para el jail `[sshd]`.
5. **Perfil `sysctl` completo:** Despliega `/etc/sysctl.d/99-infra-hardening.conf` con `tcp_syncookies`, `tcp_rfc1337`, `rp_filter` en `all`, `default` y la interfaz IPv4 activa (sobrescribiendo `50-default.conf` de Debian 13; `1` estricto por defecto, `2` *loose* en `onprem` para VPNs), bloqueo de redirecciones y *source routing* IPv4/IPv6, `kptr_restrict`, `dmesg_restrict`, `yama.ptrace_scope`, `randomize_va_space`, `fs.suid_dumpable = 0` y protección de enlaces.
6. **Superficie local y control de disco:** Deshabilita core dumps en `/etc/security/limits.d/99-infra-hardening.conf` (`* hard core 0`), limita `systemd-journald` en `/etc/systemd/journald.conf.d/99-infra-size.conf` (`SystemMaxUse=100M` por defecto) y deshabilita `LLMNR` y `MulticastDNS` en `systemd-resolved` cuando está instalado.
7. **Cortafuegos UFW:** Garantiza `IPV6=yes` en `/etc/default/ufw`, establece políticas por defecto (`incoming: deny`, `outgoing: allow`, `routed: deny`), aplica `limit` exclusivamente sobre `{{ ssh_port }}/tcp` y abre `80/tcp` y `443/tcp` únicamente en nodos de `edge_servers` o `nginx_edge_servers` (`ufw_allow_web`).
8. **Guardia IMDS opcional (`block_cloud_imds_non_root`):** En proveedores sin soporte nativo de IMDSv2 (como AWS Lightsail), despliega una tabla aislada `nftables` (`/etc/nftables.d/imds-guard.nft`, validada con `nft -c -f`) persistida vía `infra-imds-guard.service` que bloquea `169.254.169.254` para procesos no-root y contenedores Docker sin interferir con UFW ni las cadenas de Docker.

### C. Rol `docker` ([`ansible/roles/docker/`](../../ansible/roles/docker/))
Instala y configura el motor de contenedores oficial con soporte para `amd64` y `arm64`:
1. Instala `ca-certificates`, `curl`, `python3-debian` y `python3-docker`.
2. Descarga la clave GPG oficial en `/etc/apt/keyrings/docker.asc` y registra el repositorio APT en formato DEB822 (`ansible.builtin.deb822_repository`) traduciendo `x86_64 -> amd64` y `aarch64 -> arm64`.
3. Instala `docker-ce`, `docker-ce-cli`, `containerd.io`, `docker-buildx-plugin` y `docker-compose-plugin`.
4. Escribe `/etc/docker/daemon.json` con `"icc": false`, `"live-restore": true` y rotación de registros (`json-file`, `max-size`, `max-file`).
5. Habilita `docker`, añade los usuarios de `docker_users` al grupo `docker` y despliega `docker-prune.timer` (`systemd.timer`, sin `--volumes`, configurable con `docker_enable_prune_timer`) para limpiar semanalmente contenedores detenidos e imágenes huérfanas con más de `168h`.

### D. Rol `traefik_bootstrap` ([`ansible/roles/traefik_bootstrap/`](../../ansible/roles/traefik_bootstrap/))
Prepara y despliega el proxy perimetral Traefik v3 de forma aislada:
1. Crea `/opt/traefik/data` y `/opt/traefik/data/acme.json` con permisos `0600`.
2. Renderiza `/opt/traefik/data/traefik.yml` con `traefik_acme_email`, reto ACME (`tls` o `http`), tiempos de espera anti-Slowloris (`respondingTimeouts`), `ping: {}` para healthcheck interno y endpoint del proxy de socket (`tcp://socket-proxy:2375`).
3. Renderiza `/opt/traefik/docker-compose.yaml` con `tecnativa/docker-socket-proxy:3.4` (red interna aislada, `cap_drop: [ALL]`, límites de memoria y `pids`) y `traefik:v3.8` (`read_only: true`, `cap_drop: [ALL]`, `cap_add: [NET_BIND_SERVICE]`, `healthcheck`, límites de memoria y `pids`).
4. Crea la red Docker externa `web_gateway`, despliega el stack y reinicia Traefik cuando cambia `traefik.yml`.

### E. Rol `nginx_edge` ([`ansible/roles/nginx_edge/`](../../ansible/roles/nginx_edge/))
Proxy perimetral basado en un único contenedor **Nginx (`nginx:1.27-alpine`)** endurecido (`read_only: true`, `cap_drop: [ALL]`, `deploy.resources.limits.pids: 128`, `tmpfs` acotados) para servidores que combinan sitios estáticos SPA desde disco y backends Docker:
1. Crea `/opt/nginx-edge/{conf.d,snippets,certs}` y `/opt/www/<root_subdir>` (propiedad de `nginx_edge_deploy_user` para despliegues vía `rsync`).
2. Soporta inyectar certificados TLS desde Ansible Vault (`nginx_edge_tls_cert_content` / `nginx_edge_tls_key_content` con `no_log: true`) o generar un certificado autofirmado inicial en `/opt/nginx-edge/certs/origin.{crt,key}` (`0644`/`0600`). Cuando `nginx_edge_cloudflare_mtls: true`, descarga la CA oficial de Cloudflare Authenticated Origin Pulls y activa verificación mTLS (`ssl_verify_client on`, `error_page 495 496 = @mtls_reject` con `return 444`).
3. Centraliza cabeceras en `/opt/nginx-edge/snippets/security-headers.conf` (`X-Frame-Options`, `X-Content-Type-Options`, `Referrer-Policy`, `Cross-Origin-Opener-Policy`, HSTS configurable) y TLS/timeouts en `/opt/nginx-edge/snippets/server-hardening.conf`. El snippet de cabeceras se incluye en `server` y en cada `location` que declara `add_header` para evitar la pérdida por herencia propia de Nginx.
4. Renderiza `00-default.conf` (`server_tokens off`, `ssl_session_tickets off`, zonas compartidas de rate/connection limiting usando `$http_cf_connecting_ip` solo con mTLS activo, y `return 444` en `80` y `443` para hosts desconocidos), `static-*.conf` (`nginx_edge_static_sites`) y `proxy-*.conf` (`nginx_edge_proxy_sites`, con `resolver 127.0.0.11` y redirección `80 -> 443` limitada a dominios declarados).
5. Recarga en caliente sin cortes mediante `nginx -t && nginx -s reload`.
