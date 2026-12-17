-- dimensão de clientes: uma linha por customer_id
-- executar após o arquivo 08_fato_pedidos.sql em um banco novo.

-- 1. conferência dos identificadores
-- customer_unique_id pode se repetir quando o mesmo consumidor faz novos pedidos.

SELECT
    COUNT(*) AS total_registros,
    COUNT(DISTINCT customer_id) AS clientes_distintos,
    COUNT(DISTINCT customer_unique_id) AS clientes_unique,
    COUNT(*) FILTER (WHERE customer_id IS NULL) AS clientes_nulos
FROM olist_customers oc;

-- 2. criação da dimensão
-- padroniza cidade e uf para facilitar os filtros geográficos.

CREATE TABLE dim_clientes AS
SELECT
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix AS cep_prefixo,
    UPPER(TRIM(customer_city)) AS cidade,
    UPPER(TRIM(customer_state)) AS estado
FROM olist_customers;

-- 3. definição da chave primária

ALTER TABLE dim_clientes
ADD CONSTRAINT pk_customer_id
PRIMARY KEY (customer_id);

-- 4. validação da dimensão
-- resultados esperados: 99441 | 99441 | 0 | 0 | 27

SELECT
    COUNT(*) AS total_registros,
    COUNT(DISTINCT customer_id) AS clientes_distintos,
    COUNT(*) - COUNT(DISTINCT customer_id) AS duplicidades_ou_nulos,
    COUNT(*) FILTER (WHERE customer_id IS NULL) AS clientes_nulos,
    COUNT(DISTINCT estado) AS estados_distintos
FROM dim_clientes;

-- 5. relacionamento da fato com a dimensão
-- remove a fk antiga para a tabela de origem, caso exista.

ALTER TABLE fato_pedidos
DROP CONSTRAINT IF EXISTS fk_customer_id,
ADD CONSTRAINT fk_fato_pedidos_clientes
FOREIGN KEY (customer_id)
REFERENCES dim_clientes (customer_id);

-- 6. validação da integridade referencial
-- resultado esperado: 0

SELECT
    COUNT(*) AS pedidos_sem_cliente
FROM fato_pedidos f
LEFT JOIN dim_clientes d
    ON f.customer_id = d.customer_id
WHERE d.customer_id IS NULL;
