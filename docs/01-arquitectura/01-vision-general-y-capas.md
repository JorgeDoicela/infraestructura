# 01 — Visión General, Capas y Host Inmaculado

[Volver al Índice General](../00-indice-general.md) | [Siguiente: Topología Multi-Contexto](02-topologia-multi-contexto.md)

---

## 1. Filosofía de Ingeniería y Separación de Responsabilidades

Este repositorio traslada los principios de **GitOps**, **Idempotencia**, **Inmutabilidad** y **Separación de Responsabilidades** a la administración de servidores físicos y virtuales.

El sistema desacopla la infraestructura en cuatro capas estrictas e independientes:

```mermaid
flowchart TD
    subgraph "Capa 1: Aprovisionamiento Multi-Cloud u On-Premise"
        Tofu["OpenTofu"] -->|AWS / GCP / OCI| VPS["Instancias Cloud (Debian 13 / Ubuntu + cloud-init + Cloud FW)"]
        BareMetal["Servidor Fisico Propio (On-Premise)"] --> OS["Debian 13 + SSH"]
    end

    subgraph "Capa 2: Configuracion de Sistema Operativo (Agentless)"
        Ansible["Ansible + Ansible Vault"] -->|SSH Seguro :22| VPS
        Ansible -->|SSH Seguro :22| OS
        Ansible -->|Aplica| Hardening["Hardening SSH, UFW, Fail2ban+nftables, Swap, sysctl, needrestart"]
        Ansible -->|Instala| Runtime["Docker Engine + Docker Compose"]
    end

    subgraph "Capa 3: Red y Certificados TLS (Edge L7)"
        Edge["Traefik v3 + socket-proxy / Nginx Edge"] -->|Puertos 80 / 443| Ports["Trafico Seguro Web"]
    end

    subgraph "Capa 4: Cargas de Trabajo Aisladas (Workloads)"
        Ports --> App1["Contenedor: API Backend"]
        Ports --> App2["Contenedor: Base de Datos (red interna)"]
        Ports --> App3["Contenedor: Frontend / Web / SPA"]
    end
```

---

## 2. El Principio del Host Inmaculado

En los servidores gobernados por esta arquitectura **no se instalan lenguajes de programación, librerías de aplicación ni bases de datos directamente sobre el sistema operativo**:

* El sistema base ejecuta únicamente el kernel Linux endurecido, OpenSSH, cortafuegos UFW, `fail2ban` sobre `nftables`, utilidades de mantenimiento (`unattended-upgrades`, `needrestart`) y Docker Engine.
* Todas las aplicaciones y dependencias corren en contenedores aislados (o en archivos estáticos compilados en CI y sincronizados en `/opt/www` cuando se utiliza `nginx_edge`).
* Este diseño elimina colisiones de dependencias en el host, permite aplicar parches del sistema base sin riesgo de romper runtimes de aplicación y simplifica la recreación de servidores desde cero.

---

## 3. Fronteras Técnicas y No-Duplicación

Cada herramienta del ecosistema cumple una función exclusiva y delimitada:

| Capa | Herramienta | Responsabilidad Exclusiva |
|---|---|---|
| **IaaS** | [OpenTofu (`tofu/`)](../../tofu/) | Se comunica con la API de nube (**AWS**, **GCP** u **OCI**) para crear VPCs/VCNs, firewalls perimetrales de nube, instancias, IPs estáticas y el usuario inicial administrativo vía `cloud-init`. No aplica a servidores físicos propios. |
| **Sistema Operativo** | [Ansible (`ansible/`)](../../ansible/) | Es agnóstico del proveedor. Se conecta vía SSH a cualquier servidor Linux (nube u on-premise), aplica hardening (`sysctl`, UFW, Fail2Ban, SSH, `journald`, `limits.d`, `needrestart`), configura swap, instala Docker y despliega el proxy perimetral según el grupo de inventario. |
| **Firewall L3/L4** | Cloud FW + UFW | Security Groups (AWS EC2), Public Ports (AWS Lightsail), Cloud Firewall (GCP) o NSG (OCI) filtran el tráfico antes de llegar a la VM (neutralizando el bypass de `iptables` de Docker), mientras UFW refuerza el filtrado local. En `onprem` se complementa con el firewall de red local. |
| **Proxy Inverso L7** | `traefik_bootstrap` o `nginx_edge` | `traefik_bootstrap` resuelve escenarios 100% Docker con descubrimiento por etiquetas y ACME automático; `nginx_edge` resuelve escenarios híbridos que sirven SPAs estáticas desde `/opt/www` junto con `proxy_pass` hacia contenedores Docker en `web_gateway`. |
| **Cargas de Trabajo** | [Docker Compose (`workloads/`)](../../workloads/) | Ejecuta y aísla los contenedores de aplicación y bases de datos con restricciones de capacidades, memoria, procesos y redes internas. |
