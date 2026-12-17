-- pedidos entregues sem as datas necessárias para calcular o sla
SELECT
    oo.order_id,
    oo.order_status,
    oo.order_delivered_customer_date,
    oo.order_estimated_delivery_date
FROM olist_orders oo
WHERE order_status IN ('delivered')
    AND (
        order_delivered_customer_date IS NULL
        OR oo.order_estimated_delivery_date IS NULL
    );
