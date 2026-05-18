#!/usr/bin/env bash
# Levanta postgres (Docker) + employees-api + benefits-api + frontend en modo local.
# Ctrl+C para detener todo.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOGS_DIR="$REPO_ROOT/logs"
mkdir -p "$LOGS_DIR"

B=$'\e[34m'; G=$'\e[32m'; Y=$'\e[33m'; R=$'\e[31m'; X=$'\e[0m'
log()  { printf '%s[%s]%s %s\n' "$B" "$1" "$X" "$2"; }
ok()   { printf '%s[ ok ]%s %s\n' "$G" "$X" "$1"; }
warn() { printf '%s[warn]%s %s\n' "$Y" "$X" "$1"; }
err()  { printf '%s[err ]%s %s\n' "$R" "$X" "$1" >&2; }

declare -A PIDS=()

stop_tree() {
  local pid="$1" kids
  kids=$(pgrep -P "$pid" 2>/dev/null || true)
  for k in $kids; do stop_tree "$k"; done
  kill "$pid" 2>/dev/null || true
}

cleanup() {
  trap - INT TERM EXIT
  echo
  log "shutdown" "Deteniendo servicios..."
  for name in "${!PIDS[@]}"; do
    local pid="${PIDS[$name]}"
    if kill -0 "$pid" 2>/dev/null; then
      log "shutdown" "$name (PID $pid)"
      stop_tree "$pid"
    fi
  done
  log "shutdown" "Parando postgres"
  ( cd "$REPO_ROOT" && docker compose stop postgres >/dev/null 2>&1 ) || true
  ok "Stack detenido"
}
trap cleanup INT TERM EXIT

start_bg() {
  # start_bg <name> <workdir-relativo-al-repo> <cmd> [args...]
  local name="$1" workdir="$2"; shift 2
  ( cd "$REPO_ROOT/$workdir" && exec "$@" ) > "$LOGS_DIR/$name.log" 2>&1 &
  PIDS[$name]=$!
  log "$name" "PID ${PIDS[$name]}, logs: $LOGS_DIR/$name.log"
}

wait_for() {
  local name="$1" url="$2" max="${3:-120}"
  for ((i=0; i<max; i++)); do
    if curl -sfo /dev/null "$url"; then
      ok "$name responde en $url"
      return 0
    fi
    # Si el proceso murió, no sigas esperando
    if [[ -n "${PIDS[$name]:-}" ]] && ! kill -0 "${PIDS[$name]}" 2>/dev/null; then
      err "$name murió. Revisa $LOGS_DIR/$name.log"
      return 1
    fi
    sleep 1
  done
  err "$name no respondió en ${max}s. Revisa $LOGS_DIR/$name.log"
  return 1
}

# ----------------------------------------------------------------------------
# 1. Pre-requisitos
# ----------------------------------------------------------------------------
log "check" "Verificando binarios en PATH"
missing=()
for bin in docker curl java mvn-or-mvnw ruby bundle node pnpm; do
  case "$bin" in
    mvn-or-mvnw)
      [[ -x "$REPO_ROOT/employees-api/mvnw" ]] || missing+=("mvnw (employees-api/mvnw)")
      ;;
    *)
      command -v "$bin" >/dev/null 2>&1 || missing+=("$bin")
      ;;
  esac
done
if (( ${#missing[@]} > 0 )); then
  err "Faltan: ${missing[*]}"
  exit 1
fi
ok "Todos los binarios presentes"

# ----------------------------------------------------------------------------
# 2. Postgres (vía Docker Compose, solo ese servicio)
# ----------------------------------------------------------------------------
log "postgres" "Levantando contenedor"
( cd "$REPO_ROOT" && docker compose up -d postgres >/dev/null )

for i in {1..30}; do
  if ( cd "$REPO_ROOT" && docker compose exec -T postgres pg_isready -U employees >/dev/null 2>&1 ); then
    ok "postgres listo en localhost:5434"
    break
  fi
  sleep 1
done

# ----------------------------------------------------------------------------
# 3. employees-api (Spring Boot, puerto 8080)
# ----------------------------------------------------------------------------
log "employees-api" "Arrancando con Maven (primera vez compila, puede tardar)"
SPRING_DATASOURCE_URL=jdbc:postgresql://localhost:5434/employees \
SPRING_DATASOURCE_USERNAME=employees \
SPRING_DATASOURCE_PASSWORD=employees \
SERVER_PORT=8090 \
start_bg employees-api employees-api ./mvnw -q spring-boot:run

# ----------------------------------------------------------------------------
# 4. benefits-api (Rails, puerto 3000)
# ----------------------------------------------------------------------------
log "benefits-api" "Comprobando gemas"
( cd "$REPO_ROOT/benefits_api" && bundle check >/dev/null 2>&1 ) || {
  log "benefits-api" "bundle install (primera vez, ~1-2 min)"
  ( cd "$REPO_ROOT/benefits_api" && bundle install )
}

log "benefits-api" "Preparando DB y arrancando Puma"
DATABASE_URL=postgres://employees:employees@localhost:5434/benefits_api_development \
EMPLOYEES_API_URL=http://localhost:8090 \
NOMINATIM_BASE_URL=https://nominatim.openstreetmap.org \
NOMINATIM_USER_AGENT="benefits-api/1.0 (devops.engineer@fletx.co)" \
RAILS_ENV=development \
start_bg benefits-api benefits_api bash -c "bin/rails db:prepare && bin/rails s -p 3000 -b 0.0.0.0"

# ----------------------------------------------------------------------------
# 5. Frontend (Vite, puerto 5173)
# ----------------------------------------------------------------------------
# Asegura que el proxy del frontend apunte a los puertos locales
log "frontend" "Escribiendo .env.development.local con overrides"
cat > "$REPO_ROOT/frontend/.env.development.local" <<EOF
VITE_EMPLOYEES_API_URL=http://localhost:8090
VITE_BENEFITS_API_URL=http://localhost:3000
EOF

log "frontend" "pnpm install (no-op si ya están las deps)"
( cd "$REPO_ROOT/frontend" && pnpm install --frozen-lockfile >/dev/null )

start_bg frontend frontend pnpm dev

# ----------------------------------------------------------------------------
# 6. Healthchecks
# ----------------------------------------------------------------------------
wait_for employees-api http://localhost:8090/api/employees 180 || true
wait_for benefits-api  http://localhost:3000/api/v1/benefits 180 || true
wait_for frontend      http://localhost:5173/                 30 || true

echo
ok "Stack arriba:"
printf '   %s•%s Frontend       http://localhost:5173\n' "$G" "$X"
printf '   %s•%s Employees API  http://localhost:8090/api/employees\n' "$G" "$X"
printf '   %s•%s Benefits API   http://localhost:3000/api/v1/benefits\n' "$G" "$X"
printf '   %s•%s PostgreSQL     localhost:5434 (employees/employees)\n' "$G" "$X"
echo
log "info" "Logs en $LOGS_DIR/ — usa Ctrl+C para detener todo"
echo

# Bloquea hasta que el usuario haga Ctrl+C (la trap se encarga de la limpieza)
wait
