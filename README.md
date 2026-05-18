# Prueba técnica Symplifica

Stack completo de tres servicios + base de datos:

| Servicio | Stack | Rol |
|---|---|---|
| `frontend` | Vue 3 + Vite + TS + Tailwind | UI que consume las dos APIs |
| `employees-api` | Java 21 + Spring Boot 3.5 + Flyway | CRUD de empleados, dueño del esquema |
| `benefits-api` | Ruby 3.4 + Rails 8 | Gestión de beneficios |
| `postgres` | PostgreSQL 16 | Base de datos compartida |

Hay dos formas de levantarlo:

1. **Opción 1 — Todos los servicios de una sola ejecución** (`start-all.sh` o `docker compose up`).
2. **Opción 2 — Cada servicio por separado** (ideal para iterar en uno solo).

---

## 1. Prerrequisitos

Necesitas **Docker Engine 24+** y **Docker Compose v2** en cualquiera de las opciones (la base de datos siempre se levanta en contenedor).

### Instalar Docker

**Linux (Ubuntu / Debian)**

```bash
# 1. Instala Docker Engine desde el repositorio oficial
curl -fsSL https://get.docker.com | sh

# 2. Añade tu usuario al grupo docker para no necesitar sudo
sudo usermod -aG docker $USER

# 3. Cierra sesión y vuelve a entrar (o ejecuta `newgrp docker`)
newgrp docker

# 4. Verifica
docker --version
docker compose version
```

Para otras distribuciones (Fedora, Arch, etc.), consulta https://docs.docker.com/engine/install/.

**macOS**

Instala **Docker Desktop**, que incluye Engine + Compose + CLI:

- *Opción A — Instalador oficial:* descarga desde https://www.docker.com/products/docker-desktop/ el `.dmg` que corresponda (Apple Silicon o Intel) y arrastra Docker.app a `/Applications`.
- *Opción B — Homebrew:* `brew install --cask docker && open -a Docker`.

Espera a que el ícono de la ballena deje de animarse y verifica con `docker --version` y `docker compose version`.

### Para `start-all.sh` (Opción 1.A) necesitas además

Toolchain local para correr las apps fuera de contenedor:

| Herramienta | Versión | Sirve para |
|---|---|---|
| `java` | 21 | employees-api (Spring Boot) |
| `mvnw` | incluido en `employees-api/` | — |
| `ruby` | 3.4 | benefits-api (Rails) |
| `bundle` | gem incluida con Ruby | — |
| `node` | 22 | frontend (Vite dev server) |
| `pnpm` | activado vía `corepack enable` | — |
| `curl` | cualquiera | healthchecks del script |

El script aborta al inicio si falta alguno.

---

## 2. Opción 1 — Todos los servicios de una sola ejecución

### A) Script `start-all.sh` (recomendado)

Levanta **postgres en Docker** y arranca las 3 apps **en local** (Spring Boot, Rails y Vite dev). Útil para desarrollo porque hot-reload y depuración funcionan sin reconstruir imágenes.

```bash
./start-all.sh
```

URLs cuando termina:

| Servicio | URL |
|---|---|
| Frontend | http://localhost:5173 |
| Employees API | http://localhost:8090/api/employees |
| Benefits API | http://localhost:3000/api/v1/benefits |
| PostgreSQL | `localhost:5434` (user/pass/db: `employees`) |

- Logs por servicio en `./logs/<servicio>.log`.
- `Ctrl+C` detiene las 3 apps y para el contenedor de postgres.
- La primera ejecución tarda más: Maven baja dependencias, Bundler instala gemas y pnpm crea `node_modules`.

> **Puertos requeridos:** `5434`, `8090`, `3000`, `5173`. Libera lo que tengas ocupado antes.

### B) Docker Compose (todo en contenedores)

Si prefieres no instalar Java/Ruby/Node localmente, o quieres una corrida lo más cercana posible a producción:

```bash
docker compose up --build -d
```

