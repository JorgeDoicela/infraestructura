# 02 — Aprovisionamiento Multi-Cloud con OpenTofu (AWS, GCP y OCI)

[Volver al Índice General](00-indice-general.md) | [Anterior: Arquitectura General](01-arquitectura-general.md) | [Siguiente: Configuración con Ansible](03-gestion-configuracion-ansible.md)

---

## 1. Rol de OpenTofu y Estrategia Multi-Cloud

OpenTofu cumple la función exclusiva de **Infraestructura como Código (IaaS)** para los entornos en nube pública (**AWS**, **Google Cloud** y **Oracle Cloud Infrastructure**).

En lugar de mezclar condicionales de distintos proveedores en un mismo módulo, cada nube dispone de sus propios módulos nativos (`network` y `compute`) bajo `tofu/modules/<proveedor>/`, exponiendo todos el **mismo contrato de salidas** (`server_id`, `server_name`, `public_ipv4`, `private_ipv4`, `status`) y aprovisionando el usuario `deploy` vía `cloud-init`.

> [!IMPORTANT]
> Los **servidores físicos propios (On-Premise)** no pasan por OpenTofu: se gestionan directamente desde Ansible mediante `ansible/inventories/onprem/prod/`.

---

## 2. Catálogo de Módulos por Proveedor (`tofu/modules/`)

### A. AWS (`tofu/modules/aws/`) — Proveedor Principal
* **`network`:** Crea VPC, subred pública, Internet Gateway (exportado como `internet_gateway_id`), tabla de rutas y `aws_security_group` (SSH restringible por `ssh_allowed_cidrs` — obligatorio sin valor por defecto en `work/prod` — y `80/tcp`, `443/tcp` parametrizables mediante `web_allowed_cidrs` para restringir a rangos de Cloudflare si aplica).
* **`compute`:** Consulta dinámicamente la AMI oficial más reciente de **Debian 13** (`owners = ["136693071363"]`, soporta `amd64` y `arm64` Graviton), asigna una **IP elástica fija (`aws_eip`)** con dependencia explícita sobre `module.network`, fuerza **IMDSv2** (`http_tokens = "required"`, `imds_hop_limit = 1` por defecto para aislar contenedores Docker), cifra el volumen raíz **EBS `gp3`**, aplica `lifecycle.ignore_changes = [ami]` y soporta protección contra terminación (`enable_delete_protection`).
* **`lightsail`:** Aprovisiona una instancia AWS Lightsail (`debian_13`, plan `small_3_0` Dual-Stack por defecto), par de llaves SSH (`aws_lightsail_key_pair`), IPv4 estática adjunta (`aws_lightsail_static_ip` cuando `ip_address_type != "ipv6"`), reglas de puertos públicos (`22`, `80`, `443` parametrizables mediante `ssh_allowed_cidrs`, `ssh_allowed_ipv6_cidrs`, `web_allowed_cidrs` y `web_allowed_ipv6_cidrs`) y script bash de arranque (`user_data`) para el usuario administrativo configurado en `deploy_user` (con home en `0750` y `sudoers` validado con `visudo -cf`). Exporta `server_id`, `server_arn`, `server_name`, `public_ipv4`, `public_ipv6` y `private_ipv4`.

### B. Google Cloud (`tofu/modules/gcp/`)
* **`network`:** Crea VPC personalizada (`auto_create_subnetworks = false`), subred y reglas `google_compute_firewall` (SSH mediante `ssh_allowed_cidrs` y `80/443` mediante `web_allowed_cidrs`) filtradas por etiqueta de red (`infra-edge`).
* **`compute`:** Reserva IP externa estática, despliega **Debian 13** (`debian-cloud/debian-13`) con **Shielded VM** (`secure_boot`, `vTPM`, `integrity_monitoring`), disco `pd-balanced`, endurecimiento de metadatos (`disable-legacy-endpoints = "TRUE"`, `serial-port-enable = "FALSE"`, `block-project-ssh-keys = "TRUE"`) y aprovisionamiento de llaves SSH para `deploy` mediante `metadata.ssh-keys` (`google-guest-agent`) junto con `user-data`.

### C. Oracle Cloud Infrastructure (`tofu/modules/oci/`)
* **`network`:** Crea VCN, Internet Gateway, Route Table, una Security List vacía (para anular la *Default Security List* abierta de OCI), subred pública y **Network Security Group (NSG)** como única fuente de reglas SSH (`ssh_allowed_cidrs`) y `80/443` (`web_allowed_cidrs`).
* **`compute`:** Soporta shapes flexibles (incluido **`VM.Standard.A1.Flex` ARM Always Free** y `VM.Standard.E4.Flex` x86) con deshabilitación de endpoints IMDS legacy (`instance_options.are_legacy_imds_endpoints_disabled = true`). Por defecto selecciona la imagen oficial estándar de **Canonical Ubuntu 26.04 LTS** excluyendo variantes `Minimal` mediante filtro `display_name`, y acepta `custom_image_ocid` si deseas importar una imagen personalizada de Debian 13. La IP pública asignada por `assign_public_ip = true` es efímera (a diferencia de la IP estática reservada en AWS y GCP).

