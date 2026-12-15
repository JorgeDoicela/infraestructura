# Infraestructura como Código (IaC) — Flota de Servidores y Entornos de Desarrollo

Plataforma declarativa de **Infraestructura como Código (IaC)**, **Gestión de Configuración** y **GitOps** para el aprovisionamiento, hardening y despliegue de cargas de trabajo tanto en entornos corporativos (producción, staging y local para desarrolladores) como en proyectos personales.

El sistema implementa el estándar de la industria desacoplando responsabilidades:
* **Aprovisionamiento IaaS Multi-Cloud:** OpenTofu con módulos desacoplados para **AWS**, **Google Cloud (GCP)** y **Oracle Cloud (OCI)** bajo un contrato unificado de salidas.
* **Soporte On-Premise / Bare-Metal:** Servidores físicos propios entran directamente en la capa de Ansible sin depender de OpenTofu.
* **Gestión de Configuración y Hardening:** Ansible (automatización *agentless* vía SSH con soporte multi-bóveda).
* **Gestión de Cargas de Trabajo:** Docker Compose bajo el principio del *Host Inmaculado*.
* **Tráfico Perimetral y Terminación TLS:** Traefik v3 (`edge_servers`) con auto-renovación Let's Encrypt o Nginx Edge (`nginx_edge_servers`) para servir sitios estáticos SPA desde `/opt/www` junto con proxy inverso hacia contenedores Docker.
* **Pila Local para Desarrolladores:** Entorno autocontenido 100% open source (PostgreSQL 18, Valkey 9.0, RabbitMQ 4, RustFS S3, Mailpit).

---

## 1. Requisitos Previos y Compatibilidad de Entorno

* **Sistema Operativo:** Linux (Debian/Ubuntu, Arch, Fedora) o macOS / Windows con WSL2.
* **Herramientas de Operación Local:**
  * Git >= 2.40
  * Docker Engine >= 26.0 y Docker Compose Plugin >= 2.27
  * Make (para comandos rápidos de desarrollo)
* **Herramientas para Gestión de Servidores Remotos (DevOps / SysAdmin):**
  * OpenTofu >= 1.12.0 (CI en `1.13.11`)
  * Ansible Core >= 2.17 (con Python >= 3.12)
  * Cliente OpenSSH con soporte para llaves `Ed25519`

---

## 2. Inicio Rápido (Quickstart en 3 Pasos)

### Paso A: Clonar el repositorio
```bash
git clone git@github.com:JorgeDoicela/infraestructura.git
cd infraestructura
```

### Paso B: Levantar la pila de desarrollo local (Para Desarrolladores)
Si tu objetivo es programar y necesitas bases de datos y colas locales:
```bash
cd workloads/work/local
# Pila completa (por defecto: full)
make dev-up
# O solo un perfil ligero (ej. PostgreSQL 18 + Valkey 9.0)
make dev-up PROFILE=core
```
Los servicios estarán disponibles de inmediato en `127.0.0.1` (`5432` para PostgreSQL 18, `6379` para Valkey 9.0, `15672` para RabbitMQ UI, `9001` para consola RustFS S3, `8025` para Mailpit).

### Paso C: Aprovisionar o Configurar Servidores Remotos (Nube o Servidor Propio)
Si despliegas en nube (ejemplo: AWS en `personal/aws-prod`; aplica igual para `gcp-prod`, `oci-prod` o `work/*`):
```bash
# 1. Aprovisionar infraestructura con OpenTofu (AWS)
cd tofu/environments/personal/aws-prod
cp terraform.example.tfvars terraform.tfvars
# Editar terraform.tfvars con tu llave SSH publica real y autenticar (aws configure / AWS_PROFILE)
tofu init && tofu plan -out=tfplan && tofu apply tfplan

# 2. Instalar colecciones de Ansible y endurecer el servidor (nube u on-premise)
cd ../../../../ansible
ansible-galaxy collection install -r requirements.yml
ansible-playbook -i inventories/personal/prod/hosts.yaml playbooks/site.yaml \
  --vault-id personal@~/.vault-personal

# Para tu servidor fisico propio (sin paso OpenTofu):
ansible-playbook -i inventories/onprem/prod/hosts.yaml playbooks/site.yaml \
  --vault-id personal@~/.vault-personal
```

