# 01 — Arquitectura General y Multi-Contexto

[Volver al Índice General](00-indice-general.md) | [Siguiente: Aprovisionamiento con OpenTofu](02-aprovisionamiento-tofu.md)

---

## 1. Filosofía de Ingeniería y Separación de Responsabilidades

Este repositorio traslada los principios de la ingeniería de software y la nube (**GitOps**, **Idempotencia**, **Inmutabilidad** y **Separación de Responsabilidades**) a la administración de servidores físicos y virtuales.

El sistema desacopla la infraestructura en capas estrictas e independientes:

```mermaid
flowchart TD
    subgraph "Capa 1: Aprovisionamiento Multi-Cloud u On-Premise"
        Tofu["OpenTofu"] -->|AWS / GCP / OCI| VPS["Instancias Cloud (Debian 13 / Ubuntu + cloud-init + Cloud FW)"]
        BareMetal["Servidor Fisico Propio (On-Premise)"] --> OS["Debian 13 + SSH"]
    end

    subgraph "Capa 2: Configuracion de Sistema Operativo (Agentless)"
        Ansible["Ansible + Ansible Vault"] -->|SSH Seguro :22| VPS
        Ansible -->|SSH Seguro :22| OS
        Ansible -->|Aplica| Hardening["Hardening SSH, UFW, Fail2ban, Swap, sysctl"]
        Ansible -->|Instala| Runtime["Docker Engine + Docker Compose"]
    end

    subgraph "Capa 3: Red y Certificados SSL (Edge L7)"
        Edge["Traefik Reverse Proxy + socket-proxy"] -->|Puertos 80 / 443| Ports["Trafico Seguro Web"]
    end

    subgraph "Capa 4: Cargas de Trabajo Aisladas (Workloads)"
        Ports --> App1["Contenedor: API Backend"]
        Ports --> App2["Contenedor: Base de Datos"]
        Ports --> App3["Contenedor: Frontend / Web"]
    end
```

### El Principio del Host Inmaculado
En los servidores gobernados por esta arquitectura **nunca se instalan lenguajes de programación, librerías de aplicación ni bases de datos directamente sobre el sistema operativo**.
* El sistema base únicamente ejecuta: el kernel Linux, OpenSSH endurecido, cortafuegos UFW y el motor Docker Engine.
* Todas las aplicaciones y dependencias corren en contenedores aislados. Esto erradica colisiones de librerías dinámicas, permite actualizaciones del sistema base sin riesgo de romper servicios y facilita migraciones instantáneas de servidor.

---

## 2. Topología Multi-Contexto: Trabajo vs. Proyectos Personales

Para evitar la fragmentación de repositorios sin comprometer la seguridad ni mezclar datos confidenciales, la infraestructura se divide en dos contextos independientes:

```mermaid
flowchart LR
    subgraph "Contexto: Proyectos Personales y On-Premise"
        P_Tofu["tofu/environments/personal/{aws-prod,gcp-prod,oci-prod}"]
        P_Ansible["ansible/inventories/{personal,onprem}/prod"]
        P_Workloads["workloads/personal/apps"]
        P_Vault["Vault ID: personal"]
    end

    subgraph "Contexto: Trabajo (Corporativo - AWS)"
        W_Tofu["tofu/environments/work/{staging,prod}"]
        W_Ansible["ansible/inventories/work/{staging,prod}"]
        W_Workloads["workloads/work/{staging,prod,local}"]
        W_Vault["Vault ID: work"]
    end

    Shared_Modules["Modulos Reutilizables:<br>tofu/modules/{aws,gcp,oci}/* & ansible/roles/*"]
    Shared_Modules --> P_Tofu
    Shared_Modules --> W_Tofu
    Shared_Modules --> P_Ansible
    Shared_Modules --> W_Ansible
```

### Matriz Comparativa de Contextos

