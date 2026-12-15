# 01 — Entorno de Desarrollo Local para Equipos

[Volver al Índice General](../00-indice-general.md) | [Anterior: Inventarios y Operación Ansible](../03-configuracion-ansible/02-inventarios-vault-y-operacion.md) | [Siguiente: Workloads y Proxies Edge](02-workloads-y-proxies-edge.md)

---

## 1. Propósito y Filosofía de la Pila Local

El objetivo de [`workloads/work/local/`](../../workloads/work/local/) es proporcionar a cualquier desarrollador una infraestructura de soporte equivalente a staging y producción sin instalar servicios nativos en el host:

* **Sin instalaciones de sistema:** No se instalan servicios de PostgreSQL, Valkey o RabbitMQ directamente sobre el sistema operativo del desarrollador.
* **Hermetismo:** Todos los servicios corren en contenedores Docker conectados a una red interna bridge (`local_dev_network`), publicando sus puertos exclusivamente en `127.0.0.1` (loopback) para evitar exposición en redes locales o Wi-Fi.
* **Verificación de Salud:** Todos los servicios (PostgreSQL 18, Valkey 9.0, RabbitMQ 4, RustFS y Mailpit) declaran `healthcheck` nativos.
* **Multiplataforma:** Opera de forma idéntica en Linux, macOS y Windows (vía WSL2 o Docker Desktop).

---

## 2. Catálogo de Servicios y Puertos Expuestos

| Servicio | Imagen Docker | Puerto Local | Credenciales por Defecto | Propósito Técnico |
|---|---|---|---|---|
| **PostgreSQL 18** | `postgres:18-alpine` | `127.0.0.1:5432` | User: `postgres`<br>Pass: `postgres_dev_password`<br>DB: `app_dev` | Base de datos relacional principal con I/O asíncrono, `uuidv7()`, `uuid-ossp` y `pgcrypto`. |
| **Valkey 9.0** | `valkey/valkey:9.0-alpine` | `127.0.0.1:6379` | Sin autenticación local | Fork BSD compatible con Redis para caché, sesiones y pub/sub. |
| **RabbitMQ 4** | `rabbitmq:4-management-alpine` | `127.0.0.1:5672`<br>`127.0.0.1:15672` | User: `guest`<br>Pass: `guest` | Cola de mensajes asíncrona. Puerto `15672` expone la consola web de administración. |
| **RustFS (S3)** | `rustfs/rustfs:1.0.7` | `127.0.0.1:9000`<br>`127.0.0.1:9001` | Access: `rustfsadmin`<br>Secret: `rustfsadmin` | Almacenamiento de objetos S3 compatible bajo licencia Apache 2.0. Puerto `9001` expone la consola web. |
| **Mailpit** | `axllent/mailpit:v1.34` | `127.0.0.1:1025`<br>`127.0.0.1:8025` | Sin autenticación | Mock de servidor SMTP. Intercepta correos salientes y los muestra en `:8025`. |

---

## 3. Inicialización Automática de Base de Datos (`init-scripts/`)

El archivo [`workloads/work/local/init-scripts/01-init-db.sql`](../../workloads/work/local/init-scripts/01-init-db.sql) se monta en `/docker-entrypoint-initdb.d/` de PostgreSQL. Al iniciar con un volumen vacío:
1. Activa la extensión `uuid-ossp`.
2. Activa la extensión `pgcrypto`.
3. Crea el esquema `core`.

---

## 4. Perfiles de Servicios y Operación con Makefile

La pila utiliza **Docker Compose Profiles** para levantar solo los servicios requeridos:

| Perfil (`PROFILE`) | Servicios Activados | Caso de Uso |
|---|---|---|
| `core` | PostgreSQL 18 + Valkey 9.0 | APIs estándar y proyectos ligeros |
| `messaging` | RabbitMQ 4 | Microservicios orientados a eventos y colas |
| `storage` | RustFS (S3) | Aplicaciones con carga y descarga de archivos |
| `mail` | Mailpit | Pruebas de correo transaccional |
| `full` *(por defecto)* | Todos los servicios anteriores | Entorno completo de desarrollo corporativo |

Todo el ciclo de vida se controla desde [`workloads/work/local/Makefile`](../../workloads/work/local/Makefile):

```bash
cd workloads/work/local

make dev-up                         # Levanta PROFILE=full
make dev-up PROFILE=core            # Solo PostgreSQL + Valkey
make dev-up PROFILE="core storage"  # Combinacion de perfiles
make dev-ps                         # Estado de salud
make dev-logs                       # Logs en tiempo real
make dev-down                       # Detiene preservando volumenes
make dev-restart                    # Reinicia servicios del perfil
make dev-clean                      # Detiene y ELIMINA volumenes
```

---

## 5. Cadenas de Conexión para Aplicaciones Locales

```env
# PostgreSQL
DATABASE_URL="postgresql://postgres:postgres_dev_password@localhost:5432/app_dev?schema=core"

# Valkey (compatible con Redis)
REDIS_URL="redis://localhost:6379"

# RabbitMQ
RABBITMQ_URL="amqp://guest:guest@localhost:5672/"

# RustFS (S3 compatible)
AWS_ACCESS_KEY_ID="rustfsadmin"
AWS_SECRET_ACCESS_KEY="rustfsadmin"
AWS_ENDPOINT_URL="http://localhost:9000"
AWS_REGION="us-east-1"
AWS_S3_FORCE_PATH_STYLE="true"

# Mailpit (SMTP)
SMTP_HOST="localhost"
SMTP_PORT=1025
SMTP_SECURE="false"
```

---

## 6. Resolución de Problemas Comunes

1. **Error `bind: address already in use`:** existe un servicio nativo (PostgreSQL/Redis) ocupando el puerto en el host. Detener el servicio nativo (`sudo systemctl stop postgresql`) o ajustar el puerto en `.env`.
2. **Los scripts de `init-scripts/` no se ejecutan:** `/docker-entrypoint-initdb.d/` solo corre con un volumen de datos vacío. Ejecutar `make dev-clean && make dev-up`.
