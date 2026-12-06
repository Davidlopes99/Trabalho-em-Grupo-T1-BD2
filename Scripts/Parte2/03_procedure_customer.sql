ALTER TABLE public.customer
    ADD CONSTRAINT customer_email_unique UNIQUE (email),
    ADD CONSTRAINT customer_email_not_blank CHECK (btrim(email) <> '');

/************************
  PARTE 3 — Stored Procedures + Controle de Permissões
  Regra Semântica 2: e-mail de cliente deve ser único e obrigatório.
  A manipulação da tabela customer só é permitida via procedure.
************************/

/* ===================================================================
   PASSO 1 — Criar o usuário restrito
   =================================================================== */
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_roles WHERE rolname = 'usr_customer_app'
    ) THEN
        CREATE ROLE usr_customer_app NOLOGIN;
    END IF;
END
$$;

-- Garante que o usuário NÃO tenha acesso direto à tabela
REVOKE ALL PRIVILEGES ON TABLE customer FROM usr_customer_app;

-- Concede acesso ao schema para que o usuário consiga "enxergar" os objetos
GRANT USAGE ON SCHEMA public TO usr_customer_app;


/* ===================================================================
   PASSO 2 — Procedure: inserir cliente com validação de e-mail único
   =================================================================== */
CREATE OR REPLACE PROCEDURE sp_inserir_customer(
    p_customer_id    INTEGER,
    p_first_name     VARCHAR,
    p_last_name      VARCHAR,
    p_email          VARCHAR,
    p_company        VARCHAR  DEFAULT NULL,
    p_address        VARCHAR  DEFAULT NULL,
    p_city           VARCHAR  DEFAULT NULL,
    p_state          VARCHAR  DEFAULT NULL,
    p_country        VARCHAR  DEFAULT NULL,
    p_postal_code    VARCHAR  DEFAULT NULL,
    p_phone          VARCHAR  DEFAULT NULL,
    p_fax            VARCHAR  DEFAULT NULL,
    p_support_rep_id INTEGER DEFAULT NULL
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, pg_temp
AS $$
BEGIN
    -- Inserção segura
    INSERT INTO public.customer (
        customer_id, first_name, last_name, company,
        address, city, state, country, postal_code,
        phone, fax, email, support_rep_id
    ) VALUES (
        p_customer_id, p_first_name, p_last_name, p_company,
        p_address, p_city, p_state, p_country, p_postal_code,
        p_phone, p_fax, p_email, p_support_rep_id
    );

    RAISE NOTICE 'Cliente % % inserido com sucesso (id=%).',
        p_first_name, p_last_name, p_customer_id;
END;
$$;


/* ===================================================================
   PASSO 3 — Procedure: atualizar e-mail do cliente com mesma validação
   =================================================================== */
CREATE OR REPLACE PROCEDURE sp_atualizar_email_customer(
    p_customer_id INTEGER,
    p_novo_email  VARCHAR
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, pg_temp
AS $$
BEGIN
    UPDATE public.customer
    SET email = p_novo_email
    WHERE customer_id = p_customer_id;
    IF NOT FOUND THEN
        RAISE no_data_found USING MESSAGE = 'Cliente não encontrado.';
    END IF;

    RAISE NOTICE 'E-mail do cliente id=% atualizado para "%".',
        p_customer_id, p_novo_email;
END;
$$;


/* ===================================================================
   PASSO 4 — Conceder EXECUTE nas procedures ao usuário restrito
   =================================================================== */
REVOKE ALL ON PROCEDURE public.sp_inserir_customer(INTEGER, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR, INTEGER) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_inserir_customer(
    INTEGER, VARCHAR, VARCHAR, VARCHAR,
    VARCHAR, VARCHAR, VARCHAR, VARCHAR, VARCHAR,
    VARCHAR, VARCHAR, VARCHAR, INTEGER
) TO usr_customer_app;

REVOKE ALL ON PROCEDURE public.sp_atualizar_email_customer(INTEGER, VARCHAR) FROM PUBLIC;
GRANT EXECUTE ON PROCEDURE sp_atualizar_email_customer(
    INTEGER, VARCHAR
) TO usr_customer_app;
