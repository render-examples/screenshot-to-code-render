# screenshot-to-code on Render: https://github.com/abi/screenshot-to-code
#
# Upstream doesn't publish images, so this builds a pinned commit. To upgrade,
# change STC_COMMIT to a newer commit from upstream's main branch.
ARG STC_COMMIT=f2e5bbdd1dd5d93c259548d9bccf54e2a5f06a30

FROM alpine/git:2.47.2 AS source
ARG STC_COMMIT
RUN git clone https://github.com/abi/screenshot-to-code /src \
 && git -C /src checkout --quiet "$STC_COMMIT"

# The frontend, built as static files. Upstream's frontend Dockerfile runs the
# Vite dev server instead.
FROM node:22-bookworm-slim AS frontend
WORKDIR /app
RUN corepack enable
COPY --from=source /src/frontend/package.json /src/frontend/pnpm-lock.yaml ./
RUN pnpm install --frozen-lockfile
COPY --from=source /src/frontend/ ./
RUN pnpm run build

FROM caddy:2.10.2 AS caddy

FROM python:3.12-slim-bookworm
ENV PYTHONUNBUFFERED=1 \
    POETRY_VERSION=1.8.0 \
    POETRY_VIRTUALENVS_CREATE=false
RUN pip install --no-cache-dir "poetry==$POETRY_VERSION"
WORKDIR /app/backend
COPY --from=source /src/backend/poetry.lock /src/backend/pyproject.toml ./
RUN poetry install --no-root --only main --no-interaction \
 && rm -rf /root/.cache
# Chromium takes screenshots of generated pages for the model to review.
RUN playwright install --with-deps chromium \
 && rm -rf /var/lib/apt/lists/*
COPY --from=source /src/backend/ ./
COPY --from=frontend /app/dist /app/frontend
# The official binary carries a file capability (cap_net_bind_service, to bind
# ports below 1024), and Render refuses to run it: "Operation not permitted".
# Rewriting the file with cat drops the capability, which isn't needed for
# port 10000.
COPY --from=caddy /usr/bin/caddy /tmp/caddy
RUN cat /tmp/caddy > /usr/bin/caddy && chmod 755 /usr/bin/caddy && rm /tmp/caddy
COPY Caddyfile /app/Caddyfile
COPY render-start.sh /app/render-start.sh

ENTRYPOINT ["/app/render-start.sh"]
