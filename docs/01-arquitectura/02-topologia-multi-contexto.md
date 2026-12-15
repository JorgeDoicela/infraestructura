# 02 — Topología Multi-Contexto y Matriz de Ambientes

[Volver al Índice General](../00-indice-general.md) | [Anterior: Visión General y Capas](01-vision-general-y-capas.md) | [Siguiente: Módulos Multi-Cloud OpenTofu](../02-aprovisionamiento-tofu/01-modulos-multi-cloud.md)

---

## 1. Separación por Contextos

Para evitar la fragmentación de repositorios sin comprometer el aislamiento entre entornos, la infraestructura se divide en contextos independientes que comparten únicamente los módulos reutilizables de [`tofu/modules/`](../../tofu/modules/) y [`ansible/roles/`](../../ansible/roles/):

```mermaid
flowchart LR
    subgraph "Contexto: Proyectos Personales y On-Premise"
        P_Tofu["tofu/environments/personal/{aws-prod,gcp-prod,oci-prod}"]
        P_Ansible["ansible/inventories/{personal,onprem}/prod"]
        P_Workloads["workloads/personal/apps"]
        P_Vault["Vault ID: personal"]
    end

    subgraph "Contexto: Emprendimiento (AWS Lightsail)"
        E_Tofu["tofu/environments/entrepreneurship/prod"]
        E_Ansible["ansible/inventories/entrepreneurship/prod"]
        E_Workloads["workloads/entrepreneurship/apps"]
        E_Vault["Vault ID: entrepreneurship"]
    end

    subgraph "Contexto: Trabajo (Corporativo - AWS)"
        W_Tofu["tofu/environments/work/{staging,prod}"]
        W_Ansible["ansible/inventories/work/{staging,prod}"]
        W_Workloads["workloads/work/{staging,prod,local}"]
        W_Vault["Vault ID: work"]
    end

    Shared_Modules["Modulos Reutilizables: tofu/modules/{aws,gcp,oci}/* y ansible/roles/*"]
    Shared_Modules --> P_Tofu
    Shared_Modules --> E_Tofu
    Shared_Modules --> W_Tofu
    Shared_Modules --> P_Ansible
    Shared_Modules --> E_Ansible
    Shared_Modules --> W_Ansible
```

---

## 2. Matriz Comparativa de Contextos

| Parámetro | Proyectos Personales (`personal` / `onprem`) | Emprendimiento (`entrepreneurship`) | Trabajo (`work`) |
|---|---|---|---|
| **Ambientes Soportados** | Nube (`aws-prod`, `gcp-prod`, `oci-prod`) y físico (`onprem/prod`) | Producción (`prod`) en AWS Lightsail | Producción (`prod`), Staging (`staging`) en AWS y Local (`local`) |
| **Identidad de Cifrado** | `personal` (`--vault-id personal@...`) | `entrepreneurship` (`--vault-id entrepreneurship@...`) | `work` (`--vault-id work@...`) |
| **Usuario SSH / Edge** | `deploy` / Traefik (`edge_servers`) | `admin` / Nginx Edge (`nginx_edge_servers`) | `deploy` / Traefik (`edge_servers`) |
| **Dominio y Certificados** | Dominios personales (ej. `personal.dev`) | `doicela.dev` (Cloudflare Full + Origin Cert / mTLS opcional en Nginx) | Dominios corporativos (ej. `empresa.com`) |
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
| **Red y Exposición** | `127.0.0.1` (puertos locales 5432, 6379, etc.) | AWS Security Group + UFW + Traefik TLS | AWS Security Group + UFW + Traefik TLS |
| **Políticas de Almacenamiento** | Volúmenes locales efímeros | EBS `gp3` cifrado | EBS `gp3` cifrado + protección contra terminación activa por defecto |
