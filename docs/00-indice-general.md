# Catálogo Maestro de Documentación Técnica — Infraestructura como Código (IaC)

Este documento centraliza y cataloga la biblioteca documental técnica del repositorio `infraestructura`. La documentación está estructurada bajo la metodología **Docs-as-Code** y organizada en **carpetas modulares con taxonomía jerárquica numérica**.

[Volver al README Principal](../README.md)

---

## 1. Mapa General de Módulos Técnicos

| Carpeta | Documento | Dominio Técnico | Alcance y Propósito |
|---|---|---|---|
| **01 — Arquitectura** | [01 — Visión General, Capas y Host Inmaculado](01-arquitectura/01-vision-general-y-capas.md) | Arquitectura | Principio del Host Inmaculado, separación de las 4 capas y fronteras entre OpenTofu, Ansible, firewalls y Docker. |
| **01 — Arquitectura** | [02 — Topología Multi-Contexto y Ambientes](01-arquitectura/02-topologia-multi-contexto.md) | Multi-Contexto | Separación entre `personal`, `onprem`, `entrepreneurship` y `work`, y matriz comparativa de ambientes. |
| **02 — OpenTofu** | [01 — Módulos Multi-Cloud (AWS, GCP y OCI)](02-aprovisionamiento-tofu/01-modulos-multi-cloud.md) | IaaS / Multi-Cloud | Módulos de red y cómputo (`aws` EC2/Lightsail, `gcp`, `oci`), cierre de IMDS legacy y contrato unificado de salidas. |
| **02 — OpenTofu** | [02 — Ambientes y Estado Remoto (`tfstate`)](02-aprovisionamiento-tofu/02-ambientes-y-estado-remoto.md) | IaaS / Estado | Ambientes declarativos, backends cifrados (S3, GCS, OCI) y procedimiento de despliegue con OpenTofu. |
| **03 — Ansible** | [01 — Catálogo de Roles y Hardening de SO](03-configuracion-ansible/01-roles-y-hardening-so.md) | Config Management | Roles `swap`, `base_hardening` (SSH, UFW, Fail2Ban+nftables, `sysctl`, `needrestart`, guardia IMDS), `docker`, `traefik_bootstrap` y `nginx_edge`. |
| **03 — Ansible** | [02 — Inventarios, Vault y Operación](03-configuracion-ansible/02-inventarios-vault-y-operacion.md) | Operación Ansible | Optimización `ansible.cfg`, Vault Multi-ID, grupos de inventario, `tags` y comandos operativos. |
| **04 — Workloads y Edge** | [01 — Entorno de Desarrollo Local](04-cargas-de-trabajo-y-edge/01-entorno-local-desarrolladores.md) | Developer Experience | Pila local en Docker (`docker-compose.local.yml`), perfiles, `Makefile`, puertos `127.0.0.1` y cadenas de conexión. |
| **04 — Workloads y Edge** | [02 — Workloads en Servidores y Proxies Edge](04-cargas-de-trabajo-y-edge/02-workloads-y-proxies-edge.md) | Workloads / Edge | Docker Compose endurecido en servidores, Traefik v3 (`edge_servers`), Nginx Edge (`nginx_edge_servers`) y `deploy-apps.yaml`. |
| **05 — Seguridad** | [01 — Política de Secretos y Ansible Vault](05-seguridad-y-politicas/01-politica-de-secretos-y-vault.md) | SecOps / Secretos | Cero secretos en Git, Vault Multi-ID, protección de `.tfstate` y auditoría de `.gitignore`. |
| **05 — Seguridad** | [02 — Hardening Perimetral y Validación CI](05-seguridad-y-politicas/02-hardening-perimetral-y-ci.md) | SecOps / CI | Defensa en profundidad (Cloud FW, IMDS, SSH, UFW, Fail2Ban, `sysctl`, contenedores) y controles del pipeline CI. |
| **06 — Operación y Roadmap** | [01 — Runbook de Puesta en Producción](06-operacion-y-hoja-de-ruta/01-runbook-puesta-en-produccion.md) | Operaciones | Pasos secuenciales de arranque desde cero (OpenTofu, Ansible, TLS/Cloudflare mTLS, workloads) y verificación post-despliegue. |
| **06 — Operación y Roadmap** | [02 — Pasos Futuros y Hoja de Ruta (Fase 2)](06-operacion-y-hoja-de-ruta/02-pasos-futuros-fase-2.md) | Roadmap | Mejoras planificadas para Fase 2: backups cifrados de PostgreSQL, monitoreo/alertas, CI/CD de apps y endurecimiento adicional. |

---

## 2. Rutas de Lectura Sugeridas según el Rol

### A. Desarrolladores de Aplicaciones (Onboarding)
1. Leer el [README Principal](../README.md) para el contexto general del repositorio.
2. Seguir [01 — Entorno de Desarrollo Local](04-cargas-de-trabajo-y-edge/01-entorno-local-desarrolladores.md) para levantar PostgreSQL 18, Valkey 9.0, RabbitMQ 4, RustFS y Mailpit con `make dev-up`.
3. Consultar [02 — Workloads en Servidores y Proxies Edge](04-cargas-de-trabajo-y-edge/02-workloads-y-proxies-edge.md) para exponer servicios detrás de Traefik o Nginx Edge.

### B. Ingenieros DevOps, SysAdmins y Operadores
1. Revisar [01 — Arquitectura](01-arquitectura/01-vision-general-y-capas.md) y [02 — Topología Multi-Contexto](01-arquitectura/02-topologia-multi-contexto.md).
2. Consultar [02 — OpenTofu](02-aprovisionamiento-tofu/01-modulos-multi-cloud.md) y [03 — Ansible](03-configuracion-ansible/01-roles-y-hardening-so.md).
3. Seguir [01 — Runbook de Puesta en Producción](06-operacion-y-hoja-de-ruta/01-runbook-puesta-en-produccion.md) para desplegar un servidor nuevo.
4. Revisar [02 — Pasos Futuros (Fase 2)](06-operacion-y-hoja-de-ruta/02-pasos-futuros-fase-2.md) para planificar backups, monitoreo y CI/CD de aplicaciones.
