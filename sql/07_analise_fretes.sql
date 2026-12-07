-- Analise 06: Performance de custos de frete
-- Objetivo: analisar valores de frete e pontualidade por UF.
-- Tecnicas: CTEs, INNER JOIN, HAVING, CASE WHEN,
-- NULLIF, agregacoes e tratamento de cardinalidade.
-- Granularidade final: uma linha por estado.

WITH valores_por_pedido AS (
    SELECT
        order_id,
        SUM(price) AS valor_produtos,
        SUM(freight_value) AS valor_frete
    FROM olist_order_items
    GROUP BY order_id
    HAVING COUNT(*) = COUNT(price)
       AND COUNT(*) = COUNT(freight_value)
),

base_entregas AS (
    SELECT
        o.order_id,
        c.customer_state AS estado,
        v.valor_produtos,
        v.valor_frete,
        CASE
            WHEN o.order_delivered_customer_date::date >
                 o.order_estimated_delivery_date::date
            THEN 1
            ELSE 0
        END AS atraso
    FROM olist_orders o
    INNER JOIN valores_por_pedido v
        ON o.order_id = v.order_id
    INNER JOIN olist_customers c
        ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
      AND o.order_purchase_timestamp IS NOT NULL
      AND o.order_estimated_delivery_date IS NOT NULL
      AND o.order_delivered_customer_date IS NOT NULL
      AND o.order_delivered_customer_date >=
          o.order_purchase_timestamp
)

SELECT
    estado,
    COUNT(*) AS total_entregas,
    ROUND(SUM(valor_produtos)::numeric, 2)
        AS valor_total_produtos,
    ROUND(SUM(valor_frete)::numeric, 2)
        AS valor_total_frete,
    ROUND(AVG(valor_frete)::numeric, 2)
        AS frete_medio_pedido,
    ROUND(
        SUM(valor_frete)::numeric /
        NULLIF(SUM(valor_produtos)::numeric, 0) * 100,
        2
    ) AS pct_frete_produtos,
    ROUND(AVG(atraso) * 100, 2)
        AS pct_atrasado
FROM base_entregas
GROUP BY estado
ORDER BY frete_medio_pedido DESC;