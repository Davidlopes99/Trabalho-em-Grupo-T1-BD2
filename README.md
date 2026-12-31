# Database Systems II | PostgreSQL and Chinook

A team project that uses **PostgreSQL 16** and the **Chinook** sample database to explore system catalog metadata, index maintenance, DDL reconstruction, invoice state transitions, role permissions, and business rules enforced with PL/pgSQL triggers and stored procedures.

[Portfolio case study](https://davidlopes99.github.io/projetos/banco-de-dados-ii/) · [GitHub Actions CI (PostgreSQL 16)](https://github.com/Davidlopes99/Trabalho-em-Grupo-T1-BD2/actions)

## Individual contributions highlighted (David Lopes)

In this 5-person team project, David Lopes handled the [initial PostgreSQL setup](https://github.com/Davidlopes99/Trabalho-em-Grupo-T1-BD2/commit/b84a550) and implemented two PostgreSQL catalog/PL/pgSQL scripts in Part 1:

1. **[`Scripts/Parte1/01_listar_indices.sql`](Scripts/Parte1/01_listar_indices.sql)** ([commit `5e640c1`](https://github.com/Davidlopes99/Trabalho-em-Grupo-T1-BD2/commit/5e640c1)) — **PostgreSQL skills demonstrated:** joining internal catalog views (`pg_index`, `pg_class`, `pg_namespace`, `pg_attribute`), array membership lookup (`col.attnum = ANY(ix.indkey)`), uniqueness/PK flags (`indisunique`, `indisprimary`), and ordered column aggregation (`string_agg(... ORDER BY col.attnum)`).
2. **[`Scripts/Parte1/04_gerar_create_tables.sql`](Scripts/Parte1/04_gerar_create_tables.sql)** ([commit `8db75dc`](https://github.com/Davidlopes99/Trabalho-em-Grupo-T1-BD2/commit/8db75dc)) — **PostgreSQL skills demonstrated:** PL/pgSQL set-returning function (`RETURNS TABLE`), schema introspection over `pg_class`, `pg_attribute`, and `pg_constraint`, safe SQL identifier quoting (`quote_ident`), type formatting (`pg_catalog.format_type`), and constraint reconstruction (`pg_catalog.pg_get_constraintdef`) ordered by PK then FK.

### Real query output examples (Chinook on PostgreSQL 16)

Excerpt from running `Scripts/Parte1/01_listar_indices.sql` against the loaded Chinook schema:

```text
 esquema |    tabela      |             indice             | unico | chave_primaria |       colunas
---------+----------------+--------------------------------+-------+----------------+----------------------
 public  | album          | album_artist_id_idx            | f     | f              | artist_id
 public  | album          | album_pkey                     | t     | t              | album_id
 public  | customer       | customer_pkey                  | t     | t              | customer_id
 public  | customer       | customer_support_rep_id_idx    | f     | f              | support_rep_id
 public  | employee       | employee_pkey                  | t     | t              | employee_id
 public  | employee       | employee_reports_to_idx        | f     | f              | reports_to
 public  | invoice        | invoice_customer_id_idx        | f     | f              | customer_id
 public  | invoice        | invoice_pkey                   | t     | t              | invoice_id
 public  | invoice_line   | invoice_line_invoice_id_idx    | f     | f              | invoice_id
 public  | invoice_line   | invoice_line_pkey              | t     | t              | invoice_line_id
 public  | invoice_line   | invoice_line_track_id_idx      | f     | f              | track_id
 public  | playlist_track | playlist_track_pkey            | t     | t              | playlist_id, track_id
```

Excerpt from running `SELECT tabela, comando_create FROM public.gerar_create_tables('public')` (`Scripts/Parte1/04_gerar_create_tables.sql`):

```sql
CREATE TABLE public.invoice_line
(
    invoice_line_id integer NOT NULL,
    invoice_id integer NOT NULL,
    track_id integer NOT NULL,
    unit_price numeric(10,2) NOT NULL,
    quantity integer NOT NULL,
    CONSTRAINT invoice_line_pkey PRIMARY KEY (invoice_line_id),
    CONSTRAINT invoice_line_invoice_id_fkey FOREIGN KEY (invoice_id) REFERENCES invoice(invoice_id),
    CONSTRAINT invoice_line_track_id_fkey FOREIGN KEY (track_id) REFERENCES track(track_id)
);
```

## Reproduce the lab

Start with a disposable PostgreSQL 16 container (no host port published). `Chinook_PostgreSql.sql` creates the `chinook` database from scratch, and `checks.sql` validates every exercise inside a transaction with rollback.

### Linux / macOS (POSIX shell)

```sh
docker run --rm -d --name chinook-lab -e POSTGRES_HOST_AUTH_METHOD=trust postgres:16
until docker exec chinook-lab pg_isready -U postgres; do sleep 1; done
docker exec -i chinook-lab psql -X -v ON_ERROR_STOP=1 -U postgres -d postgres < Scripts/Chinook_PostgreSql.sql
docker cp Scripts chinook-lab:/tmp/lab-scripts
docker exec chinook-lab psql -X -v ON_ERROR_STOP=1 -U postgres -d chinook -f /tmp/lab-scripts/checks.sql
# Run individual catalog/DDL scripts directly:
docker exec chinook-lab psql -X -U postgres -d chinook -f /tmp/lab-scripts/Parte1/01_listar_indices.sql
docker exec chinook-lab psql -X -U postgres -d chinook -f /tmp/lab-scripts/Parte1/04_gerar_create_tables.sql
docker stop chinook-lab
```

### Windows PowerShell

```powershell
docker run --rm -d --name chinook-lab -e POSTGRES_HOST_AUTH_METHOD=trust postgres:16
while ($true) { docker exec chinook-lab pg_isready -U postgres; if ($LASTEXITCODE -eq 0) { break }; Start-Sleep -Seconds 1 }
Get-Content -Raw Scripts/Chinook_PostgreSql.sql | docker exec -i chinook-lab psql -X -v ON_ERROR_STOP=1 -U postgres -d postgres
docker cp Scripts chinook-lab:/tmp/lab-scripts
docker exec chinook-lab psql -X -v ON_ERROR_STOP=1 -U postgres -d chinook -f /tmp/lab-scripts/checks.sql
# Run individual catalog/DDL scripts directly:
docker exec chinook-lab psql -X -U postgres -d chinook -f /tmp/lab-scripts/Parte1/01_listar_indices.sql
docker exec chinook-lab psql -X -U postgres -d chinook -f /tmp/lab-scripts/Parte1/04_gerar_create_tables.sql
docker stop chinook-lab
```

An existing disposable PostgreSQL 16 installation can run the same SQL files via local `psql`. The [GitHub Actions workflow](.github/workflows/postgres.yml) executes `Chinook_PostgreSql.sql` and `checks.sql` against a fresh `postgres:16` service on every push.

## What the examples exercise

| Topic | Script(s) | PostgreSQL behavior |
| --- | --- | --- |
| Index catalog inspection | [01_listar_indices.sql](Scripts/Parte1/01_listar_indices.sql) | Queries `pg_index`, `pg_class`, `pg_namespace`, and `pg_attribute` to list indexes, uniqueness, PK status, and indexed columns. |
| Dynamic DDL generation | [04_gerar_create_tables.sql](Scripts/Parte1/04_gerar_create_tables.sql) | PL/pgSQL function reconstructing draft `CREATE TABLE` statements with columns, types, `NOT NULL`, PKs, and FKs (use `pg_dump --schema-only` for full production exports). |
| Foreign key & index maintenance | [02_remover_indices_tabela.sql](Scripts/Parte1/02_remover_indices_tabela.sql), [03_listar_chaves_estrangeiras.sql](Scripts/Parte1/03_listar_chaves_estrangeiras.sql) | Lists foreign keys and drops custom indexes in `public` while skipping constraint-backing indexes. |
| Invoice state transitions | [05_validar_dte.sql](Scripts/Parte1/05_validar_dte.sql) | Transition table defining allowed invoice state changes, verified across seven accepted/rejected transitions. |
| Employees & customers | [01_regras_semanticas.sql](Scripts/Parte2/01_regras_semanticas.sql), [02_trigger_employee.sql](Scripts/Parte2/02_trigger_employee.sql), [03_procedure_customer.sql](Scripts/Parte2/03_procedure_customer.sql) | Employee trigger rejects `hire_date < birth_date`; customer email uniqueness/nonblank constraints; restricted role calling stored procedures without direct table access. |
| Invoice totals | [04_trigger_invoice_total.sql](Scripts/Parte2/04_trigger_invoice_total.sql) | Trigger recalculating `invoice.total` atomically on line insert/update/delete, including moving a line between invoices. |

The check file runs the exercises in a single transaction with a savepoint for the invoice move and rolls back its changes. The invoice total is derived from line operations; direct administrative edits to the stored total bypass that rule. The lab checks cover one-session transactions.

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

David's recorded work includes the [initial PostgreSQL setup](https://github.com/Davidlopes99/Trabalho-em-Grupo-T1-BD2/commit/b84a550), [index listing](https://github.com/Davidlopes99/Trabalho-em-Grupo-T1-BD2/commit/5e640c1), and [table DDL reconstruction](https://github.com/Davidlopes99/Trabalho-em-Grupo-T1-BD2/commit/8db75dc). The expanded regression suite (`Scripts/checks.sql`) and targeted integrity checks were added in a later AI-assisted portfolio update.
