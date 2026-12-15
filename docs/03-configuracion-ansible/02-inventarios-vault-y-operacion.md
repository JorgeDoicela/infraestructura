# 02 — Inventarios, Ansible Vault y Operación

[Volver al Índice General](../00-indice-general.md) | [Anterior: Roles y Hardening SO](01-roles-y-hardening-so.md) | [Siguiente: Entorno de Desarrollo Local](../04-cargas-de-trabajo-y-edge/01-entorno-local-desarrolladores.md)

---

## 1. Optimización de Conexión SSH (`ansible.cfg`)

Para reducir latencias por aperturas repetitivas de conexiones SSH, [`ansible/ansible.cfg`](../../ansible/ansible.cfg) implementa:
* **Pipelining:** Transfiere módulos Python por la tubería SSH en lugar de copiarlos a disco en el host remoto.
* **ControlMaster y ControlPersist:** Mantiene un socket SSH abierto durante 60 segundos para reutilizar el túnel entre tareas consecutivas.

---

## 2. Soporte Multi-Bóveda con Vault IDs

Para aislar secretos entre contextos, se utilizan **Vault IDs** independientes:

> [!IMPORTANT]
> Prohibido utilizar una única clave de cifrado compartida. Cada contexto opera con su propia identidad:
> * **Corporativo:** `work`
> * **Emprendimiento:** `entrepreneurship`
> * **Personal / On-Premise:** `personal`

```bash
# Cifrado de cadenas individuales por contexto:
ansible-vault encrypt_string 'mi_secreto' --name 'db_password' --vault-id personal@~/.vault-personal
ansible-vault encrypt_string 'mi_secreto' --name 'db_password' --vault-id entrepreneurship@~/.vault-entrepreneurship
ansible-vault encrypt_string 'mi_secreto' --name 'api_key' --vault-id work@~/.vault-work
```

---

## 3. Grupos de Inventario, `tags` y Estructura

El playbook maestro [`ansible/playbooks/site.yaml`](../../ansible/playbooks/site.yaml) separa las responsabilidades por perfil de servidor y permite ejecuciones selectivas mediante `tags`:

| Grupo de Inventario | Roles Aplicados | Tags Disponibles | Uso Típico |
|---|---|---|---|
| `all` | `swap`, `base_hardening`, `docker` | `base`, `swap`, `hardening`, `docker` | Todo servidor aprovisionado (app, db, ci, edge). |
| `edge_servers` | `traefik_bootstrap` | `edge`, `traefik` | Servidores con proxy perimetral Traefik v3. |
| `nginx_edge_servers` | `nginx_edge` | `edge`, `nginx` | Servidores con proxy perimetral Nginx único (SPAs en `/opt/www` + proxy a Docker). |

```text
ansible/inventories/
├── entrepreneurship/
│   └── prod/
│       ├── hosts.yaml              # Servidor AWS Lightsail (usuario admin, grupo nginx_edge_servers)
│       └── group_vars/all.yaml     # Swap 2 GB, block_cloud_imds_non_root: true, sitios/proxies Nginx
├── personal/
│   └── prod/
│       ├── hosts.yaml              # Servidor personal en nube (AWS / GCP / OCI)
│       └── group_vars/all.yaml     # Swap 4 GB, traefik_acme_email
├── onprem/
│   └── prod/
│       ├── hosts.yaml              # Servidor fisico propio (bare-metal / LAN / VPN)
│       └── group_vars/all.yaml     # Swap 8 GB, sysctl_rp_filter: 2 (VPNs asimetricas)
└── work/
    ├── staging/
    │   ├── hosts.yaml              # Servidor staging AWS (work-srv-staging-01 en edge_servers)
    │   └── group_vars/all.yaml     # Variables staging
    └── prod/
        ├── hosts.yaml              # Servidor produccion AWS (work-srv-prod-01 en edge_servers)
        └── group_vars/all.yaml     # Swap 8 GB, logs Docker 100m x 5
```

> [!NOTE]
> **Bootstrap de servidor físico propio (`onprem/prod`):** al instalar Debian 13 en hardware propio, crea el usuario `deploy` con tu llave pública SSH y permisos `sudo` (o ejecuta `site.yaml` la primera vez pasando `-u root --ask-pass` antes de que `base_hardening` deshabilite el acceso `root`).

---

## 4. Procedimiento Operativo de Ejecución

### Instalación de Colecciones Requeridas
```bash
cd ansible
ansible-galaxy collection install -r requirements.yml
```

### Comprobación de Conectividad (Ping SSH)
```bash
ansible -i inventories/entrepreneurship/prod/hosts.yaml all -m ping
ansible -i inventories/personal/prod/hosts.yaml all -m ping
ansible -i inventories/onprem/prod/hosts.yaml all -m ping
ansible -i inventories/work/prod/hosts.yaml all -m ping
```

### Ejecución del Playbook Maestro (`site.yaml`)
```bash
# Emprendimiento (AWS Lightsail + Nginx Edge):
ansible-playbook -i inventories/entrepreneurship/prod/hosts.yaml playbooks/site.yaml \
  --vault-id entrepreneurship@~/.vault-entrepreneurship

# Proyectos personales en nube u on-premise:
ansible-playbook -i inventories/personal/prod/hosts.yaml playbooks/site.yaml \
  --vault-id personal@~/.vault-personal
ansible-playbook -i inventories/onprem/prod/hosts.yaml playbooks/site.yaml \
  --vault-id personal@~/.vault-personal

# Entornos corporativos (staging / prod):
ansible-playbook -i inventories/work/staging/hosts.yaml playbooks/site.yaml \
  --vault-id work@~/.vault-work
ansible-playbook -i inventories/work/prod/hosts.yaml playbooks/site.yaml \
  --vault-id work@~/.vault-work

# Ejecucion selectiva por tag (ej. solo hardening o solo Nginx Edge):
ansible-playbook -i inventories/entrepreneurship/prod/hosts.yaml playbooks/site.yaml --tags hardening
ansible-playbook -i inventories/entrepreneurship/prod/hosts.yaml playbooks/site.yaml --tags nginx
```

### Despliegue de Cargas de Trabajo (`deploy-apps.yaml`)
```bash
ansible-playbook -i inventories/entrepreneurship/prod/hosts.yaml playbooks/deploy-apps.yaml \
  -e workload_name=postgres \
  -e workload_src=../workloads/entrepreneurship/apps/postgres

ansible-playbook -i inventories/entrepreneurship/prod/hosts.yaml playbooks/deploy-apps.yaml \
  -e workload_name=api-dotnet \
  -e workload_src=../workloads/entrepreneurship/apps/api-dotnet
```
