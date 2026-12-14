# 06 — Seguridad, Políticas de Secretos y Cumplimiento

[Volver al Índice General](00-indice-general.md) | [Anterior: Cargas de Trabajo y Edge](05-cargas-de-trabajo-y-edge.md)

---

## 1. Principio Fundamental: Cero Secretos en Repositorio

En este proyecto rige una directriz estricta e inviolable: **ninguna contraseña, token de API, clave privada SSH o archivo de credenciales en texto plano puede ser comiteado en el repositorio Git**.

Cualquier credencial sensible debe ser gestionada mediante una de las tres vías seguras:
1. **Cifrada con Ansible Vault** si reside dentro del árbol de Git.
2. **Inyectada en tiempo de ejecución** mediante variables de entorno en pipelines de CI/CD (GitHub Actions Secrets).
3. **Almacenada en un backend remoto cifrado** en el caso del estado de OpenTofu (`.tfstate`).

---

## 2. Gestión de Secretos con Ansible Vault Multi-ID

Para evitar que un desarrollador con acceso al contexto personal pueda descifrar secretos corporativos (o viceversa), se implementa un modelo de identidades de cifrado múltiples:

```mermaid
flowchart LR
    Dev["Operador / CI"] --> Key1["Clave: ~/.vault-work"]
    Dev --> Key2["Clave: ~/.vault-personal"]

    Key1 -->|Descifra solo| VaultWork["Variables en work/*/group_vars/all.yaml"]
    Key2 -->|Descifra solo| VaultPers["Variables en {personal,onprem}/prod/group_vars/all.yaml"]
```

### Reglas de Operación con Vault
* Las contraseñas de las bóvedas nunca se guardan en el repositorio. Se configuran mediante archivos locales ignorados por Git (`~/.vault-work`, `~/.vault-personal`) o la variable de entorno `ANSIBLE_VAULT_PASSWORD_FILE`.
* Toda variable secreta se cifra mediante formato de cadena individual:
  ```bash
  ansible-vault encrypt_string 'contrasena_real' --name 'db_password' --vault-id work@~/.vault-work
  ```
* El resultado es un bloque seguro AES-256 que puede versionarse sin peligro en Git:
  ```yaml
  db_password: !vault |
            $ANSIBLE_VAULT;1.2;AES256;work
            31343732626231646231343936616461663435373333333830303865326535313936316238356163
  ```

---

## 3. Protección del Estado de OpenTofu (`.tfstate`)

Los archivos `.tfstate` contienen un mapa detallado de la infraestructura creada y, frecuentemente, valores sensibles en texto plano devueltos por la API del proveedor.

> [!CAUTION]
> El estado de OpenTofu nunca debe almacenarse localmente en repositorios públicos.
* Está bloqueado en `.gitignore` mediante reglas que cubren `*.tfstate`, `*.tfstate.*` y `*.tfstate.backup`.
* En producción se utiliza un backend remoto cifrado según el proveedor: **AWS S3** con bloqueo nativo (`use_lockfile = true`, OpenTofu >= 1.10), **Google Cloud Storage (GCS)** u **OCI Object Storage**.

---

## 4. Auditoría de Exclusiones en `.gitignore`

El archivo [`.gitignore`](../.gitignore) implementa una política de defensa en profundidad:

| Patrón Bloqueado | Categoría | Riesgo Mitigado |
|---|---|---|
| `*.tfstate*` | OpenTofu | Exposición de secretos y topología de red en texto plano |
| `*.tfvars`, `*.tfvars.json` | OpenTofu | Fuga de tokens de API y contraseñas de entrada |
| `tfplan`, `*.tfplan` | OpenTofu | Fuga de planes binarios con variables sensibles y estado en texto plano |
| `.vault-pass*`, `*.vault-key` | Ansible | Fuga de la clave maestra de descifrado de las bóvedas |
| `*.pem`, `*.key`, `id_rsa*`, `id_ed25519*` | Criptografía | Fuga de llaves privadas SSH y certificados TLS |
| `*credentials*.json`, `service-account*.json`, `gcp-key*.json`, `oci_api_key*` | Nube (GCP / OCI) | Fuga de credenciales JSON de Service Accounts y llaves API de OCI |
| `.env`, `.env.*` (excepto `.env.example`) | Runtimes | Fuga de variables de entorno locales de bases de datos |
| `workloads/**/acme.json` | Edge | Exposición de certificados y llaves privadas TLS de Let's Encrypt |

