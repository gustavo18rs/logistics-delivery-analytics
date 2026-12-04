select count(*) as total_entregas,
round(avg(extract(epoch from (order_approved_at::timestamp - order_purchase_timestamp::timestamp))) / 86400.0 , 2) as lead_time_financeiro,
round(avg(extract(epoch from (order_delivered_carrier_date::timestamp - order_approved_at::timestamp))) / 86400.0 , 2) as lead_time_preparacao,
round(avg(extract(epoch from (order_delivered_customer_date::timestamp - order_delivered_carrier_date::timestamp))) / 86400.0 , 2) as lead_time_transporte,
round(avg(extract(epoch from(order_delivered_customer_date::timestamp - order_purchase_timestamp::timestamp))) / 86400.0 , 2) as lead_total
from olist_orders oo 
where order_status in ('delivered')
and order_approved_at is not null
and order_purchase_timestamp is not null
and order_delivered_carrier_date is not null
and order_delivered_customer_date is not null
and order_approved_at >= order_purchase_timestamp
and order_delivered_carrier_date >= order_approved_at
and order_delivered_customer_date >= order_delivered_carrier_date

