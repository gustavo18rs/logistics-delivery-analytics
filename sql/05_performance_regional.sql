-- desempenho das entregas por estado do cliente
SELECT
    c.customer_state AS estado,
    COUNT(*) AS total_entregas,
    SUM(
        CASE
            WHEN o.order_estimated_delivery_date::DATE >= o.order_delivered_customer_date::DATE THEN 1
            ELSE 0
        END
    ) AS entregas_no_prazo,
    SUM(
        CASE
            WHEN o.order_estimated_delivery_date::DATE < o.order_delivered_customer_date::DATE THEN 1
            ELSE 0
        END
    ) AS entregas_atrasadas,
    ROUND(
        AVG(
            CASE
                WHEN o.order_estimated_delivery_date::DATE >= o.order_delivered_customer_date::DATE THEN 1.0
                ELSE 0.0
            END
        ) * 100, 2
    ) AS pct_no_prazo,
    ROUND(
        AVG(
            CASE
                WHEN o.order_estimated_delivery_date::DATE < o.order_delivered_customer_date::DATE THEN 1.0
                ELSE 0.0
            END
        ) * 100, 2
    ) AS pct_atrasado,
    ROUND(
        AVG(EXTRACT(EPOCH FROM (o.order_delivered_customer_date::TIMESTAMP - o.order_purchase_timestamp::TIMESTAMP))) / 86400.0,
        2
    ) AS lead_time_medio
FROM olist_orders AS o
INNER JOIN olist_customers AS c
    ON o.customer_id = c.customer_id
WHERE o.order_status IN ('delivered')
    AND o.order_estimated_delivery_date IS NOT NULL
    AND o.order_delivered_customer_date IS NOT NULL
    AND o.order_purchase_timestamp IS NOT NULL
    AND o.order_delivered_customer_date >= o.order_purchase_timestamp
GROUP BY c.customer_state
-- estados com maior percentual de atraso aparecem primeiro.
ORDER BY pct_atrasado DESC;
