# Database Systems II — PostgreSQL and Chinook

A team project that uses the Chinook sample database to explore PostgreSQL schema metadata and enforce database-level business rules with PL/pgSQL.

## Explore the SQL

| Path | Topics |
| --- | --- |
| [Chinook_PostgreSql.sql](Scripts/Chinook_PostgreSql.sql) | PostgreSQL setup for the sample database. |
| [Part 1](Scripts/Parte1) | Indexes, foreign keys, generated table definitions, and validation exercises. |
| [Part 2](Scripts/Parte2) | Business rules, employee and invoice triggers, a customer procedure, and invoice test scripts. |

Use a disposable PostgreSQL database for these exercises. Start with the configuration script in the relevant part and read it before running the next script. Some exercises alter schema objects, including indexes.

## Team

- David Lopes de Santana Vazquez
- Guilherme Pimentel Soares Lasmar
- João da Costa de Paula Antunes
- Lucas Camilo da Cunha
- Lucas Levy Guedes Xavier


## Reproduce the invoice checks

The [PostgreSQL workflow](.github/workflows/postgres.yml) loads Chinook into a fresh PostgreSQL 16 service and asserts all six invoice checks, covering the initial state, insert, quantity and unit-price updates, deletion, and a final consistency query. The Chinook setup script drops and recreates a database named `chinook`. Run it only in a disposable PostgreSQL instance.

From the repository root, the following commands use Docker without mapping a host port:

```sh
docker run --rm -d --name chinook-lab -e POSTGRES_HOST_AUTH_METHOD=trust postgres:16
docker exec chinook-lab pg_isready -U postgres
docker exec -i chinook-lab psql -X -v ON_ERROR_STOP=1 -U postgres -d postgres < Scripts/Chinook_PostgreSql.sql
docker exec -i chinook-lab psql -X -v ON_ERROR_STOP=1 -U postgres -d chinook < Scripts/Parte2/04_trigger_invoice_total.sql
docker exec -i chinook-lab psql -X -v ON_ERROR_STOP=1 -U postgres -d chinook < Scripts/Parte2/05_testes_invoice_total.sql
docker stop chinook-lab
```

Wait for `pg_isready` before loading the schema. The customer procedure example creates a `NOLOGIN` role for `SET ROLE` demonstrations.

### Invoice relationships

```mermaid
erDiagram
  CUSTOMER ||--o{ INVOICE : receives
  INVOICE ||--o{ INVOICE_LINE : contains
  TRACK ||--o{ INVOICE_LINE : references
```
