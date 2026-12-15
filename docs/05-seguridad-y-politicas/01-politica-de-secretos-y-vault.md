# 01 — Política de Secretos, Ansible Vault y Exclusiones Git

[Volver al Índice General](../00-indice-general.md) | [Anterior: Workloads y Proxies Edge](../04-cargas-de-trabajo-y-edge/02-workloads-y-proxies-edge.md) | [Siguiente: Hardening Perimetral y CI](02-hardening-perimetral-y-ci.md)

---

## 1. Principio Fundamental: Cero Secretos en Repositorio

Ninguna contraseña, token de API, clave privada SSH, certificado privado TLS o archivo `.env` real puede ser versionado en Git. Toda credencial sensible se gestiona por una de estas tres vías:
1. **Cifrada con Ansible Vault** (`--vault-id`) si reside en el árbol de Git.
2. **Inyectada en tiempo de ejecución** mediante secretos de CI/CD o archivos `.env` creados directamente en el servidor con permisos `0600`.
3. **Almacenada en un backend remoto cifrado** en el caso del estado de OpenTofu (`.tfstate`).

---

## 2. Gestión de Secretos con Ansible Vault Multi-ID

Para evitar que una clave de descifrado de un contexto acceda a otro, se mantienen identidades independientes:

```mermaid
flowchart LR
    Op["Operador / CI"] --> K1["~/.vault-work"]
    Op --> K2["~/.vault-entrepreneurship"]
    Op --> K3["~/.vault-personal"]

    K1 -->|Descifra solo| V1["inventories/work/*/group_vars/all.yaml"]
    K2 -->|Descifra solo| V2["inventories/entrepreneurship/prod/group_vars/all.yaml"]
    K3 -->|Descifra solo| V3["inventories/{personal,onprem}/prod/group_vars/all.yaml"]
```

```bash
ansible-vault encrypt_string 'contrasena_real' --name 'db_password' --vault-id work@~/.vault-work
```

Las llaves de bóveda locales (`~/.vault-*`) nunca se guardan dentro del repositorio.

---

## 3. Protección del Estado de OpenTofu (`.tfstate`)

> [!CAUTION]
> Los archivos `.tfstate` contienen atributos sensibles y topología de red en texto plano. Están bloqueados en `.gitignore` y deben residir en almacenamiento remoto cifrado.

* **AWS (`work/*`, `personal/aws-prod`, `entrepreneurship/prod`):** S3 con `encrypt = true` y bloqueo nativo `use_lockfile = true` (OpenTofu >= 1.10).
* **GCP (`personal/gcp-prod`):** Google Cloud Storage (GCS).
* **OCI (`personal/oci-prod`):** OCI Object Storage compatible con S3.

---

## 4. Auditoría de Exclusiones en [`.gitignore`](../../.gitignore)

| Patrón Bloqueado | Categoría | Riesgo Mitigado |
|---|---|---|
| `*.tfstate*` | OpenTofu | Exposición de secretos y topología de red en texto plano |
| `*.tfvars`, `*.tfvars.json` | OpenTofu | Fuga de llaves SSH, tokens y parámetros privados |
| `tfplan`, `*.tfplan` | OpenTofu | Fuga de planes binarios con variables sensibles |
| `.vault-pass*`, `*.vault-key` | Ansible | Fuga de claves maestras de descifrado de bóvedas |
| `*.pem`, `*.key`, `id_rsa*`, `id_ed25519*` | Criptografía | Fuga de llaves privadas SSH y certificados TLS |
| `*credentials*.json`, `service-account*.json`, `gcp-key*.json`, `oci_api_key*` | Nube (GCP / OCI) | Fuga de credenciales JSON de Service Accounts y llaves API |
| `.env`, `.env.*` (excepto `.env.example`) | Runtimes | Fuga de variables de entorno y contraseñas de bases de datos |
| `workloads/**/acme.json` | Edge | Exposición de certificados y llaves privadas de Let's Encrypt |
