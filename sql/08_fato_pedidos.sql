-- logistics delivery performance analytics
-- 08 - criação e validação da tabela fato de pedidos
-- granularidade: uma linha por pedido
-- executar os comandos de criação apenas em um banco onde a tabela ainda não exista.

-- 1. criação da tabela fato

create table fato_pedidos as
with itens as (
    select
        order_id,
        sum(price) as valor_produtos,
        sum(freight_value) as valor_frete,
        count(*) as quantidade_itens
    from olist_order_items
    group by order_id
    having count(*) = count(price)
       and count(*) = count(freight_value)
),
base_pedidos as (
    select
        o.order_id,
        o.customer_id,
        o.order_status,
        o.order_purchase_timestamp,
        o.order_approved_at,
        o.order_delivered_carrier_date,
        o.order_delivered_customer_date,
        o.order_estimated_delivery_date,
        i.valor_produtos,
        i.valor_frete,
        i.quantidade_itens
    from olist_orders o
    left join itens i
        on o.order_id = i.order_id
),
validacao_pedidos as (
    select
        *,
        case
            when order_status = 'delivered'
             and order_purchase_timestamp is not null
             and order_delivered_customer_date is not null
             and order_estimated_delivery_date is not null
             and order_delivered_customer_date >= order_purchase_timestamp
            then 1
            else 0
        end as sla_valido,
        case
            when order_status in ('delivered')
             and order_approved_at is not null
             and order_purchase_timestamp is not null
             and order_delivered_carrier_date is not null
             and order_delivered_customer_date is not null
             and order_approved_at >= order_purchase_timestamp
             and order_delivered_carrier_date >= order_approved_at
             and order_delivered_customer_date >= order_delivered_carrier_date
            then 1
            else 0
        end as lead_time_valido
    from base_pedidos
),
fato_pedidos as (
    select
        *,
        case
            when sla_valido = 0 then null
            when order_estimated_delivery_date::date < order_delivered_customer_date::date then 1
            else 0
        end as indicador_atraso,
        case
            when lead_time_valido = 1 then
                round((extract(epoch from (order_approved_at - order_purchase_timestamp)) / 86400.0)::numeric, 2)
            else null
        end as lead_time_financeiro,
        case
            when lead_time_valido = 1 then
                round((extract(epoch from (order_delivered_carrier_date - order_approved_at)) / 86400.0)::numeric, 2)
            else null
        end as lead_time_preparacao,
        case
            when lead_time_valido = 1 then
                round((extract(epoch from (order_delivered_customer_date - order_delivered_carrier_date)) / 86400.0)::numeric, 2)
            else null
        end as lead_time_transporte,
        case
            when lead_time_valido = 1 then
                round((extract(epoch from (order_delivered_customer_date - order_purchase_timestamp)) / 86400.0)::numeric, 2)
            else null
        end as lead_time_total
    from validacao_pedidos
)
select *
from fato_pedidos;

-- 2. definição da chave primária

alter table fato_pedidos
add constraint pk_order_id
primary key (order_id);

-- a chave estrangeira definitiva de clientes é criada no arquivo 09_dim_clientes.sql.

-- 3. validação dos indicadores na tabela física
-- resultados de referência obtidos na consulta de validação:
-- 99441 | 99441 | 0 | 96470 | 95082 | 6534 | 89936 | 0.40 | 2.85 | 9.36 | 12.62 | 775

select
    count(*) as total_pedidos,
    count(distinct order_id) as pedidos_distintos,
    count(*) - count(distinct order_id) as pedidos_duplicados,
    sum(sla_valido) as total_sla_valido,
    sum(lead_time_valido) as total_lead_time_valido,
    sum(indicador_atraso) as total_atrasados,
    sum(
        case
            when sla_valido = 0 then null
            when indicador_atraso = 0 then 1
            else 0
        end
    ) as total_no_prazo,
    round(avg(lead_time_financeiro), 2) as media_financeiro,
    round(avg(lead_time_preparacao), 2) as media_preparacao,
    round(avg(lead_time_transporte), 2) as media_transporte,
    round(avg(lead_time_total), 2) as media_total,
    sum(
        case
            when valor_produtos is null or valor_frete is null then 1
            else 0
        end
    ) as pedidos_sem_valor_financeiro
from fato_pedidos;

-- 4. investigação de pedidos sem itens
-- resultado obtido: 775

select
    count(oo.order_id) as pedidos_sem_itens
from olist_orders oo
left join olist_order_items ooi
    on oo.order_id = ooi.order_id
where ooi.order_id is null;

-- 5. investigação de pedidos com valores financeiros nulos nos itens
-- resultado obtido: 0

select
    count(distinct order_id) as pedidos_com_valores_nulos_nos_itens
from olist_order_items ooi
where price is null
   or freight_value is null;

-- decisão de modelagem: preservar os 775 pedidos sem itens na tabela fato,
-- mantendo os valores financeiros e a quantidade de itens como null.
