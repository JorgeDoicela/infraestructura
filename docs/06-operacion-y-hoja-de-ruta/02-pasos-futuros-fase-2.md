# 02 — Pasos Futuros y Hoja de Ruta Técnica (Fase 2)

[Volver al Índice General](../00-indice-general.md) | [Anterior: Runbook de Puesta en Producción](01-runbook-puesta-en-produccion.md)

---

> [!NOTE]
> Este documento registra **mejoras planificadas para Fase 2** que **aún no están implementadas** en el código del repositorio. La plataforma actual ya está lista para aprovisionar y operar en producción; estos elementos deben abordarse en cuanto existan datos reales de usuarios o tráfico sostenido.

---

## 1. Priorización de Mejoras (Fase 2)

| Prioridad | Iniciativa | Componente Afectado | Criterio de Activación |
|---|---|---|---|
| **P1 (Crítica al tener datos)** | Backups automatizados y cifrados de PostgreSQL | Nuevo rol Ansible `postgres_backup` | Antes de almacenar datos reales de clientes o negocio. |
| **P2 (Alta)** | Monitoreo externo y alertas de recursos/contenedores | Servicio externo + script/timer ligero en host | Al habilitar tráfico productivo en dominios públicos. |
| **P3 (Media)** | Pipelines CI/CD en repositorios de aplicación | Repositorios de apps (`.NET` / SPA) | Para eliminar despliegues manuales (`rsync` / `deploy-apps.yaml`). |
| **P4 (Madurez)** | Endurecimiento avanzado de permisos y red | `base_hardening` + `tofu/environments/` | Cuando los rangos IP y comandos de despliegue estén estabilizados. |

---

## 2. Detalle Técnico por Iniciativa

### 2.1 P1 — Backups Automatizados de PostgreSQL (`systemd.timer` + S3/R2)
* **Problema a resolver:** Un volumen Docker persistente protege frente a recreaciones de contenedor, pero no frente a corrupción lógica, borrado accidental (`DROP`/`DELETE`) ni pérdida de la instancia.
* **Diseño objetivo:**
  * Crear un rol Ansible `postgres_backup` con unidad `systemd` (`postgres-backup.service` + `postgres-backup.timer` diario, 0 MB RAM en reposo).
  * Ejecutar `docker exec entrepreneurship_postgres pg_dump -Fc` (o `pg_dumpall` según alcance), comprimir y cifrar el volcado (`age` o `gpg` con clave pública, o SSE-S3/KMS en destino).
  * Subir el artefacto cifrado a un bucket de almacenamiento de objetos externo (AWS S3 o Cloudflare R2) con política de ciclo de vida y retención (ej. 7 diarios, 4 semanales, 3 mensuales).
  * Documentar y ejecutar una prueba periódica de restauración sobre un contenedor efímero para verificar integridad real del respaldo.

### 2.2 P2 — Monitoreo Externo y Alertas Operativas
* **Problema a resolver:** Detectar caídas de APIs, expiración de certificados, saturación de disco o contenedores en reinicio continuo antes de que afecten a los usuarios.
* **Diseño objetivo:**
  * Chequeo externo HTTP/HTTPS sobre los endpoints `/health` (ej. Cloudflare Health Checks, Better Stack o instancia externa de Uptime Kuma) con notificación por Telegram o correo.
  * Chequeo ligero en el servidor mediante `systemd.timer` (sin agentes pesados para VPS de 1–2 GB RAM) que envíe alerta si:
    * El uso de disco en `/` supera el `80%`.
    * Algún contenedor de producción está en estado `unhealthy` o `restarting`.
    * `fail2ban` registra errores en `/var/log/fail2ban.log`.

### 2.3 P3 — Pipelines CI/CD en Repositorios de Aplicación
* **Problema a resolver:** Evitar compilaciones en el servidor (especialmente en instancias de 1–2 GB RAM) y eliminar pasos manuales repetitivos.
* **Diseño objetivo:**
  * **Repositorios SPA (Angular/React):** GitHub Actions ejecuta `build` y sincroniza `dist/` vía `rsync` sobre SSH hacia `/opt/www/<root_subdir>/` usando el usuario de despliegue (`admin`/`deploy`).
  * **Repositorios Backend (`.NET` / Node / etc.):** GitHub Actions compila y publica la imagen en `ghcr.io` (etiquetada por SHA de commit y tag semántico), y dispara el despliegue remoto invocando `docker compose pull && docker compose up -d` o `playbooks/deploy-apps.yaml`.

### 2.4 P4 — Endurecimiento Adicional de Madurez
* **Restricción de tráfico web en Cloud Firewall:** En entornos 100% detrás de Cloudflare (como `entrepreneurship/prod`), poblar `web_allowed_cidrs` y `web_allowed_ipv6_cidrs` en `terraform.tfvars` con los rangos IP oficiales de Cloudflare como capa adicional previa a mTLS en Nginx.
* **Sudoers de mínimo privilegio:** Sustituir `NOPASSWD:ALL` en `/etc/sudoers.d/<deploy_user>` por una lista blanca de comandos exactos si el usuario se utiliza en pipelines automatizados no interactivos.
* **Restricción de SSH por IP fija o VPN:** Acotar `ssh_allowed_cidrs` (o operar SSH sobre Tailscale/WireGuard) eliminando exposición de `:22` a `0.0.0.0/0`.
* **Rotación programada de credenciales:** Definir calendario de rotación para llaves SSH (`ssh-ed25519`), tokens de `ghcr.io` y contraseñas de bases de datos.
