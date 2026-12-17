-- indicadores de pontualidade das entregas
-- a comparação considera o dia da entrega, sem levar em conta o horário.
SELECT
    COUNT(*) AS total_entregas,
    SUM(
        CASE
            WHEN order_estimated_delivery_date::DATE >= order_delivered_customer_date::DATE THEN 1
            ELSE 0
        END
    ) AS entregas_no_prazo,
    SUM(
        CASE
            WHEN order_estimated_delivery_date::DATE < order_delivered_customer_date::DATE THEN 1
            ELSE 0
        END
    ) AS entregas_atrasadas,
    ROUND(
        AVG(
            CASE
                WHEN order_estimated_delivery_date::DATE >= order_delivered_customer_date::DATE THEN 1.0
                ELSE 0.0
            END
        ) * 100, 2
    ) AS pct_no_prazo,
    ROUND(
        AVG(
            CASE
                WHEN order_estimated_delivery_date::DATE < order_delivered_customer_date::DATE THEN 1.0
                ELSE 0.0
            END
        ) * 100, 2
    ) AS pct_atrasado
FROM olist_orders
WHERE order_status IN ('delivered')
    AND order_delivered_customer_date IS NOT NULL
    AND order_estimated_delivery_date IS NOT NULL;
