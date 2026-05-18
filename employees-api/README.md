# Employees API

API REST para gestión de empleados, construida con **Java 21 + Spring Boot 3.5** y **PostgreSQL**. La base de datos se comparte con un servicio adicional en Ruby on Rails (lectura/escritura), pero el esquema lo gestiona exclusivamente este servicio mediante migraciones **Flyway**.

---

## Stack

| Capa | Tecnología |
|---|---|
| Lenguaje | Java 21 |
| Framework | Spring Boot 3.5.x |
| Persistencia | Spring Data JPA + Hibernate |
| Base de datos | PostgreSQL 16 |
| Migraciones | Flyway |
| Validación | Jakarta Validation |
| Tests | JUnit 5 + Mockito + MockMvc + H2 |
| Build | Maven |
| Contenedores | Docker + Docker Compose |

---

## Estructura del proyecto

```
src/main/java/co/symplifica/employees/
├── EmployeesApiApplication.java       Punto de entrada
├── controller/EmployeeController.java  Endpoints REST
├── service/EmployeeService.java        Lógica de negocio
├── repository/EmployeeRepository.java  Acceso a datos (Spring Data JPA)
├── model/Employee.java                 Entidad JPA
├── dto/
│   ├── EmployeeRequest.java            DTO de entrada (con validaciones)
│   └── EmployeeResponse.java           DTO de salida
├── mapper/EmployeeMapper.java          Conversión entity ↔ DTO
└── exception/
    ├── ApiError.java                   Estructura de error JSON
    └── GlobalExceptionHandler.java     Manejo centralizado de errores

src/main/resources/
├── application.yml                     Configuración (lee de env vars)
└── db/migration/V1__create_employees.sql

src/test/java/...                       Tests unitarios e integración
```

---

## Endpoints

Base URL: `http://localhost:8090`

| Método | Ruta | Descripción |
|---|---|---|
| `GET`  | `/api/employees`      | Lista todos los empleados |
| `POST` | `/api/employees`      | Crea un nuevo empleado |
| `PUT`  | `/api/employees/{id}` | Reemplaza un empleado existente |

### `GET /api/employees`

Lista todos los empleados.

**Respuesta `200 OK`:**
```json
[
  {
    "id": 1,
    "nombre": "Ana López",
    "cargo": "Backend Engineer",
    "salario": 3500.00,
    "ciudad": "Bogotá",
    "createdAt": "2026-05-16T20:30:00Z",
    "updatedAt": "2026-05-16T20:30:00Z"
  }
]
```

### `POST /api/employees`

Crea un empleado.

**Body:**
```json
{
  "nombre": "Carla Pérez",
  "cargo": "QA Engineer",
  "salario": 2800.50,
  "ciudad": "Cali"
}
```

**Respuesta `201 Created`:** mismo objeto con `id`, `createdAt` y `updatedAt`.

**Respuesta `400 Bad Request`** si las validaciones fallan:
```json
{
  "timestamp": "2026-05-16T20:31:00Z",
  "status": 400,
  "error": "Bad Request",
  "message": "Errores de validación en la solicitud",
  "fieldErrors": [
    { "field": "nombre", "message": "El nombre es obligatorio" }
  ]
}
```

#### Validaciones del POST

| Campo | Reglas |
|---|---|
| `nombre` | obligatorio, máx. 150 caracteres |
| `cargo` | obligatorio, máx. 150 caracteres |
| `salario` | obligatorio, ≥ 0, máx. 10 enteros y 2 decimales |
| `ciudad` | obligatoria, máx. 100 caracteres |

### `PUT /api/employees/{id}`

Reemplaza completamente un empleado existente. El `id` se conserva y `createdAt` no cambia; `updatedAt` se actualiza al momento de la modificación.

**Body:** mismo formato y mismas validaciones que el `POST`.

**Respuesta `200 OK`:** empleado actualizado.

**Respuesta `404 Not Found`** si no existe un empleado con ese `id`:
```json
{
  "timestamp": "2026-05-18T12:00:00Z",
  "status": 404,
  "error": "Not Found",
  "message": "No se encontró el empleado con id 999",
  "fieldErrors": []
}
```

**Respuesta `400 Bad Request`:** mismas validaciones que el `POST`.

---

## Cómo ejecutar

### Opción 1 — Docker Compose (recomendada)

Levanta PostgreSQL + la app en un solo comando:

```bash
docker compose up --build
```

La API queda disponible en `http://localhost:8090`. PostgreSQL queda expuesto en `localhost:5434` (usuario `employees`, contraseña `employees`, base `employees`). Internamente la app se conecta a `postgres:5432` por el network de Docker; los puertos `8090` y `5434` se eligieron para evitar conflictos con otros servicios locales — si en tu máquina están libres los 8080/5432, puedes cambiarlos en `docker-compose.yml`.

Para detener:
```bash
docker compose down            # Mantiene datos
docker compose down -v         # Borra el volumen de datos
```

### Opción 2 — Local con Maven

Requiere PostgreSQL corriendo. La opción más rápida es levantar solo el contenedor de la DB:

```bash
docker compose up -d postgres
./mvnw spring-boot:run
```

### Variables de entorno

| Variable | Default |
|---|---|
| `SPRING_DATASOURCE_URL` | `jdbc:postgresql://localhost:5432/employees` |
| `SPRING_DATASOURCE_USERNAME` | `employees` |
| `SPRING_DATASOURCE_PASSWORD` | `employees` |
| `SERVER_PORT` | `8080` |

---

## Tests

```bash
./mvnw test
```

Los tests usan **H2 en memoria** (no requieren PostgreSQL ni Docker) y cubren:

- `EmployeeServiceTest` — lógica de negocio con Mockito.
- `EmployeeControllerTest` — endpoints con `@WebMvcTest` y MockMvc (incluye casos de validación 400).
- `EmployeeRepositoryTest` — persistencia con `@DataJpaTest`.

---

## Esquema de base de datos

Gestionado por Flyway en `src/main/resources/db/migration/V1__create_employees.sql`:

```sql
CREATE TABLE employees (
    id         BIGSERIAL    PRIMARY KEY,
    nombre     VARCHAR(150) NOT NULL,
    cargo      VARCHAR(150) NOT NULL,
    salario    NUMERIC(12, 2) NOT NULL CHECK (salario >= 0),
    ciudad     VARCHAR(100) NOT NULL,
    created_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);
```

**Importante para el servicio Rails:** este servicio es el único dueño del esquema. El cliente Rails debe configurarse para **no** correr migraciones sobre la tabla `employees` (ej. en Rails: no usar `ActiveRecord::Migration` para esta tabla y/o excluirla del `schema.rb` que carga). Para nuevos cambios de esquema, agrega un archivo `V2__...sql`, `V3__...sql`, etc.

---

## Ejemplos rápidos con curl

```bash
# Listar
curl -s http://localhost:8090/api/employees | jq

# Crear
curl -s -X POST http://localhost:8090/api/employees \
  -H "Content-Type: application/json" \
  -d '{"nombre":"Ana","cargo":"Backend","salario":3500.00,"ciudad":"Bogotá"}' | jq

# Actualizar (reemplazo completo)
curl -s -X PUT http://localhost:8090/api/employees/1 \
  -H "Content-Type: application/json" \
  -d '{"nombre":"Ana López","cargo":"Tech Lead","salario":4500.00,"ciudad":"Medellín"}' | jq
```

## Postman

La colección está en `postman/Employees-API.postman_collection.json`. Importarla en Postman (File → Import).
