# Database Systems II | PostgreSQL and Chinook

A team project that uses PostgreSQL 16 and the Chinook sample database to study schema metadata, invoice state transitions and business rules enforced with PL/pgSQL.

## Reproduce the lab

The commands below use Docker from a POSIX shell. Start with a disposable PostgreSQL instance. The Chinook setup recreates the database named `chinook`. Docker publishes no database port for this local example.

```sh
docker run --rm -d --name chinook-lab -e POSTGRES_HOST_AUTH_METHOD=trust postgres:16
docker exec chinook-lab pg_isready -U postgres
docker exec -i chinook-lab psql -X -v ON_ERROR_STOP=1 -U postgres -d postgres < Scripts/Chinook_PostgreSql.sql
docker cp Scripts chinook-lab:/tmp/lab-scripts
docker exec chinook-lab psql -X -v ON_ERROR_STOP=1 -U postgres -d chinook -f /tmp/lab-scripts/checks.sql
docker stop chinook-lab
```

Wait for `pg_isready` to report that connections are accepted. An existing disposable PostgreSQL 16 installation can run the same two SQL files via local `psql`. The [GitHub Actions workflow](.github/workflows/postgres.yml) uses the same check file on a fresh PostgreSQL service.

## What the examples exercise

| Topic | PostgreSQL behavior |
| --- | --- |
| [Schema metadata](Scripts/Parte1) | Catalog queries list indexes and foreign keys. A function generates draft table definitions with columns and primary and foreign keys. Use `pg_dump --schema-only` for a faithful schema export. |
| [Index maintenance](Scripts/Parte1/02_remover_indices_tabela.sql) | The procedure drops custom indexes in the public schema and skips indexes backing constraints. The checks exercise it on a synthetic table. |
| [Invoice states](Scripts/Parte1/05_validar_dte.sql) | A transition table defines the allowed changes. The test file verifies seven accepted or rejected transitions and their resulting states. |
| [Employees and customers](Scripts/Parte2) | The employee trigger rejects hiring dates before birth. Customer email uniqueness and nonblank values are table constraints. A restricted role can call the two procedures while direct table access remains restricted. The fixture uses reserved `example.test` addresses. |
| [Invoice totals](Scripts/Parte2/04_trigger_invoice_total.sql) | A trigger applies line changes atomically to the stored total. Moving a line updates both invoices. The checks cover the original six invoice scenarios, line moves, foreign keys and rollback. |

The check file runs the exercises in a single transaction with a savepoint for the invoice move and rolls back its changes. The invoice total is derived from line operations. Direct administrative edits to the stored total bypass that rule. The lab checks cover one-session transactions.

```mermaid
erDiagram
    EMPLOYEE o|--o{ CUSTOMER : supports
    CUSTOMER ||--o{ INVOICE : receives
    INVOICE ||--o{ INVOICE_LINE : contains
    TRACK ||--o{ INVOICE_LINE : references
```

## Team

- David Lopes de Santana Vazquez
- Guilherme Pimentel Soares Lasmar
- João da Costa de Paula Antunes
- Lucas Camilo da Cunha
- Lucas Levy Guedes Xavier

David's recorded work includes the [initial PostgreSQL setup](https://github.com/Davidlopes99/Trabalho-em-Grupo-T1-BD2/commit/b84a550), [index listing](https://github.com/Davidlopes99/Trabalho-em-Grupo-T1-BD2/commit/5e640c1) and [table DDL reconstruction](https://github.com/Davidlopes99/Trabalho-em-Grupo-T1-BD2/commit/8db75dc). The expanded regression suite and targeted integrity changes were added in an AI-assisted portfolio update.
