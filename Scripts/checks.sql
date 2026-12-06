\set ON_ERROR_STOP on

BEGIN;
\ir Parte1/00_configuracao.sql
\ir Parte1/01_listar_indices.sql
\ir Parte1/02_remover_indices_tabela.sql
\ir Parte1/03_listar_chaves_estrangeiras.sql
\ir Parte1/04_gerar_create_tables.sql

CREATE TABLE public.lab_index_example (id integer PRIMARY KEY, code integer UNIQUE, data integer);
CREATE INDEX lab_index_example_data_idx ON public.lab_index_example (data);
CALL public.remover_indices_tabela('lab_index_example');

DO $$
BEGIN
    IF to_regclass('public.lab_index_example_data_idx') IS NOT NULL
       OR to_regclass('public.lab_index_example_pkey') IS NULL
       OR to_regclass('public.lab_index_example_code_key') IS NULL THEN
        RAISE EXCEPTION 'Expected only the custom index to be removed';
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM public.gerar_create_tables('public')
        WHERE tabela = 'invoice_line' AND comando_create LIKE '%FOREIGN KEY%'
    ) THEN
        RAISE EXCEPTION 'Expected DDL to include the invoice-line references';
    END IF;
END;
$$;

\ir Parte1/05_validar_dte.sql
\ir Parte1/05.1_testes_dte.sql
DO $$
BEGIN
    IF (SELECT count(*) FROM resultado_testes_dte) <> 7 OR EXISTS (
        SELECT 1 FROM resultado_testes_dte
        WHERE (resultado_obtido, status_final) IS DISTINCT FROM (
            CASE WHEN id IN (1, 2, 3, 7) THEN 'Permitiu corretamente'
                 ELSE 'Bloqueou corretamente' END,
            (ARRAY['PAGA', 'CANCELADA', 'CANCELADA', 'PAGA', 'CANCELADA', 'CANCELADA', 'ABERTA'])[id]
        )
    ) THEN
        RAISE EXCEPTION 'Invoice state regression';
    END IF;
END;
$$;

\ir Parte2/00_configuracao_parte2.sql
\ir Parte2/01_regras_semanticas.sql
\ir Parte2/02_trigger_employee.sql
\ir Parte2/03_procedure_customer.sql

INSERT INTO public.employee (employee_id, last_name, first_name, birth_date, hire_date)
VALUES (900001, 'Example', 'Employee', DATE '1995-01-01', DATE '2024-01-01');

DO $$
BEGIN
    BEGIN
        UPDATE public.employee SET hire_date = DATE '1990-01-01' WHERE employee_id = 900001;
    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM NOT LIKE 'Regra semântica violada:%' THEN RAISE; END IF;
        RETURN;
    END;
    RAISE EXCEPTION 'Employee date trigger accepted invalid dates';
END;
$$;

CREATE ROLE lab_unrelated NOLOGIN;
DO $$
BEGIN
    IF has_function_privilege('lab_unrelated', 'public.sp_atualizar_email_customer(integer,character varying)', 'EXECUTE') THEN
        RAISE EXCEPTION 'Unrelated role can update customers through the procedure';
    END IF;
END;
$$;

SET ROLE usr_customer_app;
CALL public.sp_inserir_customer(900001, 'Example', 'Customer', 'before@example.test');
CALL public.sp_atualizar_email_customer(900001, 'after@example.test');
DO $$
BEGIN
    IF has_table_privilege('public.customer', 'SELECT,INSERT,UPDATE') THEN
        RAISE EXCEPTION 'Application role has direct table access';
    END IF;
    BEGIN
        CALL public.sp_inserir_customer(900002, 'Duplicate', 'Customer', 'after@example.test');
        RAISE EXCEPTION 'Duplicate email was accepted';
    EXCEPTION WHEN unique_violation THEN NULL;
    END;
    BEGIN
        CALL public.sp_atualizar_email_customer(900001, '   ');
        RAISE EXCEPTION 'Blank email was accepted';
    EXCEPTION WHEN check_violation THEN NULL;
    END;
    BEGIN
        CALL public.sp_inserir_customer(900003, 'Missing', 'Email', NULL);
        RAISE EXCEPTION 'Null email was accepted';
    EXCEPTION WHEN not_null_violation THEN NULL;
    END;
END;
$$;
RESET ROLE;
DO $$
BEGIN
    IF (SELECT email FROM public.customer WHERE customer_id = 900001)
        IS DISTINCT FROM 'after@example.test' THEN
        RAISE EXCEPTION 'Expected the procedure to store the new address';
    END IF;
END;
$$;

\ir Parte2/04_trigger_invoice_total.sql
\ir Parte2/05_testes_invoice_total.sql
DO $$
BEGIN
    IF (SELECT count(*) FROM resultado_testes_invoice_total) <> 6 OR EXISTS (
        SELECT 1 FROM resultado_testes_invoice_total WHERE situacao IS DISTINCT FROM 'APROVADO'
    ) THEN
        RAISE EXCEPTION 'Invoice total regression';
    END IF;
END;
$$;

SAVEPOINT before_move;
INSERT INTO public.invoice_line (invoice_line_id, invoice_id, track_id, unit_price, quantity)
VALUES (900001, 1, 1, 5.00, 2);
UPDATE public.invoice_line SET invoice_id = 2 WHERE invoice_line_id = 900001;
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM public.invoice i
        WHERE i.invoice_id IN (1, 2) AND i.total IS DISTINCT FROM (
            SELECT COALESCE(SUM(unit_price * quantity), 0)
            FROM public.invoice_line WHERE invoice_id = i.invoice_id
        )
    ) THEN
        RAISE EXCEPTION 'Moving a line did not update both invoices';
    END IF;
    BEGIN
        INSERT INTO public.invoice_line VALUES (900002, 999999, 1, 1.00, 1);
        RAISE EXCEPTION 'Missing invoice foreign key was accepted';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
    BEGIN
        INSERT INTO public.invoice_line VALUES (900003, 1, 999999, 1.00, 1);
        RAISE EXCEPTION 'Missing track foreign key was accepted';
    EXCEPTION WHEN foreign_key_violation THEN NULL;
    END;
END;
$$;
ROLLBACK TO before_move;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM public.invoice_line WHERE invoice_line_id = 900001)
       OR EXISTS (
           SELECT 1 FROM public.invoice i WHERE i.invoice_id IN (1, 2)
           AND i.total IS DISTINCT FROM (
               SELECT COALESCE(SUM(unit_price * quantity), 0)
               FROM public.invoice_line WHERE invoice_id = i.invoice_id
           )
       ) THEN
        RAISE EXCEPTION 'Rollback failed to restore the line and totals';
    END IF;
END;
$$;

ROLLBACK;
SELECT 'Chinook lab checks passed' AS result;