---

## 3. Comandos Principales y Ciclo de Vida del Software

| Área / Contexto | Comando | Descripción Técnica |
|---|---|---|
| **Local (Devs)** | `cd workloads/work/local && make dev-up` | Inicia todos los servicios (`PROFILE=full` por defecto: PostgreSQL 18, Valkey 9.0, RabbitMQ 4, RustFS, Mailpit). |
| **Local (Devs)** | `cd workloads/work/local && make dev-up PROFILE=core` | Inicia un perfil selectivo (`core`, `messaging`, `storage`, `mail`, `full`; combinables con comillas). |
| **Local (Devs)** | `cd workloads/work/local && make dev-down` | Detiene los contenedores locales sin perder datos persistidos. |
| **Local (Devs)** | `cd workloads/work/local && make dev-clean` | Detiene y elimina contenedores y volúmenes locales a estado cero. |
| **Local (Devs)** | `cd workloads/work/local && make dev-logs` | Muestra los registros combinados en tiempo real. |
| **IaaS (Tofu)** | `tofu fmt -check -recursive tofu/` | Verifica el formato estricto de todos los archivos HCL. |
| **IaaS (Tofu)** | `tofu plan -out=tfplan` | Calcula la diferencia entre el estado actual y el código declarado. |
| **IaaS (Tofu)** | `tofu apply tfplan` | Aplica los cambios aprobados contra la API del proveedor de nube. |
| **SO (Ansible)** | `ansible-galaxy collection install -r requirements.yml` | Instala las colecciones requeridas (`ansible.posix`, `community.general`, `community.docker`). |
| **SO (Ansible)** | `ansible -i <inventario> all -m ping` | Verifica la conectividad SSH y el intérprete Python en los servidores. |
| **SO (Ansible)** | `ansible-playbook -i <inventario> playbooks/site.yaml` | Ejecuta capa base en `all`, Traefik en `edge_servers` y Nginx Edge en `nginx_edge_servers` (soporta `--tags swap\|hardening\|docker\|traefik\|nginx`). |
| **Apps (Ansible)** | `ansible-playbook -i <inventario> playbooks/deploy-apps.yaml -e workload_name=<app> -e workload_src=<ruta>` | Sincroniza y despliega un stack Docker Compose en `/opt/workloads/<app>`. |

---

## 4. Estructura Macro del Directorio

