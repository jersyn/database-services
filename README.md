# 🗄️ Database Services

Centralized database infrastructure for multiple projects.

This repository provides and manages the database technologies required by multiple projects, independently from their application repositories. A single infrastructure instance can support multiple projects, while each project maintains its own isolated database, data store, or namespace within the available database services.

The goal is to provide a consistent and reusable database infrastructure that portfolio projects can connect to directly, without requiring developers to install, configure, or maintain individual database services on their local machines. Each project uses the centralized infrastructure as its database environment through its predefined connection configuration.

New database technologies can be added as future projects introduce different storage and persistence requirements.

## 🚀 Initial Services

* 🐘 **PostgreSQL** — Shared relational database infrastructure with an isolated database for each project.
* 🔴 **Redis** — Shared in-memory data infrastructure with project-level isolation.

## 📐 Principles

* 🏗️ Centralized database infrastructure
* 🔗 One infrastructure instance for multiple projects
* 🔒 Isolated database resources per project
* 📦 Containerized infrastructure
* 💻 No database installation required on the host machine
* 🧩 Application repositories remain independent from database infrastructure
* ⚙️ Consistent database connection configuration across projects
* ➕ Extensible to additional database technologies