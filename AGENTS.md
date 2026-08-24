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

- **PostgreSQL 16**: Shared instance with isolated databases per project
- **Redis 7**: Shared instance with password authentication
- **Project isolation**: Each project gets `{project_name}_db` database and `{project_name}_user` role

## Environment Variables

Required in `.env` (copy from `.env.example`):
- `POSTGRES_ADMIN_USER`, `POSTGRES_ADMIN_PASSWORD`, `POSTGRES_ADMIN_DB`
- `POSTGRES_PORT` (default: 5432)
- `REDIS_PASSWORD`, `REDIS_PORT` (default: 6379)

## Project Provisioning

The `add-project.sh` script:
- Validates project names (lowercase, alphanumeric + underscore, max 63 chars)
- Creates database and role with generated password
- Verifies connectivity
- Outputs connection string for project `.env`

## Ports

| Service   | Default Port |
|-----------|--------------|
| PostgreSQL | 5432        |
| Redis     | 6379         |

## Available Skills

- `postgres-patterns`: PostgreSQL schema design, indexing, security
- `redis-core`: Redis data structure selection and modeling
- `multi-stage-dockerfile`: Docker optimization patterns
- `git-commit`: Conventional commit message generation

## Constraints

- Infrastructure must be running before provisioning projects
- PostgreSQL doesn't allow CREATE DATABASE inside transaction blocks
- Project names must follow PostgreSQL identifier rules
- `.env` file contains secrets and is gitignored