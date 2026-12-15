# 01 — Runbook de Puesta en Producción (Arranque Inicial)

[Volver al Índice General](../00-indice-general.md) | [Anterior: Hardening Perimetral y CI](../05-seguridad-y-politicas/02-hardening-perimetral-y-ci.md) | [Siguiente: Pasos Futuros (Fase 2)](02-pasos-futuros-fase-2.md)

---

## 1. Secuencia Estándar de Aprovisionamiento (Entorno Nuevo)

Este procedimiento cubre la puesta en marcha limpia de un entorno desde cero (tomando como referencia `entrepreneurship/prod` en AWS Lightsail + Nginx Edge; para `personal` o `work` reemplazar las rutas de entorno e inventario).

### Paso 1 — Preparar Backend Remoto y Variables de OpenTofu
1. Crear el bucket S3 de estado remoto (con cifrado AES-256/KMS y versionado habilitado) si aún no existe (ej. `jorgedoicela-entrepreneurship-tfstate`).
2. Copiar la plantilla de variables y completar con una llave pública SSH `ssh-ed25519`:
   ```bash
   cd tofu/environments/entrepreneurship/prod
   cp terraform.example.tfvars terraform.tfvars
   ```
3. Aplicar la infraestructura IaaS y registrar la IP pública resultante:
   ```bash
   export AWS_PROFILE="entrepreneurship"
   tofu init
   tofu plan -out=tfplan
   tofu apply tfplan
   tofu output
   ```

### Paso 2 — Actualizar Inventario y Ejecutar Hardening Base con Ansible
1. Registrar la `public_ipv4` devuelta por OpenTofu en [`ansible/inventories/entrepreneurship/prod/hosts.yaml`](../../ansible/inventories/entrepreneurship/prod/hosts.yaml).
2. Instalar colecciones y verificar conectividad SSH:
   ```bash
   cd ansible
   ansible-galaxy collection install -r requirements.yml
   ansible -i inventories/entrepreneurship/prod/hosts.yaml all -m ping
   ```
3. Ejecutar el playbook maestro (aplica `swap`, `base_hardening`, `docker` y `nginx_edge` / `traefik_bootstrap`):
   ```bash
   ansible-playbook -i inventories/entrepreneurship/prod/hosts.yaml playbooks/site.yaml
   ```

### Paso 3 — Configurar TLS Real y Cloudflare mTLS (Entornos con `nginx_edge`)
1. Generar un **Cloudflare Origin Certificate** para el dominio (ej. `doicela.dev`, `*.doicela.dev`) y configurar Cloudflare SSL/TLS en modo **Full (Strict)**.
2. Desplegar el certificado en `/opt/nginx-edge/certs/origin.crt` (`0644`) y `/opt/nginx-edge/certs/origin.key` (`0600`), o inyectarlos cifrados mediante Ansible Vault con `nginx_edge_tls_cert_content` y `nginx_edge_tls_key_content`.
3. Activar **Authenticated Origin Pulls** en el panel de Cloudflare y habilitar `nginx_edge_cloudflare_mtls: true` en [`group_vars/all.yaml`](../../ansible/inventories/entrepreneurship/prod/group_vars/all.yaml).
4. Aplicar solo el rol de Nginx:
   ```bash
   ansible-playbook -i inventories/entrepreneurship/prod/hosts.yaml playbooks/site.yaml --tags nginx
   ```

### Paso 4 — Crear Secretos `.env` y Desplegar Cargas de Trabajo
1. Crear los archivos `.env` de cada workload directamente en el servidor (ej. `/opt/workloads/postgres/.env` y `/opt/workloads/api-dotnet/.env`) tomando como base sus respectivos `.env.example`.
2. Desplegar primero las dependencias internas (PostgreSQL) y luego las aplicaciones:
   ```bash
   cd ansible
   ansible-playbook -i inventories/entrepreneurship/prod/hosts.yaml playbooks/deploy-apps.yaml \
     -e workload_name=postgres \
     -e workload_src=../workloads/entrepreneurship/apps/postgres

   ansible-playbook -i inventories/entrepreneurship/prod/hosts.yaml playbooks/deploy-apps.yaml \
     -e workload_name=api-dotnet \
     -e workload_src=../workloads/entrepreneurship/apps/api-dotnet
   ```
3. Para sitios SPA estáticos en `nginx_edge`, sincronizar el directorio compilado (`dist/`) hacia `/opt/www/<root_subdir>/` mediante `rsync`.

---

## 2. Lista de Verificación Post-Despliegue

Ejecutar en el servidor tras finalizar el Paso 4:

```bash
# 1. Verificar Fail2Ban y tabla nftables activa (0 errores en /var/log/fail2ban.log)
sudo fail2ban-client status sshd
sudo nft list tables

# 2. Verificar firewall UFW y guardia IMDS (si block_cloud_imds_non_root: true)
sudo ufw status verbose
sudo systemctl status infra-imds-guard.service

# 3. Verificar sysctl efectivo sobre la interfaz activa
sudo sysctl net.ipv4.conf.all.rp_filter net.ipv4.tcp_rfc1337 kernel.kptr_restrict

# 4. Verificar permisos estrictos de secretos y estado de contenedores
sudo ls -la /opt/workloads/*/ /opt/nginx-edge/certs/
docker ps --format "table {{.Names}}\t{{.Status}}"
```
