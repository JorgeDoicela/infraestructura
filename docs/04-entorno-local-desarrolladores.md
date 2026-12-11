# 04 — Entorno de Desarrollo Local para Equipos

[Volver al Índice General](00-indice-general.md) | [Anterior: Configuración con Ansible](03-gestion-configuracion-ansible.md) | [Siguiente: Cargas de Trabajo y Edge](05-cargas-de-trabajo-y-edge.md)

---

## 1. Propósito y Filosofía de la Pila Local

El objetivo de [`workloads/work/local/`](../workloads/work/local/) es proporcionar a cualquier desarrollador del equipo de trabajo una infraestructura de soporte idéntica a la utilizada en staging y producción con **cero fricción de instalación**.

* **Sin instalaciones de sistema:** No se instalan servicios de PostgreSQL, Valkey o RabbitMQ directamente sobre el sistema operativo del programador.
* **Hermetismo:** Todos los servicios corren en contenedores Docker conectados a una red interna bridge (`local_dev_network`), publicando sus puertos exclusivamente en `127.0.0.1` (loopback) para evitar exposición en redes locales o Wi-Fi.
* **Verificación de Salud:** Todos los servicios (PostgreSQL 18, Valkey 9.0, RabbitMQ 4, RustFS y Mailpit) declaran `healthcheck` nativos.
* **Multiplataforma:** Opera con idéntico comportamiento en Linux, macOS y Windows (vía WSL2 o Docker Desktop).

---

## 2. Catálogo de Servicios y Puertos Expuestos

| Servicio | Imagen Docker | Puerto Local | Credenciales por Defecto | Propósito Técnico |
|---|---|---|---|---|
| **PostgreSQL 18** | `postgres:18-alpine` | `127.0.0.1:5432` | User: `postgres`<br>Pass: `postgres_dev_password`<br>DB: `app_dev` | Base de datos relacional principal con I/O asíncrono, `uuidv7()`, `uuid-ossp` y `pgcrypto`. |
| **Valkey 9.0** | `valkey/valkey:9.0-alpine` | `127.0.0.1:6379` | Sin autenticación local | Fork BSD compatible 100% con Redis para caché, sesiones y pub/sub. |
| **RabbitMQ 4** | `rabbitmq:4-management-alpine` | `127.0.0.1:5672`<br>`127.0.0.1:15672` | User: `guest`<br>Pass: `guest` | Cola de mensajes asíncrona. Puerto `15672` expone la consola web de administración. |
| **RustFS (S3)** | `rustfs/rustfs:1.0.7` | `127.0.0.1:9000`<br>`127.0.0.1:9001` | Access: `rustfsadmin`<br>Secret: `rustfsadmin` | Almacenamiento de objetos S3 compatible bajo licencia Apache 2.0. Puerto `9001` expone la consola web. |
| **Mailpit** | `axllent/mailpit:v1.34` | `127.0.0.1:1025`<br>`127.0.0.1:8025` | Sin autenticación | Mock de servidor SMTP. Intercepta todos los correos enviados y los visualiza en la interfaz web (`:8025`). |

---

## 3. Inicialización Automática de Base de Datos (`init-scripts/`)

El archivo [`workloads/work/local/init-scripts/01-init-db.sql`](../workloads/work/local/init-scripts/01-init-db.sql) es montado en el punto de entrada de PostgreSQL (`/docker-entrypoint-initdb.d/`).

Al iniciar el contenedor por primera vez con un volumen limpio:
1. Activa la extensión `uuid-ossp` para generación de identificadores UUID v4.
2. Activa la extensión `pgcrypto` para funciones criptográficas nativas.
3. Crea el esquema `core`.

---

## 4. Perfiles de Servicios y Operación con Makefile

La pila local utiliza **Docker Compose Profiles** para levantar únicamente los servicios necesarios en cada proyecto sin desperdiciar RAM ni CPU:

| Perfil (`PROFILE`) | Servicios Activados | Caso de Uso Recomendado |
|---|---|---|
| `core` | PostgreSQL 18 + Valkey 9.0 | APIs estándar, proyectos personales ligeros |
| `messaging` | RabbitMQ 4 | Microservicios orientados a eventos y colas |
| `storage` | RustFS (S3) | Aplicaciones con carga y descarga de archivos |
| `mail` | Mailpit | Pruebas de flujos de correo transaccional |
| `full` *(por defecto)* | Todos los servicios anteriores | Entorno completo de desarrollo corporativo |

Todo el ciclo de vida se controla mediante [`Makefile`](../workloads/work/local/Makefile):

```bash
cd workloads/work/local

# 1. Iniciar la pila completa (por defecto PROFILE=full)
make dev-up

# 2. Iniciar solo un perfil especifico o combinar varios
make dev-up PROFILE=core
make dev-up PROFILE="core storage"

# 3. Consultar el estado de salud de los contenedores
make dev-ps

# 4. Seguir los logs de los servicios del perfil en tiempo real
make dev-logs

# 5. Detener todos los servicios preservando los datos
make dev-down

# 6. Reiniciar los servicios del perfil activo
make dev-restart

# 7. Restablecer la base de datos y volumenes a cero (ELIMINA VOLUMENES)
make dev-clean
```

---

## 5. Configuración de Cadenas de Conexión en Aplicaciones

Para conectar aplicaciones locales (Node.js, .NET, Python, Go) a la pila de desarrollo, inyectar las siguientes variables en el archivo `.env` de la aplicación:

### PostgreSQL
```env
DATABASE_URL="postgresql://postgres:postgres_dev_password@localhost:5432/app_dev?schema=core"
```

### Valkey (compatible con clientes Redis)
```env
REDIS_URL="redis://localhost:6379"
```

### RabbitMQ
```env
RABBITMQ_URL="amqp://guest:guest@localhost:5672/"
```

### RustFS (S3 Compatible)
```env
AWS_ACCESS_KEY_ID="rustfsadmin"
AWS_SECRET_ACCESS_KEY="rustfsadmin"
AWS_ENDPOINT_URL="http://localhost:9000"
AWS_REGION="us-east-1"
AWS_S3_FORCE_PATH_STYLE="true"
```

### Mailpit (SMTP)
```env
SMTP_HOST="localhost"
SMTP_PORT=1025
SMTP_SECURE="false"
```

---

## 6. Resolución de Problemas Comunes

1. **Error: `bind: address already in use` (Puerto ocupado):**
   * Ocurre si el desarrollador tiene un servicio nativo de PostgreSQL o Redis ejecutándose en el host.
   * **Solución:** Detener el servicio nativo (`sudo systemctl stop postgresql`) o cambiar el puerto en `.env` (ej. `POSTGRES_PORT=5433`).
2. **La base de datos no ejecuta los scripts de inicialización:**
   * Los scripts de `/docker-entrypoint-initdb.d/` solo corren cuando el directorio de datos de Postgres está vacío.
   * **Solución:** Ejecutar `make dev-clean` y luego `make dev-up` para regenerar el volumen.
