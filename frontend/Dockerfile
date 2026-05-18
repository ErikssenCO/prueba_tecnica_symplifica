# syntax=docker/dockerfile:1.7

# ---------- Build stage ----------
FROM node:22-alpine AS build

ENV PNPM_HOME=/pnpm
ENV PATH="$PNPM_HOME:$PATH"

RUN corepack enable

WORKDIR /app

COPY package.json pnpm-lock.yaml ./
RUN --mount=type=cache,id=pnpm,target=/pnpm/store \
    pnpm install --frozen-lockfile

COPY . .
RUN pnpm build

# ---------- Runtime stage ----------
FROM nginx:1.27-alpine AS runtime

# Backend hosts — override at `docker run -e` or in compose.
# Defaults assume sibling services on a shared compose network.
ENV EMPLOYEES_API_URL=http://employees-api:8080 \
    BENEFITS_API_URL=http://benefits-api:3000 \
    NGINX_ENVSUBST_FILTER='EMPLOYEES_API_URL|BENEFITS_API_URL'

COPY nginx/default.conf.template /etc/nginx/templates/default.conf.template
COPY --from=build /app/dist /usr/share/nginx/html

EXPOSE 80

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD wget -qO- http://127.0.0.1/ >/dev/null || exit 1
