# 02 — Ambientes OpenTofu y Gestión de Estado Remoto

[Volver al Índice General](../00-indice-general.md) | [Anterior: Módulos Multi-Cloud](01-modulos-multi-cloud.md) | [Siguiente: Roles y Hardening Ansible](../03-configuracion-ansible/01-roles-y-hardening-so.md)

---

## 1. Ambientes Implementados ([`tofu/environments/`](../../tofu/environments/))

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

## 2. Gestión de Estado Remoto (`tfstate`)

> [!CAUTION]
> El estado de OpenTofu **nunca debe comitearse a Git**. Está bloqueado en [`.gitignore`](../../.gitignore).

Cada entorno incluye un bloque `backend` configurado según el proveedor:
* **AWS (`work/*`, `personal/aws-prod`, `entrepreneurship/prod`):** `backend "s3"` con cifrado (`encrypt = true`) y bloqueo nativo `use_lockfile = true` (OpenTofu >= 1.10, sin DynamoDB). En `entrepreneurship/prod` está habilitado por defecto contra `jorgedoicela-entrepreneurship-tfstate`.
* **GCP (`personal/gcp-prod`):** `backend "gcs"` en Google Cloud Storage.
* **OCI (`personal/oci-prod`):** `backend "s3"` apuntando al endpoint S3-compatible de OCI Object Storage.

---

## 3. Procedimiento Operativo de Despliegue

Ejemplo para **AWS** (`entrepreneurship/prod`, `work/staging` o `personal/aws-prod`):

```bash
# 1. Autenticar con AWS CLI (perfil IAM dedicado, no usuario root)
export AWS_PROFILE="mi-perfil-aws"

# 2. Navegar al entorno objetivo
cd tofu/environments/entrepreneurship/prod

# 3. Crear archivo local de variables (ignorado por Git) y asignar llave SSH Ed25519 real
cp terraform.example.tfvars terraform.tfvars

# 4. Inicializar, planificar y aplicar
tofu init
tofu plan -out=tfplan
tofu apply tfplan
```

Para **GCP** utilizar `gcloud auth application-default login` en `tofu/environments/personal/gcp-prod`, y para **OCI** configurar `~/.oci/config` en `tofu/environments/personal/oci-prod`.
