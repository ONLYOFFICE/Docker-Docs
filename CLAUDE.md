## Project Overview

ONLYOFFICE Docker-Docs — containerized ONLYOFFICE Docs with decoupled services (proxy, docservice, converter, example, utils, balancer) for Kubernetes and Docker Compose deployments.

## Tech Stack

Docker, Docker Compose, Docker BuildX, Bash, Python 3.13 (utils), 3.14 (docs on Fedora 44, balancer on Ubuntu 26.04), Lua (OpenResty), Nginx, PostgreSQL/MySQL/MariaDB, Redis, RabbitMQ/ActiveMQ

## Project Structure

```
Dockerfile                     — Main multi-stage image (targets: ds-base, ds-service, docs, proxy, docservice, converter, adminpanel, example, builder, utils, metrics, db, mysqldb, db-mariadb)
Dockerfile.balancer            — OpenResty-based load balancer
Dockerfile.noplugins           — Lightweight build without plugins
legacy/                        — Legacy Dockerfiles (Dockerfile, Dockerfile.noplugins)
docker-compose.yml             — Service orchestration
build.yml                      — Docker Compose build config (builds all service images)
docker-bake.hcl                — BuildX multi-arch configuration
Makefile                       — Build system
build.sh                       — Build wrapper script
docker-entrypoint.sh           — Main service entrypoint
proxy-docker-entrypoint.sh     — Proxy service entrypoint
example-docker-entrypoint.sh   — Example app entrypoint
init-docker-entrypoint.sh      — Initialization entrypoint
balancer-docker-entrypoint.py  — Balancer entrypoint (Python)
config/nginx/                  — Nginx configuration
config/balancer/               — Balancer Lua scripts and configs (lua/, conf.d/, nginx.conf)
config/supervisor/             — Process manager config
scripts/                       — Kubernetes observer scripts (Python): ds-pod-observer.py, ds-ep-observer.py, balancer-cm-observer.py, balancer-shutdown.py
tests/                         — Integration tests (postgres, mysql, mariadb, rabbitmq, activemq)
hooks/                         — Docker Hub automated build hooks
dictionaries/                  — Custom spellcheck dictionaries
fonts/                         — Custom fonts directory
```

## Build & Run

```bash
# Build all services
./build.sh

# Run
docker-compose up -d

# Scale services
docker compose up -d --scale docservice=3 --scale converter=5

# Health check
curl http://localhost/healthcheck  # Should return "true"

# Run tests
./tests/test.sh
```

## CI Builds

- `.github/workflows/4testing-build.yml` — builds from the non-public package storage and pushes `onlyoffice/4testing-docs-*:<version>-<build>`. The version comes from the branch (`hotfix/v*`, `release/v*`; `develop` is 99.99.99)
- `.github/workflows/stable-build.yml` — releases by copying the 4testing images with `imagetools`, nothing is rebuilt; all sources must have both amd64 and arm64
- `.github/workflows/build.yaml` — the previous all-in-one build, any branch and tag
- `.github/scripts/build-image.sh` — the build command, meant to be shared with secure-rebuild; its variables are a contract
- `.github/scripts/image-matrix.sh` — the list of images in each group for the 4testing and stable workflows; `build.yaml` keeps its own
- A non-public package URL is passed as the `product_baseurl` build secret (bake reads it from `PRODUCT_BASEURL`), never as a build argument: arguments are recorded in the provenance, which gets published with the release

## Key Patterns

- Multi-stage Dockerfile with build targets for services, base/intermediate stages, and databases
- Three editions: Community, Enterprise (-ee), Developer (-de)
- Horizontal scaling of docservice and converter
- Non-root container execution (user `ds`, UID 101)
- All config via environment variables and `.env` file
- Multi-arch support: amd64, arm64

## Review Focus

**Security**: JWT enabled by default, non-root execution, secret handling
**Docker**: Multi-stage builds, image size, layer optimization
**Shell**: Quoting, error handling, entrypoint scripts
**Python**: Kubernetes observer scripts correctness
**Lua**: Balancer routing logic in config/balancer/lua/
**Config**: Nginx configs, supervisor configs, exposed ports

## Git Workflow

- **Main branch**: `master`
- **Integration branch**: `develop`
- **Branch naming**: `feature/*`, `bugfix/*`, `hotfix/*`, `release/*`