---

## 5. Endurecimiento de Seguridad en Servidores (Host Hardening)

La seguridad perimetral y del sistema operativo se implementa mediante defensa en profundidad combinando los módulos de red en [`tofu/modules/`](../tofu/modules/) y [`ansible/roles/base_hardening`](../ansible/roles/base_hardening):

1. **Firewall Perimetral en Nube (AWS Security Group / Lightsail Public Ports / GCP Firewall / OCI NSG):**
   * Filtra el tráfico entrante antes de que alcance la instancia virtual, neutralizando el comportamiento por defecto de Docker que inserta reglas en `iptables` por delante de UFW.
   * Permite únicamente el puerto SSH configurado (restringible por `ssh_allowed_cidrs`), `80/tcp` y `443/tcp`. En servidores físicos propios se complementa con el router/firewall de la red local.
2. **Endurecimiento de SSH (`/etc/ssh/sshd_config.d/00-infra-hardening.conf`):**
   * Drop-in con prioridad `00` para prevalecer sobre las configuraciones de `cloud-init` en Debian 13 / Ubuntu 26.04, validado con `sshd -t` (incluyendo override automático de `ssh.socket` en Ubuntu si se configura un puerto personalizado).
   * `Port {{ ssh_port }}`: Sincroniza el puerto de escucha con las reglas de firewall.
   * `PermitRootLogin no`: Impide el acceso directo como superusuario; la administración se realiza mediante el usuario configurado en `deploy_user` (ej. `deploy` o `admin`).
   * `PasswordAuthentication no`, `KbdInteractiveAuthentication no` y `PubkeyAuthentication yes`: Obliga al uso exclusivo de llaves criptográficas SSH.
   * `X11Forwarding no`, `MaxAuthTries 3`, `AllowAgentForwarding no`: Reducen la superficie de ataque.
3. **Cortafuegos Local (UFW):**
   * Política entrante `deny` y saliente `allow`.
   * Regla `limit` aplicada **exclusivamente** al puerto SSH para mitigar intentos repetitivos.
   * Regla `allow` sobre `80/tcp` y `443/tcp` aplicada únicamente a servidores de los grupos `edge_servers` o `nginx_edge_servers` (`ufw_allow_web`).
4. **Defensa contra Fuerza Bruta (`fail2ban`), Parches Automáticos y `sysctl`:**
   * `/etc/apt/apt.conf.d/20auto-upgrades` activa `unattended-upgrades` de forma periódica.
   * `/etc/fail2ban/jail.local` habilita el jail `[sshd]` con `backend = systemd` (compatible con Debian 13 + `journald`).
   * `/etc/sysctl.d/99-infra-hardening.conf` activa `tcp_syncookies`, `rp_filter` (`1` por defecto; `2` en `onprem` para VPNs) y bloquea redirecciones ICMP.
5. **Aislamiento del Socket Docker y Control de Logs:**
   * Traefik no monta directamente `/var/run/docker.sock`; consulta la API en modo solo lectura vía `docker-socket-proxy` en una red interna.
   * `/etc/docker/daemon.json` habilita `"live-restore": true` y limita los registros por contenedor (`50m x 3` o `100m x 5`).
6. **Validación Continua en CI/CD:**
   * [`.github/workflows/ci.yaml`](../.github/workflows/ci.yaml) ejecuta `yamllint`, `ansible-playbook --syntax-check`, `ansible-lint`, `docker compose config`, `tofu fmt -check`, `tofu validate` y escaneo de secretos con `gitleaks` bajo permisos de solo lectura (`contents: read`).
