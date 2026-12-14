# Catálogo Maestro de Documentación Técnica — Infraestructura como Código (IaC)

Este documento centraliza y cataloga la biblioteca documental técnica del repositorio `infraestructura`. La documentación está estructurada bajo la metodología **Docs-as-Code** y organizada mediante **taxonomía jerárquica numérica** para garantizar un recorrido secuencial y modular de toda la plataforma.

[Volver al README Principal](../README.md)

---

## 1. Mapa General de Módulos Técnicos

| Índice | Módulo / Archivo | Dominio Técnico | Alcance y Propósito |
|---|---|---|---|
| **01** | [01 — Arquitectura General y Multi-Contexto](01-arquitectura-general.md) | Arquitectura y Diseño | Visión global, topología multi-contexto (Personal, Emprendimiento, On-Premise y Trabajo), ambientes (`prod`, `staging`, `local`), principio del Host Inmaculado y separación estricta de responsabilidades. |
| **02** | [02 — Aprovisionamiento Multi-Cloud con OpenTofu](02-aprovisionamiento-tofu.md) | IaaS / AWS, GCP y OCI | Módulos por proveedor (`aws` EC2/Lightsail, `gcp`, `oci`) bajo contrato unificado de salidas, ambientes declarativos, firewalls de nube y estado remoto cifrado (S3, GCS, OCI Object Storage). |
| **03** | [03 — Gestión de Configuración y Hardening con Ansible](03-gestion-configuracion-ansible.md) | Config Management / SO | Automatización agentless vía SSH para nube y servidor físico propio (`onprem`), perfiles por grupo (`edge_servers`, `nginx_edge_servers`), `tags`, roles modulares y soporte multi-bóveda con Vault IDs. |
| **04** | [04 — Entorno de Desarrollo Local para Equipos](04-entorno-local-desarrolladores.md) | Developer Experience | Pila local estandarizada en Docker (`docker-compose.local.yml`), perfiles selectivos (`core`, `messaging`, `storage`, `mail`, `full`), Makefile, puertos `127.0.0.1` y cadenas de conexión. |
| **05** | [05 — Cargas de Trabajo y Enrutamiento Perimetral Edge](05-cargas-de-trabajo-y-edge.md) | Workloads / Reverse Proxy | Despliegue de aplicaciones vía Docker Compose, proxy perimetral Traefik v3 y alternativa Nginx Edge para sitios estáticos SPA + backends Docker sobre la red `web_gateway`. |
| **06** | [06 — Seguridad, Políticas de Secretos y Cumplimiento](06-seguridad-y-politica-de-secretos.md) | Seguridad / SecOps | Políticas contra fugas de credenciales, cifrado AES-256 de secretos con Ansible Vault, endurecimiento de SSH, cortafuegos UFW, auditoría de `.gitignore` y flujos de CI/CD. |

---

## 2. Rutas de Lectura Sugeridas según el Rol

### A. Desarrolladores de Aplicaciones y Nuevas Incorporaciones (Onboarding)
1. Comenzar por el [README Principal](../README.md) para comprender el propósito general del repositorio.
2. Leer el documento [04 — Entorno de Desarrollo Local para Equipos](04-entorno-local-desarrolladores.md) para levantar PostgreSQL 18, Valkey 9.0, RabbitMQ 4, RustFS y Mailpit en su máquina local con `make dev-up`.
3. Consultar [05 — Cargas de Trabajo y Enrutamiento Perimetral Edge](05-cargas-de-trabajo-y-edge.md) si requiere configurar etiquetas de Traefik para exponer una nueva API en staging o producción.

### B. Ingenieros DevOps, SysAdmins y Responsables de Infraestructura
1. Leer [01 — Arquitectura General y Multi-Contexto](01-arquitectura-general.md) para entender la división de ambientes y responsabilidades.
2. Consultar [02 — Aprovisionamiento Multi-Cloud con OpenTofu](02-aprovisionamiento-tofu.md) para la creación de máquinas virtuales y subredes privadas.
3. Consultar [03 — Gestión de Configuración y Hardening con Ansible](03-gestion-configuracion-ansible.md) para ejecutar tareas de aprovisionamiento de sistema operativo y gestión de roles.
4. Auditar [06 — Seguridad, Políticas de Secretos y Cumplimiento](06-seguridad-y-politica-de-secretos.md) antes de gestionar credenciales o desplegar cambios a producción.
