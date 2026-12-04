select

count(*) as total_entregas,

sum(case when order_estimated_delivery_date::date >= order_delivered_customer_date::date then 1

else 0

end) as entregas_no_prazo,

sum(case when order_estimated_delivery_date::date < order_delivered_customer_date::date then 1

else 0

end) as entregas_atrasadas,

ROUND(

AVG(

case when order_estimated_delivery_date::date >= order_delivered_customer_date::date then 1.0

else 0.0

end) * 100,2 ) as pct_no_prazo,

ROUND(

AVG(

case when order_estimated_delivery_date::date < order_delivered_customer_date::date then 1.0

else 0.0

end) * 100, 2 ) as pct_atrasado

from olist_orders

where order_status in ('delivered')

and order_delivered_customer_date is not null

and order_estimated_delivery_date is not null