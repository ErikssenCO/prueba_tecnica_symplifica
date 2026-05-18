# benefits-api

API REST para la gestión de beneficios de empleados. Forma parte del stack Symplifica junto con `employees-api` (Java/Spring) y `frontend` (Vue).

---

## Stack

| Capa | Tecnología |
|---|---|
| Lenguaje | Ruby 3.4.9 |
| Framework | Rails 8.1 (API only) |
| Base de datos | PostgreSQL 16 |
| Autenticación | `has_secure_password` (bcrypt) + JWT firmado con HS256 |
| HTTP client | HTTParty (para hablar con `employees-api`) |
| Soft delete | Gema `discard` |
| Testing | RSpec + FactoryBot + shoulda-matchers + WebMock |
| Contenedor | Docker (Dockerfile multi-stage con target `development`) |

### Stack de autenticación

- **`bcrypt`** — hashing del password (`password_digest` en la tabla `users`).
- **`jwt`** — emisión y validación de tokens HS256.
- **`Rails.application.credentials.secret_key_base`** como clave de firma (con fallback a `ENV["SECRET_KEY_BASE"]`).
- Expiración de token: **24 horas** por defecto.
- El token se envía en cada request en el header `Authorization: Bearer <token>`.

### Stack de peticiones HTTP salientes

- **HTTParty** para invocar al microservicio `employees-api` (`EmployeesClient`) y a Nominatim (`NominatimClient`).
- Manejo de errores tipado: `EmployeesClient::Error`, `EmployeesClient::NotFound`, `EmployeesClient::ValidationError`, mapeados a respuestas HTTP en `ApplicationController#rescue_from`.
- En tests, **WebMock** bloquea cualquier llamada real (`WebMock.disable_net_connect!`).

---

## Cómo correr el servicio con Docker Compose

Hay dos formas de levantarlo según lo que necesites.

### Opción A — Stack completo desde la raíz (recomendado)

Desde el directorio raíz del repo (`Prueba_técnica_Symplifica/`):

```bash
docker compose up --build
```

Esto arranca en la red `symplifica`:

| Servicio | Puerto host | Descripción |
|---|---|---|
| `symplifica-postgres` | `5434` | PostgreSQL 16 compartido |
| `symplifica-employees-api` | `8090` | API de empleados (Spring Boot) |
| `symplifica-benefits-api` | `3000` | Este servicio |
| `symplifica-frontend` | `4173` | UI Vue |

Para detenerlo: `docker compose down` (agrega `-v` para borrar también la data de Postgres).

### Opción B — Solo `benefits-api` (red `symplifica` ya existente)

Útil cuando ya tienes Postgres y `employees-api` corriendo. Desde `benefits_api/`:

```bash
docker compose up --build
```

Este compose:
- Se une a la red externa `symplifica_symplifica` (debe existir, ej. levantada por la Opción A).
- Resuelve Postgres por nombre de contenedor `symplifica-postgres`.
- Llega a `employees-api` corriendo en el host vía `host.docker.internal:8090`.

### Operaciones comunes

```bash
# Migraciones (se ejecutan automáticamente al arrancar vía db:prepare)
docker compose exec benefits-api bin/rails db:migrate

# Consola Rails
docker compose exec benefits-api bin/rails console

# Suite de tests
docker compose exec benefits-api bundle exec rspec

# Crear un usuario de prueba para login
docker compose exec benefits-api bin/rails runner \
  "User.create!(email: 'demo@example.com', name: 'Demo', password: 'password123')"
```

---

## Autenticación — Login con JWT

### Crear un usuario

```bash
docker compose exec benefits-api bin/rails runner \
  "User.create!(email: 'demo@example.com', name: 'Demo', password: 'password123')"
```

### Iniciar sesión

`POST /api/v1/auth/login`

```bash
curl -X POST http://localhost:3000/api/v1/auth/login \
  -H 'Content-Type: application/json' \
  -d '{
    "auth": {
      "email": "demo@example.com",
      "password": "password123"
    }
  }'
```

Respuesta `200 OK`:

```json
{
  "token": "eyJhbGciOiJIUzI1NiJ9...",
  "user": {
    "id": 1,
    "email": "demo@example.com",
    "name": "Demo",
    "created_at": "2026-05-18T15:50:49Z",
    "updated_at": "2026-05-18T15:50:49Z"
  }
}
```

Si las credenciales son inválidas (o el email no existe) responde `401 Unauthorized` con el mismo mensaje genérico para no filtrar qué emails están registrados:

```json
{ "error": { "message": "Invalid email or password", "details": [] } }
```

### Usar el token en peticiones protegidas

Manda el JWT en el header `Authorization`:

```bash
curl http://localhost:3000/api/v1/benefits \
  -H "Authorization: Bearer eyJhbGciOiJIUzI1NiJ9..."
```

Para proteger un controller agrega:

```ruby
class BenefitsController < ApplicationController
  before_action :authenticate_user!
  # current_user queda disponible dentro de las acciones
end
```

Errores de autenticación devuelven `401`:

| Caso | Mensaje |
|---|---|
| Falta el header `Authorization` | `"Missing token"` |
| Token firmado con otra clave / malformado | mensaje de `JWT::DecodeError` |
| Token expirado | `"Signature has expired"` |
| Token válido pero el `sub` no existe | `"Invalid token"` |

---

## Ejemplos de peticiones HTTP

### Listar beneficios

```bash
curl http://localhost:3000/api/v1/benefits
curl "http://localhost:3000/api/v1/benefits?employee_id=42"
curl "http://localhost:3000/api/v1/benefits?include_discarded=true"
```

### Detalle (con info enriquecida del empleado y ubicación)

```bash
curl http://localhost:3000/api/v1/benefits/1
```

### Crear beneficio

```bash
curl -X POST http://localhost:3000/api/v1/benefits \
  -H 'Content-Type: application/json' \
  -d '{
    "benefit": {
      "employee_id": 42,
      "name": "Seguro médico",
      "value": 250000.00
    }
  }'
```

### Actualizar

```bash
curl -X PATCH http://localhost:3000/api/v1/benefits/1 \
  -H 'Content-Type: application/json' \
  -d '{ "benefit": { "value": 300000.00 } }'
```

### Soft delete y restaurar

```bash
curl -X DELETE http://localhost:3000/api/v1/benefits/1
curl -X POST   http://localhost:3000/api/v1/benefits/1/restore
```

### Beneficios por empleado

```bash
curl http://localhost:3000/api/v1/employees/42/benefits
```

---

## Variables de entorno

Ver `.env.example`. Las relevantes:

| Variable | Descripción |
|---|---|
| `DATABASE_URL` | Cadena de conexión a Postgres |
| `EMPLOYEES_API_URL` | URL base del microservicio `employees-api` |
| `NOMINATIM_BASE_URL` | URL base de Nominatim (geocoding) |
| `NOMINATIM_USER_AGENT` | User-Agent requerido por Nominatim |
| `SECRET_KEY_BASE` | Clave para firmar JWT (Rails también la usa para cookies/sessions) |

---

## Tests

```bash
# Local
bundle exec rspec

# Dentro del contenedor
docker compose exec benefits-api bundle exec rspec
```
