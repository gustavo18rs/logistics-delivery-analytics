-- logistics delivery performance analytics
-- 09 - criação e validação da dimensão de clientes
-- granularidade: uma linha por customer_id, e não por customer_unique_id.
-- executar após o arquivo 08_fato_pedidos.sql em um banco novo.

-- 1. exploração da tabela de origem

select
    count(*) as total_registros,
    count(distinct customer_id) as clientes_distintos,
    count(distinct customer_unique_id) as clientes_unique,
    count(*) filter (where customer_id is null) as clientes_nulos
from olist_customers oc;

-- 2. criação da dimensão de clientes

create table dim_clientes as
select
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix as cep_prefixo,
    upper(trim(customer_city)) as cidade,
    upper(trim(customer_state)) as estado
from olist_customers;

-- 3. definição da chave primária

alter table dim_clientes
add constraint pk_customer_id
primary key (customer_id);

-- 4. validação da dimensão
-- resultados esperados: 99441 | 99441 | 0 | 0 | 27

select
    count(*) as total_registros,
    count(distinct customer_id) as clientes_distintos,
    count(*) - count(distinct customer_id) as duplicidades_ou_nulos,
    count(*) filter (where customer_id is null) as clientes_nulos,
    count(distinct estado) as estados_distintos
from dim_clientes;

-- 5. definição do relacionamento entre a tabela fato e a dimensão
-- remove a chave estrangeira anterior para a tabela de origem, caso exista.

alter table fato_pedidos
drop constraint if exists fk_customer_id,
add constraint fk_fato_pedidos_clientes
foreign key (customer_id)
references dim_clientes (customer_id);

-- 6. validação da integridade referencial
-- resultado esperado: 0

select
    count(*) as pedidos_sem_cliente
from fato_pedidos f
left join dim_clientes d
    on f.customer_id = d.customer_id
where d.customer_id is null;
