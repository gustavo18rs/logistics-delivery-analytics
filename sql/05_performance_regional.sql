select 

c.customer_state as estado,

count(*) as total_entregas,

sum
(case when o.order_estimated_delivery_date::date >= o.order_delivered_customer_date::date then 1

else 0

end) as entregas_no_prazo,

sum
(case when o.order_estimated_delivery_date::date < o.order_delivered_customer_date::date then 1

else 0

end) as entregas_atrasadas,
ROUND(

AVG(

case when o.order_estimated_delivery_date::date >= o.order_delivered_customer_date::date then 1.0

else 0.0

end) * 100,2 ) as pct_no_prazo,

ROUND
(

AVG(

case when o.order_estimated_delivery_date::date < o.order_delivered_customer_date::date then 1.0

else 0.0

end) * 100, 2 ) as pct_atrasado,

round
(avg(extract(epoch from(o.order_delivered_customer_date::timestamp - o.order_purchase_timestamp::timestamp))) / 86400.0 , 2) as lead_time_medio

from olist_orders as o

inner join olist_customers as c
on o.customer_id = c.customer_id

where o.order_status in ('delivered')
and o.order_estimated_delivery_date is not NULL
and o.order_delivered_customer_date is not NULL
and o.order_purchase_timestamp is not null
and o.ORDER_DELIVERED_CUSTOMER_DATE >= o.ORDER_PURCHASE_TIMESTAMP

group by c.customer_state
order by pct_atrasado desc