> [!NOTE]
> En instancias Ubuntu de OCI, Oracle incluye reglas `iptables` por defecto en `/etc/iptables/rules.v4` que pueden filtrar los puertos 80/443 a nivel de SO. Al ejecutar Ansible, el rol `base_hardening` gestiona UFW; verifica que no queden reglas `REJECT` previas si abres tráfico web público en OCI.

### D. Contrato Unificado de Salidas (`compute/outputs.tf`)
Los tres proveedores (`aws`, `gcp` y `oci`) exportan exactamente el mismo contrato de salidas para mantener desacoplada la transición hacia Ansible:

| Salida | Descripción | AWS | GCP | OCI |
|---|---|---|---|---|
| `server_id` | Identificador único de la instancia | `aws_instance.this.id` | `google_compute_instance.this.instance_id` | `oci_core_instance.this.id` |
| `server_name` | Nombre asignado al nodo | `var.server_name` | `google_compute_instance.this.name` | `oci_core_instance.this.display_name` |
| `public_ipv4` | IPv4 pública fija/asignada | `aws_eip.this.public_ip` | `google_compute_address.this.address` | `oci_core_instance.this.public_ip` |
| `private_ipv4` | IPv4 privada en VPC/VCN | `aws_instance.this.private_ip` | `network_interface[0].network_ip` | `oci_core_instance.this.private_ip` |
| `status` | Estado de la instancia | `aws_instance.this.instance_state` | `google_compute_instance.this.current_status` | `oci_core_instance.this.state` |

---

## 3. Ambientes Implementados (`tofu/environments/`)

```text
tofu/environments/
├── entrepreneurship/               # Entorno de emprendimiento en AWS Lightsail
│   └── prod/                       # Lightsail small_3_0 Dual-Stack (Debian 13, backend S3 activo)
├── work/                           # Entornos corporativos en AWS
│   ├── staging/                    # EC2 t3.medium (Debian 13, 10.20.1.0/24)
│   └── prod/                       # EC2 t3.large (Debian 13, 10.30.1.0/24, delete protection)
└── personal/                       # Entornos personales multi-cloud
    ├── aws-prod/                   # AWS EC2 t4g.small ARM64 (Debian 13, 10.10.1.0/24)
    ├── gcp-prod/                   # GCP GCE e2-small (Debian 13, 10.40.1.0/24)
    └── oci-prod/                   # OCI VM.Standard.A1.Flex ARM (10.50.1.0/24)
```

Cada entorno incluye `main.tf`, `variables.tf`, `outputs.tf` y `terraform.example.tfvars` (plantilla versionada para copiar a `terraform.tfvars`, ignorado por Git).

---

## 4. Gestión de Estado Remoto (`tfstate`)

> [!CAUTION]
> El estado de OpenTofu **nunca debe comitearse a Git**. Está estrictamente bloqueado en `.gitignore`.

Cada entorno incluye un bloque `backend` listo para descomentar según el proveedor:
* **AWS (`work/*`, `personal/aws-prod`, `entrepreneurship/prod`):** `backend "s3"` con cifrado (`encrypt = true`) y bloqueo nativo `use_lockfile = true` (OpenTofu >= 1.10, sin DynamoDB). En `entrepreneurship/prod` está habilitado por defecto contra `jorgedoicela-entrepreneurship-tfstate`.
* **GCP (`personal/gcp-prod`):** `backend "gcs"` en Google Cloud Storage.
* **OCI (`personal/oci-prod`):** `backend "s3"` apuntando al endpoint S3-compatible de OCI Object Storage.

---

## 5. Procedimiento Operativo de Despliegue

Ejemplo para **AWS** (`work/staging` o `personal/aws-prod`):

```bash
# 1. Autenticar con AWS CLI (o perfil dedicado)
export AWS_PROFILE="mi-perfil-aws"

# 2. Navegar al entorno objetivo
cd tofu/environments/personal/aws-prod

# 3. Crear archivo local de variables (ignorado por Git) y asignar llave SSH real
cp terraform.example.tfvars terraform.tfvars

# 4. Inicializar, planificar y aplicar
tofu init
tofu plan -out=tfplan
tofu apply tfplan
```

Para **GCP** usa `gcloud auth application-default login` en `tofu/environments/personal/gcp-prod`, y para **OCI** configura `~/.oci/config` en `tofu/environments/personal/oci-prod`.
