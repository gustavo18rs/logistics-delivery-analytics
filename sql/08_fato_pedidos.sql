-- tabela fato: uma linha por pedido
-- executar a criação em um banco onde a tabela ainda não exista.

-- 1. criação da tabela fato

CREATE TABLE fato_pedidos AS
WITH itens AS (
    -- agrega os itens antes do join para manter uma linha por pedido.
    SELECT
        order_id,
        SUM(price) AS valor_produtos,
        SUM(freight_value) AS valor_frete,
        COUNT(*) AS quantidade_itens
    FROM olist_order_items
    GROUP BY order_id
    -- descarta grupos com preço ou frete nulo.
    HAVING COUNT(*) = COUNT(price)
       AND COUNT(*) = COUNT(freight_value)
),

base_pedidos AS (
    SELECT
        o.order_id,
        o.customer_id,
        o.order_status,
        o.order_purchase_timestamp,
        o.order_approved_at,
        o.order_delivered_carrier_date,
        o.order_delivered_customer_date,
        o.order_estimated_delivery_date,
        i.valor_produtos,
        i.valor_frete,
        i.quantidade_itens
    FROM olist_orders o
    -- mantém os pedidos sem itens na base.
    LEFT JOIN itens i
        ON o.order_id = i.order_id
),

validacao_pedidos AS (
    -- sla e lead time têm critérios de validade diferentes.
    SELECT
        *,
        CASE
            WHEN order_status = 'delivered'
             AND order_purchase_timestamp IS NOT NULL
             AND order_delivered_customer_date IS NOT NULL
             AND order_estimated_delivery_date IS NOT NULL
             AND order_delivered_customer_date >= order_purchase_timestamp
            THEN 1
            ELSE 0
        END AS sla_valido,
        CASE
            WHEN order_status IN ('delivered')
             AND order_approved_at IS NOT NULL
             AND order_purchase_timestamp IS NOT NULL
             AND order_delivered_carrier_date IS NOT NULL
             AND order_delivered_customer_date IS NOT NULL
             AND order_approved_at >= order_purchase_timestamp
             AND order_delivered_carrier_date >= order_approved_at
             AND order_delivered_customer_date >= order_delivered_carrier_date
            THEN 1
            ELSE 0
        END AS lead_time_valido
    FROM base_pedidos
),

fato_pedidos AS (
    -- pedidos inelegíveis ficam com indicadores nulos, não com zero.
    SELECT
        *,
        CASE
            WHEN sla_valido = 0 THEN NULL
            WHEN order_estimated_delivery_date::DATE < order_delivered_customer_date::DATE THEN 1
            ELSE 0
        END AS indicador_atraso,
        CASE
            WHEN lead_time_valido = 1 THEN
                ROUND(
                    (EXTRACT(EPOCH FROM (order_approved_at - order_purchase_timestamp)) / 86400.0)::NUMERIC,
                    2
                )
            ELSE NULL
        END AS lead_time_financeiro,
        CASE
            WHEN lead_time_valido = 1 THEN
                ROUND(
                    (EXTRACT(EPOCH FROM (order_delivered_carrier_date - order_approved_at)) / 86400.0)::NUMERIC,
                    2
                )
            ELSE NULL
        END AS lead_time_preparacao,
        CASE
            WHEN lead_time_valido = 1 THEN
                ROUND(
                    (EXTRACT(EPOCH FROM (order_delivered_customer_date - order_delivered_carrier_date)) / 86400.0)::NUMERIC,
                    2
                )
            ELSE NULL
        END AS lead_time_transporte,
        CASE
            WHEN lead_time_valido = 1 THEN
                ROUND(
                    (EXTRACT(EPOCH FROM (order_delivered_customer_date - order_purchase_timestamp)) / 86400.0)::NUMERIC,
                    2
                )
            ELSE NULL
        END AS lead_time_total
    FROM validacao_pedidos
)
SELECT *
FROM fato_pedidos;

-- 2. definição da chave primária

ALTER TABLE fato_pedidos
ADD CONSTRAINT pk_order_id
PRIMARY KEY (order_id);

-- a chave estrangeira definitiva de clientes é criada no arquivo 09_dim_clientes.sql.

-- 3. conferência dos indicadores
-- resultado de referência:
-- 99441 | 99441 | 0 | 96470 | 95082 | 6534 | 89936 | 0.40 | 2.85 | 9.36 | 12.62 | 775

SELECT
    COUNT(*) AS total_pedidos,
    COUNT(DISTINCT order_id) AS pedidos_distintos,
    COUNT(*) - COUNT(DISTINCT order_id) AS pedidos_duplicados,
    SUM(sla_valido) AS total_sla_valido,
    SUM(lead_time_valido) AS total_lead_time_valido,
    SUM(indicador_atraso) AS total_atrasados,
    SUM(
        CASE
            WHEN sla_valido = 0 THEN NULL
            WHEN indicador_atraso = 0 THEN 1
            ELSE 0
        END
    ) AS total_no_prazo,
    ROUND(AVG(lead_time_financeiro), 2) AS media_financeiro,
    ROUND(AVG(lead_time_preparacao), 2) AS media_preparacao,
    ROUND(AVG(lead_time_transporte), 2) AS media_transporte,
    ROUND(AVG(lead_time_total), 2) AS media_total,
    SUM(
        CASE
            WHEN valor_produtos IS NULL OR valor_frete IS NULL THEN 1
            ELSE 0
        END
    ) AS pedidos_sem_valor_financeiro
FROM fato_pedidos;

-- 4. investigação de pedidos sem itens
-- resultado obtido: 775

SELECT
    COUNT(oo.order_id) AS pedidos_sem_itens
FROM olist_orders oo
LEFT JOIN olist_order_items ooi
    ON oo.order_id = ooi.order_id
WHERE ooi.order_id IS NULL;

-- 5. investigação de pedidos com valores financeiros nulos nos itens
-- resultado obtido: 0

SELECT
    COUNT(DISTINCT order_id) AS pedidos_com_valores_nulos_nos_itens
FROM olist_order_items ooi
WHERE price IS NULL
   OR freight_value IS NULL;

-- os 775 pedidos sem itens permanecem na fato, com valores financeiros e quantidade nulos.