```text
infraestructura/
├── README.md                           # Documentacion principal y guia rapida (este archivo)
├── LICENSE                             # Licencia propietaria (Todos los derechos reservados)
├── .gitignore                          # Exclusiones criticas de seguridad (.tfstate, secretos, llaves)
├── docs/                               # Biblioteca documental tecnica Docs-as-Code (carpetas modulares)
│   ├── 00-indice-general.md            # Catalogo maestro de la documentacion
│   ├── 01-arquitectura/                # Vision general, Host Inmaculado y topologia multi-contexto
│   ├── 02-aprovisionamiento-tofu/      # Modulos multi-cloud (AWS/GCP/OCI), ambientes y estado remoto
│   ├── 03-configuracion-ansible/       # Roles de hardening, inventarios, Vault IDs y operacion
│   ├── 04-cargas-de-trabajo-y-edge/    # Pila local de desarrollo, workloads Docker, Traefik y Nginx Edge
│   ├── 05-seguridad-y-politicas/       # Politica de secretos, defensa en profundidad y validacion CI
│   └── 06-operacion-y-hoja-de-ruta/    # Runbook de puesta en produccion y pasos futuros (Fase 2)
│
├── tofu/                               # Aprovisionamiento IaaS Multi-Cloud (OpenTofu)
│   ├── modules/                        # Modulos por proveedor con contrato unificado
│   │   ├── aws/{network,compute,lightsail} # AWS (EC2/VPC Debian 13, EBS gp3, IMDSv2 y Lightsail)
│   │   ├── gcp/{network,compute}       # GCP (VPC, Firewall, GCE Debian 13, Shielded VM)
│   │   └── oci/{network,compute}       # OCI (VCN, NSG, Compute Flex ARM/x86)
│   └── environments/                   # Ambientes organizados por contexto y nube
│       ├── entrepreneurship/           # Emprendimiento en AWS Lightsail (prod)
│       ├── personal/                   # Proyectos propios (aws-prod, gcp-prod, oci-prod)
│       └── work/                       # Entornos corporativos en AWS
│           ├── staging/                # Pre-produccion en AWS
│           └── prod/                   # Produccion corporativa en AWS
│
├── ansible/                            # Configuracion de SO y Hardening (100% agnostico)
│   ├── ansible.cfg                     # Optimizacion SSH multiplexing y tuberias
│   ├── .ansible-lint                   # Politica de lint para variables compartidas de inventario
│   ├── requirements.yml                # Colecciones Ansible requeridas (posix, general, docker)
│   ├── playbooks/                      # Playbooks maestros (site.yaml, deploy-apps.yaml)
│   ├── roles/                          # Roles modulares (swap, base_hardening, docker, traefik_bootstrap, nginx_edge)
│   └── inventories/                    # Inventarios aislados por contexto
│       ├── entrepreneurship/prod/      # Emprendimiento (AWS Lightsail, usuario admin, Nginx Edge)
│       ├── personal/prod/              # Servidores personales en nube (AWS / GCP / OCI)
│       ├── onprem/prod/                # Servidor fisico propio (bare-metal / LAN / VPN)
│       └── work/                       # Inventarios corporativos (staging, prod)
│
├── workloads/                          # Cargas de trabajo en contenedores (Docker Compose)
│   ├── entrepreneurship/               # Cargas fullstack del emprendimiento (apps/{postgres,api-dotnet})
│   ├── personal/                       # Aplicaciones propias aisladas (apps/)
│   └── work/                           # Cargas corporativas y pila local
│       ├── staging/                    # Compose stacks para staging
│       ├── prod/                       # Compose stacks para produccion
│       └── local/                      # Pila local (Postgres 18, Valkey 9.0, RabbitMQ 4, RustFS, Mailpit)
│
└── .github/
    └── workflows/
        └── ci.yaml                     # Pipeline CI (yamllint, ansible-lint, compose, tofu validate, gitleaks)
```

---

## 5. Puntero a la Documentación Técnica Detallada (Docs-as-Code)

Para profundizar en el diseño arquitectónico, contratos de red, parámetros de entrada de módulos y runbooks operacionales, consultar el catálogo técnico centralizado:

**[Documentación Técnica Completa](docs/00-indice-general.md)**

Módulos cubiertos en `docs/`:
1. `01-arquitectura/`: Visión general, Host Inmaculado, capas y topología multi-contexto.
2. `02-aprovisionamiento-tofu/`: Módulos HCL multi-cloud (AWS, GCP, OCI), ambientes y estado remoto.
3. `03-configuracion-ansible/`: Catálogo de roles de hardening, inventarios, Vault Multi-ID y operación.
4. `04-cargas-de-trabajo-y-edge/`: Entorno local de desarrollo, workloads Docker, Traefik v3 y Nginx Edge.
5. `05-seguridad-y-politicas/`: Política de secretos, defensa en profundidad y controles de CI/CD.
6. `06-operacion-y-hoja-de-ruta/`: Runbook de puesta en producción y pasos futuros planificados (Fase 2).

---

## 6. Seguridad de Secretos y Licencia

* **Cero Secretos en Repositorio:** Toda variable sensible debe residir cifrada con Ansible Vault (`--vault-id`) o ser inyectada mediante variables de entorno en el pipeline de despliegue.
* **Archivos de Estado:** Los archivos `.tfstate` están estrictamente excluidos por el archivo `.gitignore` y deben residir en un backend remoto cifrado (AWS S3, GCS u OCI Object Storage).
* **Licencia:** Propietaria — Todos los derechos reservados. Prohibida su copia, modificación, redistribución o uso sin autorización expresa por escrito. Ver [LICENSE](LICENSE).
