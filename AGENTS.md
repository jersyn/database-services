# Database Services Infrastructure

Centralized database infrastructure providing PostgreSQL and Redis for multiple projects.

## Key Commands

```bash
# Start infrastructure
docker compose up -d

# Provision new project database
./scripts/add-project.sh <project_name>

# Check infrastructure status
docker compose ps
```

## Architecture

- **PostgreSQL 18.x**: Shared instance with isolated databases per project (docker-compose uses `postgres:18-alpine`)
- **Redis 8.x**: Shared instance with password authentication (docker-compose uses `redis:8-alpine`)
- Versions use major-version Docker tags; concrete minor/patch versions may change within the selected major version. Major-version upgrades are explicit project maintenance updates.
- **PostgreSQL project isolation**: Each project gets `{project_name}_db` database and `{project_name}_user` role

## Environment Variables

Required in `.env` (copy from `.env.example`):
- `POSTGRES_ADMIN_USER`, `POSTGRES_ADMIN_PASSWORD`, `POSTGRES_ADMIN_DB`
- `POSTGRES_PORT` (default: 5432 in docker-compose)
- `REDIS_PASSWORD`, `REDIS_PORT` (default: 6379 in docker-compose)

## Project Provisioning

The `add-project.sh` script:
- Validates project names (lowercase, alphanumeric + underscore, max 63 chars)
- Creates database and role with generated password
- Verifies connectivity
- Outputs the PostgreSQL connection string using the configured `POSTGRES_PORT`.

## Ports

| Service    | Container Port | Host Port |
|------------|----------------|-----------|
| PostgreSQL | 5432           | `<postgres_port>` |
| Redis      | 6379           | `<redis_port>` |

Host ports are configured in `.env` via `POSTGRES_PORT` and `REDIS_PORT`.

## Redis Key Naming

Redis project-level isolation is based on the `<project>:<domain>:<key>` naming convention:
- `database-services` defines the convention and provides examples (e.g., `<project_name>:session:abc123`)
- Consuming projects are responsible for using the correct project namespace for all Redis keys
- Redis logical databases are not an isolation boundary
- `database-services` does not create or manage project-specific Redis keys

## PostgreSQL Configuration

- **Timeouts**: `idle_in_transaction_session_timeout = 30s`, `statement_timeout = 30s`
- **Logging**: DDL statements logged, queries slower than 1 second logged
- **Memory**: `work_mem = 8MB`, `shared_buffers = 128MB`

## Redis Configuration

- **Memory**: 256MB limit with `noeviction` policy (writes fail when full instead of silently evicting other projects' keys)
- **Persistence**: AOF enabled with `everysec` sync

## Available Skills

- `postgres-patterns`: PostgreSQL schema design, indexing, security
- `redis-core`: Redis data structure selection and modeling
- `multi-stage-dockerfile`: Docker optimization patterns
- `git-commit`: Conventional commit message generation

## Credential Management

- `database-services` provisions project credentials via `add-project.sh`