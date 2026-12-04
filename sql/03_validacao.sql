select oo.order_id,
oo.order_status,
oo.order_delivered_customer_date,
oo.order_estimated_delivery_date 
from olist_orders oo 
where order_status in ('delivered')
and (order_delivered_customer_date is null
or oo.order_estimated_delivery_date is null)
