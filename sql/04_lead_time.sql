-- lead time médio por etapa, em dias
-- o tempo de preparação vai da aprovação até o repasse à transportadora.
SELECT
    COUNT(*) AS total_entregas,
    ROUND(
        AVG(EXTRACT(EPOCH FROM (order_approved_at::TIMESTAMP - order_purchase_timestamp::TIMESTAMP))) / 86400.0,
        2
    ) AS lead_time_financeiro,
    ROUND(
        AVG(EXTRACT(EPOCH FROM (order_delivered_carrier_date::TIMESTAMP - order_approved_at::TIMESTAMP))) / 86400.0,
        2
    ) AS lead_time_preparacao,
    ROUND(
        AVG(EXTRACT(EPOCH FROM (order_delivered_customer_date::TIMESTAMP - order_delivered_carrier_date::TIMESTAMP))) / 86400.0,
        2
    ) AS lead_time_transporte,
    ROUND(
        AVG(EXTRACT(EPOCH FROM (order_delivered_customer_date::TIMESTAMP - order_purchase_timestamp::TIMESTAMP))) / 86400.0,
        2
    ) AS lead_total
FROM olist_orders oo
WHERE order_status IN ('delivered')
    AND order_approved_at IS NOT NULL
    AND order_purchase_timestamp IS NOT NULL
    AND order_delivered_carrier_date IS NOT NULL
    AND order_delivered_customer_date IS NOT NULL
    -- evita calcular tempos negativos entre as etapas.
    AND order_approved_at >= order_purchase_timestamp
    AND order_delivered_carrier_date >= order_approved_at
    AND order_delivered_customer_date >= order_delivered_carrier_date;
