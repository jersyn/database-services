# 🗄️ Database Services

Centralized database infrastructure for multiple projects.

This repository provides and manages the database technologies required by multiple projects, independently from their application repositories. A single infrastructure instance can support multiple projects, while each project maintains its own isolated database, data store, or namespace within the available database services.

The goal is to provide a consistent and reusable database infrastructure that portfolio projects can connect to directly, without requiring developers to install, configure, or maintain individual database services on their local machines. Each project uses the centralized infrastructure as its database environment through its predefined connection configuration.

New database technologies can be added as future projects introduce different storage and persistence requirements.

## 🔧 Initial Services

* 🐘 **PostgreSQL 18.6** — Shared relational database infrastructure with an isolated database for each project.
* 🔴 **Redis 8.10.2** — Shared in-memory data infrastructure with project-level isolation.

### Pinned Versions

| Technology | Exact version | Image tag |
|------------|---------------|-----------|
| PostgreSQL | 18.6 | `postgres:18.6-alpine` |
| Redis      | 8.10.2 | `redis:8.10.2-alpine` |

> **Note:** Image versions are pinned to exact patch releases in `docker-compose.yml`, so every project integrating this service always gets the same PostgreSQL and Redis version. Ambiguous tags (`latest`, `18`, `8`) are not used. Patch/minor upgrades are explicit maintenance updates that edit `docker-compose.yml`; major-version upgrades (PostgreSQL 19, Redis 9) are performed only as deliberate project maintenance updates.

## 🔒 Isolation Model

* **PostgreSQL**: Each project receives a dedicated database (`{project}_db`) and role (`{project}_user`). Projects must never share databases or roles.
* **Redis**: Shared instance using project-level key namespaces for isolation. All keys must follow `<project>:<domain>:<key>` (e.g., `<project_name>:session:abc123`). Redis logical databases are not an isolation boundary.

## 📐 Principles

* 🏗️ Centralized database infrastructure
* 🔗 One infrastructure instance for multiple projects
* 🔒 Isolated database resources per project
* 📦 Containerized infrastructure
* 💻 No database installation required on the host machine
* 🧩 Application repositories remain independent from database infrastructure
* ⚙️ Consistent database connection configuration across projects
* ➕ Extensible to additional database technologies

## 🚀 Getting Started

### Prerequisites

* Docker and Docker Compose

### Setup

1. Clone this repository
2. Copy `.env.example` to `.env` and update the values:

```bash
cp .env.example .env
```

3. Start the infrastructure:

```bash
docker compose up -d
```

### Adding a Project

Run the provisioning script to create an isolated database and role:

```bash
./scripts/add-project.sh <project_name>
```

The script will output the connection string. Add it to your project's `.env` file:

```bash
DATABASE_URL=postgresql://<project_name>_user:<password>@localhost:<postgres_port>/<project_name>_db
REDIS_URL=redis://:<redis_password>@localhost:<redis_port>/0
```

The `/0` Redis logical database is not an isolation boundary; project isolation is provided exclusively through key namespaces.

Credentials are provisioned by `database-services`.

### Ports

| Service    | Container Port | Host Port |
|------------|----------------|-----------|
| PostgreSQL | 5432           | `<postgres_port>` |
| Redis      | 6379           | `<redis_port>` |

Host ports are configured in `.env` via `POSTGRES_PORT` and `REDIS_PORT`.