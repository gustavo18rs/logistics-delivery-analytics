-- valores de frete e pontualidade por estado
-- os valores registrados de frete não representam o custo operacional da transportadora.
WITH valores_por_pedido AS (
    -- soma os itens antes do join para não duplicar os pedidos.
    SELECT
        order_id,
        SUM(price) AS valor_produtos,
        SUM(freight_value) AS valor_frete
    FROM olist_order_items
    GROUP BY order_id
    -- mantém somente pedidos com preço e frete preenchidos em todos os itens.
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
            WHEN o.order_delivered_customer_date::DATE >
                 o.order_estimated_delivery_date::DATE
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
    ROUND(SUM(valor_produtos)::NUMERIC, 2)
        AS valor_total_produtos,
    ROUND(SUM(valor_frete)::NUMERIC, 2)
        AS valor_total_frete,
    ROUND(AVG(valor_frete)::NUMERIC, 2)
        AS frete_medio_pedido,
    -- participação do frete sobre o valor dos produtos.
    ROUND(
        SUM(valor_frete)::NUMERIC /
        NULLIF(SUM(valor_produtos)::NUMERIC, 0) * 100,
        2
    ) AS pct_frete_produtos,
    ROUND(AVG(atraso) * 100, 2)
        AS pct_atrasado
FROM base_entregas
GROUP BY estado
ORDER BY frete_medio_pedido DESC;