La primera vez tarda varios minutos porque construye:

- La imagen de **employees-api** (Maven baja dependencias y compila el JAR).
- La imagen de **benefits-api** (Bundler instala gemas).
- La imagen de **frontend** (pnpm instala y Vite hace el build de producción servido por Nginx).

Sigue los logs:

```bash
docker compose logs -f
```

El stack está listo cuando ves:

- `employees-api` → `Started EmployeesApiApplication`
- `benefits-api` → `Listening on http://0.0.0.0:3000`
- `frontend` → `start worker process` (Nginx)

URLs:

| Servicio | URL |
|---|---|
| Frontend | http://localhost:4173 |
| Employees API | http://localhost:8090/api/employees |
| Benefits API | http://localhost:3000/api/v1/benefits |
| PostgreSQL | `localhost:5434` (user/pass/db: `employees`) |

> **Puertos requeridos:** `5434`, `8090`, `3000`, `4173`.

---

## 3. Opción 2 — Iniciar los servicios uno a uno

Más rápido cuando solo estás iterando en un servicio. Cada subproyecto tiene su propio README con instrucciones detalladas (variables de entorno, comandos de tests, endpoints, etc.):

### Postgres (necesario para ambas APIs)

```bash
docker compose up -d postgres
# disponible en localhost:5434, user/pass/db: employees
```

### `employees-api` (Spring Boot, puerto 8090)

```bash
cd employees-api
SPRING_DATASOURCE_URL=jdbc:postgresql://localhost:5434/employees \
SPRING_DATASOURCE_USERNAME=employees \
SPRING_DATASOURCE_PASSWORD=employees \
SERVER_PORT=8090 \
./mvnw spring-boot:run
```

Detalles completos en [`employees-api/README.md`](employees-api/README.md).

### `benefits-api` (Rails, puerto 3000)

```bash
cd benefits_api
bundle install
DATABASE_URL=postgres://employees:employees@localhost:5434/benefits_api_development \
EMPLOYEES_API_URL=http://localhost:8090 \
bin/rails db:prepare
DATABASE_URL=postgres://employees:employees@localhost:5434/benefits_api_development \
EMPLOYEES_API_URL=http://localhost:8090 \
bin/rails s -p 3000 -b 0.0.0.0
```

Detalles completos en [`benefits_api/README.md`](benefits_api/README.md).

### `frontend` (Vite dev server, puerto 5173)

```bash
cd frontend
pnpm install
pnpm dev
```

Por defecto el dev server de Vite proxea `/api/...` a `localhost:8090` y `localhost:3000`. Puedes sobreescribir las URLs creando un `.env.development.local`:

```env
VITE_EMPLOYEES_API_URL=http://localhost:8090
VITE_BENEFITS_API_URL=http://localhost:3000
```

---

## 4. Comandos útiles (Docker Compose)

```bash
# Estado de los servicios
docker compose ps

# Logs de un servicio específico
docker compose logs -f frontend

# Reiniciar un solo servicio
docker compose restart benefits-api

# Reconstruir solo un servicio (tras cambios en su Dockerfile)
docker compose up -d --build employees-api

# Abrir shell dentro de un contenedor
docker compose exec benefits-api bash
docker compose exec postgres psql -U employees

# Parar el stack (mantiene los datos en el volumen)
docker compose down

# Parar y borrar volúmenes (resetea la base de datos)
docker compose down -v
```

---

## 5. Estructura del repositorio

```
.
├── docker-compose.yml          Orquestación de los 4 servicios (Opción 1.B)
├── start-all.sh                Script todo-en-uno: postgres en Docker + apps locales (Opción 1.A)
├── logs/                       Logs por servicio cuando se usa start-all.sh
├── frontend/                   Vue 3 + Vite + Nginx (ver frontend/Dockerfile)
├── employees-api/              Spring Boot (ver employees-api/README.md)
└── benefits_api/               Rails (ver benefits_api/README.md)
```