| Parámetro | Contexto: Proyectos Personales | Contexto: Emprendimiento (`entrepreneurship`) | Contexto: Trabajo (Corporativo) |
|---|---|---|---|
| **Ambientes Soportados** | Nube (`aws-prod`, `gcp-prod`, `oci-prod`) y Físico (`onprem/prod`) | Producción (`prod`) en AWS Lightsail | Producción (`prod`), Staging (`staging`) en AWS y Local (`local`) |
| **Identidad de Cifrado** | `personal` (`--vault-id personal@...`) | `entrepreneurship` (`--vault-id entrepreneurship@...`) | `work` (`--vault-id work@...`) |
| **Usuario SSH / Edge** | `deploy` / Traefik (`edge_servers`) | `admin` / Nginx Edge (`nginx_edge_servers`) | `deploy` / Traefik (`edge_servers`) |
| **Dominio y Certificados** | Dominios personales (ej. `personal.dev`) | `doicela.dev` (Cloudflare Full + Origin Cert / TLS en Nginx) | Dominios corporativos (ej. `empresa.com`) |
| **Backend de Estado Tofu** | S3 (AWS), GCS (GCP) u OCI Object Storage | AWS S3 (`jorgedoicela-entrepreneurship-tfstate`, `use_lockfile = true`) | AWS S3 corporativo con cifrado y `use_lockfile = true` |
| **Dimensionamiento Servidor** | AWS `t4g.small` / GCP `e2-small` / OCI `A1.Flex` / Servidor físico | AWS Lightsail `small_3_0` (2 GB RAM, Dual-Stack, Debian 13) | AWS `t3.medium` (staging) / `t3.large` (prod) |

> [!IMPORTANT]
> Este diseño multi-contexto está pensado para un único operador o como repositorio plantilla maestro. Si el contexto `work` se comparte en el futuro con otros miembros de una organización, debe extraerse a un repositorio corporativo independiente para no exponer inventarios ni configuraciones personales.

---

## 3. Matriz de Ambientes del Contexto Trabajo

| Dimensión Técnica | Ambiente Local (`local`) | Ambiente Staging (`staging`) | Ambiente Producción (`prod`) |
|---|---|---|---|
| **Destinatarios** | Desarrolladores en sus estaciones de trabajo | Equipo QA y despliegues de validación | Usuarios finales y clientes |
| **Aprovisionamiento IaaS** | No aplica (Docker Compose local) | OpenTofu AWS (`work-net-staging`, EC2 `t3.medium`) | OpenTofu AWS (`work-net-prod`, EC2 `t3.large`) |
| **Gestión de Configuración** | Makefile (`make dev-up`) | Ansible (`inventories/work/staging`) | Ansible (`inventories/work/prod`) |
| **Red y Exposición** | `127.0.0.1` (puertos locales 5432, 6379) | AWS Security Group + UFW + Traefik TLS | AWS Security Group + UFW + Traefik TLS |
| **Políticas de Respaldo** | No aplica (volúmenes locales efímeros) | EBS `gp3` cifrado | EBS `gp3` cifrado + protección contra terminación activa por defecto |

---

## 4. Fronteras Técnicas y No-Duplicación

Cada herramienta del ecosistema tiene un alcance estricto:
1. **OpenTofu:** Se comunica exclusivamente con la API de nube (**AWS**, **GCP** u **OCI**) para crear VPCs/VCNs, firewalls perimetrales de nube, instancias y el usuario inicial `deploy` vía `cloud-init`. No aplica para servidores físicos propios.
2. **Ansible:** Es 100% agnóstico del proveedor. Se conecta mediante SSH con el usuario configurado (`deploy_user`, por defecto `deploy` o `admin` en Lightsail) a cualquier servidor Linux (AWS, GCP, OCI o servidor físico on-premise), aplica hardening (`sysctl`, UFW, Fail2ban), swap, Docker y despliega el proxy perimetral según el grupo de inventario (`traefik_bootstrap` en `edge_servers` o `nginx_edge` en `nginx_edge_servers`).
3. **Firewall Nube + UFW (L3/L4):** Security Groups (AWS EC2), Public Ports (AWS Lightsail), Cloud Firewall (GCP) o NSG (OCI) filtran el tráfico antes de llegar a la VM (neutralizando el bypass de `iptables` de Docker) y UFW refuerza el filtrado local. En el servidor físico propio se complementa con el router/firewall de red local.
4. **Proxy Inverso L7 (`traefik_bootstrap` o `nginx_edge`):** Traefik + `docker-socket-proxy` resuelve escenarios 100% Docker con descubrimiento por etiquetas y ACME automático; `nginx_edge` resuelve escenarios híbridos que sirven SPAs estáticas directo desde `/opt/www` junto con `proxy_pass` hacia contenedores Docker en `web_gateway`.
5. **Docker Compose:** Ejecuta y aísla los contenedores de aplicación.
