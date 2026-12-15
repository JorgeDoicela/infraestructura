# 02 — Hardening Perimetral, del Sistema Operativo y Validación CI

[Volver al Índice General](../00-indice-general.md) | [Anterior: Política de Secretos](01-politica-de-secretos-y-vault.md) | [Siguiente: Runbook de Puesta en Producción](../06-operacion-y-hoja-de-ruta/01-runbook-puesta-en-produccion.md)

---

## 1. Defensa en Profundidad en Servidores

La seguridad se implementa en capas coordinadas entre [`tofu/modules/`](../../tofu/modules/), [`ansible/roles/`](../../ansible/roles/) y [`workloads/`](../../workloads/):

1. **Firewall Perimetral en Nube y Protección de Metadatos (IMDS):**
   * AWS Security Groups, AWS Lightsail Public Ports, GCP Firewall y OCI NSG filtran tráfico antes de alcanzar el host (neutralizando las reglas `iptables` que Docker inserta por delante de UFW).
   * Los puertos administrativos (`ssh_allowed_cidrs`) y web (`web_allowed_cidrs`) son parametrizables por entorno.
   * Cierre de endpoints de metadatos legacy en todos los proveedores:
     * **AWS EC2:** IMDSv2 obligatorio (`http_tokens = "required"`, `imds_hop_limit = 1`).
     * **AWS Lightsail:** tabla aislada `nftables` (`block_cloud_imds_non_root: true`) que bloquea `169.254.169.254` para procesos no-root y contenedores Docker.
     * **GCP:** `disable-legacy-endpoints = "TRUE"` y `serial-port-enable = "FALSE"`.
     * **OCI:** `instance_options.are_legacy_imds_endpoints_disabled = true`.
2. **Endurecimiento de SSH (`/etc/ssh/sshd_config.d/00-infra-hardening.conf`):**
   * Drop-in con prioridad `00` sobre `cloud-init`, validado con `sshd -t` (con soporte automático de `ssh.socket` en Ubuntu).
   * Deshabilita `root`, contraseñas, `KbdInteractiveAuthentication`, `X11Forwarding`, `AllowAgentForwarding`, `AllowTcpForwarding`, `AllowStreamLocalForwarding`, `PermitTunnel` y `DebianBanner`; acota `MaxAuthTries 3`, `LoginGraceTime 30`, `ClientAliveInterval 120` y `ClientAliveCountMax 2`.
   * Restringe el home de `deploy_user` a `0750`.
3. **Cortafuegos Local (UFW):**
   * `IPV6=yes` explícito, políticas por defecto `incoming: deny`, `outgoing: allow`, `routed: deny`.
   * `limit` exclusivo sobre `{{ ssh_port }}/tcp`; `allow` en `80/tcp` y `443/tcp` solo para `edge_servers` y `nginx_edge_servers`.
4. **Fail2Ban sobre `nftables`, Parches Automáticos (`needrestart`) y `sysctl`:**
   * Paquete `nftables` instalado junto a `fail2ban` con `banaction = nftables` y `bantime.increment = true`.
   * `20auto-upgrades` + `51infra-unattended-upgrades` + `/etc/needrestart/conf.d/99-infra-auto.conf` evitan kernels obsoletos y servicios corriendo librerías vulnerables en RAM.
   * `/etc/sysctl.d/99-infra-hardening.conf` endurece IPv4/IPv6 y kernel (`tcp_syncookies`, `tcp_rfc1337`, `rp_filter` efectivo sobre la interfaz IPv4 activa sobrescribiendo `50-default.conf` de Debian 13, `kptr_restrict`, `dmesg_restrict`, `yama.ptrace_scope`, `fs.suid_dumpable = 0`).
   * Core dumps deshabilitados (`* hard core 0`), `journald` limitado a `100M`, `LLMNR`/`MulticastDNS` deshabilitados.
5. **Aislamiento de Contenedores, Edge y Secretos en Disco:**
   * `docker`: `"icc": false`, `"live-restore": true`, rotación de logs y `docker-prune.timer` semanal (sin `--volumes`).
   * `deploy-apps.yaml`: aplica `0750` sobre `/opt/workloads/<app>` y fuerza `0600` sobre `.env`.
   * Contenedores edge y de aplicación con `no-new-privileges:true`, `cap_drop: [ALL]`, límites de memoria/`pids`, `read_only: true` cuando procede y redes `internal: true` para bases de datos.
   * `nginx_edge`: snippet centralizado de security headers, cierre `444` para hosts desconocidos, rate/conn limiting, timeouts anti-Slowloris y soporte opcional para Cloudflare mTLS.

---

## 2. Validación Continua en CI/CD ([`.github/workflows/ci.yaml`](../../.github/workflows/ci.yaml))

Cada `push` o `pull_request` hacia `main` ejecuta cinco controles automáticos con permisos de solo lectura (`contents: read`):

| Job | Herramienta | Qué Verifica |
|---|---|---|
| `validate-yaml` | `yamllint` | Sintaxis YAML en `ansible/`, `workloads/` y `.github/`. |
| `validate-ansible` | `ansible-playbook --syntax-check` + `ansible-lint` | Sintaxis de `site.yaml` y `deploy-apps.yaml` contra los 5 inventarios y cumplimiento de reglas de lint. |
| `validate-compose` | `docker compose config --quiet` | Esquema y validez de todos los manifiestos Docker Compose (incluyendo perfiles). |
| `validate-tofu` | `tofu fmt -check` + `tofu validate` | Formato HCL y validación de los 7 módulos y 6 entornos (AWS, GCP, OCI). |
| `secret-scan` | `gitleaks` | Escaneo del historial completo contra fugas de credenciales o llaves privadas. |
