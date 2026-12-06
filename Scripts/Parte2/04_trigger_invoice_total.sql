/**********************************************************************
4. A base original do Chinook possui uma coluna Total na tabela Invoice representada
de forma redundante com as informações contidas nas colunas UnitPrice e
Quantity na tabela InvoiceLine. Podemos identificar nesse caso uma regra
semântica onde o valor Total de um Invoice deve ser igual à soma de UnitPrice *
Quantity de todos os registros de InvoiceLine relacionados a um Invoice.
Implementar uma solução que garanta a integridade dessa regra.
**********************************************************************/


/*
=======================================================================
REGRA SEMÂNTICA
=======================================================================

O valor armazenado em invoice.total deve ser igual a:

SUM(invoice_line.unit_price * invoice_line.quantity)

A solução utiliza uma trigger executada após operações de INSERT,
UPDATE ou DELETE na tabela invoice_line.

O total armazenado é atualizado pela diferença entre o valor antigo e o novo.
A instalação sincroniza os totais existentes com suas linhas.
*/


DROP TRIGGER IF EXISTS trg_atualiza_total_invoice
ON invoice_line;

DROP FUNCTION IF EXISTS trg_recalcula_total_invoice();


CREATE OR REPLACE FUNCTION trg_recalcula_total_invoice()
RETURNS TRIGGER AS $$
DECLARE
    old_amount NUMERIC := 0;
    new_amount NUMERIC := 0;
BEGIN
    IF TG_OP <> 'INSERT' THEN
        old_amount := OLD.unit_price * OLD.quantity;
    END IF;
    IF TG_OP <> 'DELETE' THEN
        new_amount := NEW.unit_price * NEW.quantity;
    END IF;

    IF TG_OP = 'INSERT' THEN
        UPDATE invoice SET total = total + new_amount WHERE invoice_id = NEW.invoice_id;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE invoice SET total = total - old_amount WHERE invoice_id = OLD.invoice_id;
    ELSIF OLD.invoice_id = NEW.invoice_id THEN
        UPDATE invoice SET total = total + new_amount - old_amount WHERE invoice_id = NEW.invoice_id;
    ELSE
        -- Lock both invoices in key order for a single line move.
        PERFORM invoice_id FROM invoice
        WHERE invoice_id IN (OLD.invoice_id, NEW.invoice_id)
        ORDER BY invoice_id FOR NO KEY UPDATE;

        UPDATE invoice SET total = total - old_amount WHERE invoice_id = OLD.invoice_id;
        UPDATE invoice SET total = total + new_amount WHERE invoice_id = NEW.invoice_id;
    END IF;
    RETURN NULL; -- AFTER triggers ignore the return value.
END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER trg_atualiza_total_invoice
AFTER INSERT OR UPDATE OR DELETE
ON invoice_line
FOR EACH ROW
EXECUTE FUNCTION trg_recalcula_total_invoice();


UPDATE invoice i
SET total = (
    SELECT COALESCE(
        SUM(il.unit_price * il.quantity),
        0
    )
    FROM invoice_line il
    WHERE il.invoice_id = i.invoice_id
);


SELECT
    i.invoice_id,
    i.total AS total_invoice,
    COALESCE(
        SUM(il.unit_price * il.quantity),
        0
    ) AS total_calculado,
    CASE
        WHEN i.total = COALESCE(
            SUM(il.unit_price * il.quantity),
            0
        )
        THEN 'CORRETO'
        ELSE 'INCORRETO'
    END AS resultado
FROM invoice i
LEFT JOIN invoice_line il
    ON il.invoice_id = i.invoice_id
GROUP BY
    i.invoice_id,
    i.total
ORDER BY
    i.invoice_id;


SELECT
    'Trigger de integridade de invoice.total criada com sucesso.'
    AS status;
