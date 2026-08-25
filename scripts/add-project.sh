#!/usr/bin/env bash
set -euo pipefail

# Use configured POSTGRES_PORT from .env, default to 5432 for backward compatibility.
POSTGRES_PORT="${POSTGRES_PORT:-5432}"

# Provisions an isolated PostgreSQL database and role for a project.
#
# Projects are provisioned on demand via this script instead of through
# PostgreSQL initialization scripts (docker-entrypoint-initdb.d). This
# allows new projects to be added without recreating the database volume.
#
# CREATE ROLE and CREATE DATABASE are executed as separate commands because
# PostgreSQL does not allow CREATE DATABASE inside a transaction block.
#
# All PostgreSQL commands run via docker compose exec -T so the host does
# not require a PostgreSQL client installation and output works cleanly
# in scripts.
#
# The project user is created as the database owner and receives only the
# required schema/database access. Application schemas, migrations, and
# data are intentionally outside the scope of this script.
#
# Inconsistent database/role states are reported rather than automatically
# cleaned up to avoid destructive operations on existing infrastructure.

usage() {
  cat <<EOF
Usage: $(basename "$0") <project_name>

Provisions an isolated PostgreSQL database and role for a project.

Example:
  $(basename "$0") myproject
EOF
  exit 1
}

validate_project_name() {
  local name="$1"
  if [[ ! "$name" =~ ^[a-z][a-z0-9_]*$ ]]; then
    echo "Error: Invalid project name '$name'." >&2
    echo "  Must start with a lowercase letter and contain only lowercase letters, numbers, and underscores." >&2
    exit 1
  fi
  if (( ${#name} > 63 )); then
    echo "Error: Project name must be 63 characters or fewer." >&2
    exit 1
  fi
}

generate_password() {
  openssl rand -hex 16
}

# Runs a SQL query against the PostgreSQL container.
# Uses -T to disable pseudo-TTY allocation for clean script output.
psql_query() {
  local db="$1"
  local query="$2"
  docker compose exec -T \
    -e PGPASSWORD="$POSTGRES_ADMIN_PASSWORD" \
    postgres psql -h localhost -p "${POSTGRES_PORT}" -U "$POSTGRES_ADMIN_USER" -d "$db" -tAc "$query"
}

verify_infrastructure() {
  local status
  status=$(docker compose ps postgres --status running --format '{{.Status}}' 2>/dev/null || echo "")

  if [[ ! "$status" =~ Up ]]; then
    echo "Error: PostgreSQL container is not running." >&2
    echo "  Run: docker compose up -d" >&2
    exit 1
  fi

  if ! psql_query "postgres" "SELECT 1" > /dev/null 2>&1; then
    echo "Error: Cannot connect to PostgreSQL with admin credentials." >&2
    echo "  Verify POSTGRES_ADMIN_USER and POSTGRES_ADMIN_PASSWORD in your .env file." >&2
    exit 1
  fi
}

# Checks both database and role existence independently to detect
# inconsistent states. Inconsistent states are reported as errors
# rather than auto-cleaned to avoid destructive operations.
check_project_state() {
  local project_name="$1"
  local db_name="$2"
  local user_name="$3"

  local db_exists role_exists

  db_exists=$(psql_query "postgres" "SELECT 1 FROM pg_database WHERE datname = '${db_name}'")
  role_exists=$(psql_query "postgres" "SELECT 1 FROM pg_roles WHERE rolname = '${user_name}'")

  if [[ "$db_exists" == "1" && "$role_exists" == "1" ]]; then
    echo "Project '${project_name}' already exists (database: ${db_name})."
    exit 0
  fi

  if [[ "$db_exists" == "1" && "$role_exists" != "1" ]]; then
    echo "Error: Database '${db_name}' exists but role '${user_name}' does not." >&2
    echo "  Inconsistent state detected. Manual cleanup required." >&2
    exit 1
  fi

  if [[ "$db_exists" != "1" && "$role_exists" == "1" ]]; then
    echo "Error: Role '${user_name}' exists but database '${db_name}' does not." >&2
    echo "  Inconsistent state detected. Manual cleanup required." >&2
    exit 1
  fi
}

# Each SQL statement runs separately because PostgreSQL does not allow
# CREATE DATABASE inside a transaction block.
create_project() {
  local user="$1"
  local pass="$2"
  local db="$3"

  psql_query "postgres" "CREATE ROLE ${user} LOGIN PASSWORD '${pass}'"
  psql_query "postgres" "CREATE DATABASE ${db} OWNER ${user}"
  psql_query "postgres" "REVOKE ALL ON DATABASE ${db} FROM PUBLIC"

  psql_query "$db" "REVOKE ALL ON SCHEMA public FROM PUBLIC"
  psql_query "$db" "GRANT ALL ON SCHEMA public TO ${user}"
}

# Verifies the project user can authenticate and create/drop objects
# in its own database.
verify_project() {
  local user="$1"
  local pass="$2"
  local db="$3"

  docker compose exec -T \
    -e PGPASSWORD="$pass" \
    postgres psql -h localhost -p "${POSTGRES_PORT}" -U "$user" -d "$db" -c "
      CREATE TABLE _verify_test (id int);
      DROP TABLE _verify_test;
    " > /dev/null 2>&1
}

main() {
  [[ $# -ne 1 ]] && usage

  local project_name="$1"
  local db_name="${project_name}_db"
  local user_name="${project_name}_user"

  validate_project_name "$project_name"

  if [[ -z "${POSTGRES_ADMIN_PASSWORD:-}" ]]; then
    echo "Error: POSTGRES_ADMIN_PASSWORD is not set." >&2
    exit 1
  fi

  verify_infrastructure
  check_project_state "$project_name" "$db_name" "$user_name"

  local password
  password=$(generate_password)

  create_project "$user_name" "$password" "$db_name"

  if ! verify_project "$user_name" "$password" "$db_name"; then
    echo "Error: Verification failed for project '${project_name}'." >&2
    exit 1
  fi

  cat <<EOF

Project provisioned: ${project_name}

  Database: ${db_name}
  User:     ${user_name}
  Password: ${password}

Connection string:
  postgresql://${user_name}:${password}@localhost:${POSTGRES_PORT}/${db_name}

Add to your project .env:
  DATABASE_URL=postgresql://${user_name}:${password}@localhost:${POSTGRES_PORT}/${db_name}

EOF
}

main "$@"
