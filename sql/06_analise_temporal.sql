with performance_mensal as (
select date_trunc('month', order_delivered_customer_date)::date as MES,
COUNT (*) as TOTAL_ENTREGAS,
sum
(case when order_estimated_delivery_date::date >= order_delivered_customer_date::date then 1

else 0

end) as entregas_no_prazo,

sum
(case when order_estimated_delivery_date::date < order_delivered_customer_date::date then 1

else 0

end) as entregas_atrasadas,
ROUND
(

AVG(

case when order_estimated_delivery_date::date < order_delivered_customer_date::date then 1.0

else 0.0

end) * 100, 2 ) as pct_atrasado
from olist_orders oo 
where order_status in ('delivered')
and order_estimated_delivery_date is not NULL
and order_delivered_customer_date is not NULL
and order_purchase_timestamp is not null
and ORDER_DELIVERED_CUSTOMER_DATE >= ORDER_PURCHASE_TIMESTAMP

group by 1),

tabela_mes_anterior as (
select *,
lag(pct_atrasado) over (order by mes asc) as mes_anterior
from performance_mensal
)

SELECT 
to_char(mes, 'mm/yyyy') mes_formatado,
TOTAL_ENTREGAS,
sum(total_entregas) 
over (order by mes asc
rows between unbounded preceding and current row) as entregas_acumuladas,
entregas_no_prazo,
entregas_atrasadas,
pct_atrasado,
mes_anterior,
round
((pct_atrasado - mes_anterior)::numeric, 2) as variacao_pp
FROM tabela_mes_anterior
ORDER BY mes asc;