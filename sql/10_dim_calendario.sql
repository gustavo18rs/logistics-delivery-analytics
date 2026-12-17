-- dimensão calendário: uma linha por dia
-- executar após os arquivos 08_fato_pedidos.sql e 09_dim_clientes.sql.
-- em banco já configurado, executar apenas as etapas pendentes.

-- 1. identificação do intervalo temporal

SELECT
    MIN(fp.order_purchase_timestamp)::DATE AS primeira_compra,
    MAX(fp.order_purchase_timestamp)::DATE AS ultima_compra,
    MIN(fp.order_delivered_customer_date)::DATE AS primeira_entrega,
    MAX(fp.order_delivered_customer_date)::DATE AS ultima_entrega,
    MAX(fp.order_estimated_delivery_date)::DATE AS ultima_previsao_entrega
FROM fato_pedidos fp;

-- 2. criação do calendário com anos completos
-- intervalo esperado: 2016-01-01 a 2018-12-31.
-- resultado esperado: 1096 registros e 11 colunas.

CREATE TABLE dim_calendario AS
WITH limites_calendario AS (
    SELECT
        DATE_TRUNC('year', MIN(order_purchase_timestamp))::DATE AS data_inicio,
        (
            DATE_TRUNC('year', MAX(order_estimated_delivery_date))
            + INTERVAL '1 year'
            - INTERVAL '1 day'
        )::DATE AS data_fim
    FROM fato_pedidos
),

calendario AS (
    -- usa timestamp sem fuso para evitar problemas na geração dos dias.
    SELECT
        GENERATE_SERIES(
            data_inicio::TIMESTAMP,
            data_fim::TIMESTAMP,
            INTERVAL '1 day'
        )::DATE AS data
    FROM limites_calendario
)
SELECT
    data,
    EXTRACT(YEAR FROM data)::INT AS ano,
    CASE
        WHEN EXTRACT(MONTH FROM data) <= 6 THEN 1
        ELSE 2
    END AS semestre,
    EXTRACT(QUARTER FROM data)::INT AS trimestre,
    EXTRACT(MONTH FROM data)::INT AS mes,
    -- nomes em português, sem depender da configuração regional do banco.
    CASE EXTRACT(MONTH FROM data)
        WHEN 1 THEN 'Janeiro'
        WHEN 2 THEN 'Fevereiro'
        WHEN 3 THEN 'Março'
        WHEN 4 THEN 'Abril'
        WHEN 5 THEN 'Maio'
        WHEN 6 THEN 'Junho'
        WHEN 7 THEN 'Julho'
        WHEN 8 THEN 'Agosto'
        WHEN 9 THEN 'Setembro'
        WHEN 10 THEN 'Outubro'
        WHEN 11 THEN 'Novembro'
        WHEN 12 THEN 'Dezembro'
    END AS nome_mes,
    TO_CHAR(data, 'YYYY-MM') AS ano_mes,
    EXTRACT(DAY FROM data)::INT AS dia,
    EXTRACT(ISODOW FROM data)::INT AS dia_semana,
    CASE EXTRACT(ISODOW FROM data)
        WHEN 1 THEN 'Segunda-feira'
        WHEN 2 THEN 'Terça-feira'
        WHEN 3 THEN 'Quarta-feira'
        WHEN 4 THEN 'Quinta-feira'
        WHEN 5 THEN 'Sexta-feira'
        WHEN 6 THEN 'Sábado'
        WHEN 7 THEN 'Domingo'
    END AS nome_dia_semana,
    CASE
        WHEN EXTRACT(ISODOW FROM data) IN (6, 7) THEN TRUE
        ELSE FALSE
    END AS fim_de_semana
FROM calendario
ORDER BY data;

-- 3. definição da chave primária

ALTER TABLE dim_calendario
ADD CONSTRAINT pk_dim_calendario
PRIMARY KEY (data);

-- 4. conferência do calendário
-- resultado confirmado: 1096 | 1096 | 0 | 2016-01-01 | 2018-12-31 | 0.
-- conferir também as datas extremas: a contagem de lacunas só cobre o intervalo gerado.

SELECT
    COUNT(*) AS total_registros,
    COUNT(DISTINCT data) AS datas_distintas,
    COUNT(*) FILTER (WHERE data IS NULL) AS datas_nulas,
    MIN(data) AS primeira_data,
    MAX(data) AS ultima_data,
    MAX(data) - MIN(data) + 1 - COUNT(DISTINCT data) AS dias_ausentes
FROM dim_calendario;

-- 5. datas de relacionamento na fato
-- mantém os timestamps originais para calcular os lead times.

ALTER TABLE fato_pedidos
ADD COLUMN data_compra DATE,
ADD COLUMN data_aprovacao DATE,
ADD COLUMN data_envio_transportadora DATE,
ADD COLUMN data_entrega DATE,
ADD COLUMN data_prevista_entrega DATE;

-- 6. preenchimento das datas, mantendo os nulos da origem
-- resultado esperado: 99441 registros atualizados.

UPDATE fato_pedidos
SET
    data_compra = order_purchase_timestamp::DATE,
    data_aprovacao = order_approved_at::DATE,
    data_envio_transportadora = order_delivered_carrier_date::DATE,
    data_entrega = order_delivered_customer_date::DATE,
    data_prevista_entrega = order_estimated_delivery_date::DATE;

-- 7. conferência das datas que não existem no calendário
-- resultado esperado: 99441 | 0 | 0 | 0 | 0 | 0.
-- datas nulas são permitidas e não são consideradas divergências.

SELECT
    COUNT(*) AS total_pedidos,
    COUNT(*) FILTER (
        WHERE f.data_compra IS NOT NULL
          AND c1.data IS NULL
    ) AS compras_sem_calendario,
    COUNT(*) FILTER (
        WHERE f.data_aprovacao IS NOT NULL
          AND c2.data IS NULL
    ) AS aprovacoes_sem_calendario,
    COUNT(*) FILTER (
        WHERE f.data_envio_transportadora IS NOT NULL
          AND c3.data IS NULL
    ) AS envios_sem_calendario,
    COUNT(*) FILTER (
        WHERE f.data_entrega IS NOT NULL
          AND c4.data IS NULL
    ) AS entregas_sem_calendario,
    COUNT(*) FILTER (
        WHERE f.data_prevista_entrega IS NOT NULL
          AND c5.data IS NULL
    ) AS previsoes_sem_calendario
FROM fato_pedidos f
LEFT JOIN dim_calendario c1
    ON f.data_compra = c1.data
LEFT JOIN dim_calendario c2
    ON f.data_aprovacao = c2.data
LEFT JOIN dim_calendario c3
    ON f.data_envio_transportadora = c3.data
LEFT JOIN dim_calendario c4
    ON f.data_entrega = c4.data
LEFT JOIN dim_calendario c5
    ON f.data_prevista_entrega = c5.data;

-- 8. chaves estrangeiras
-- executar somente se não houver divergências na etapa anterior.

ALTER TABLE fato_pedidos
ADD CONSTRAINT fk_data_compra
FOREIGN KEY (data_compra)
REFERENCES dim_calendario (data),
ADD CONSTRAINT fk_data_aprovacao
FOREIGN KEY (data_aprovacao)
REFERENCES dim_calendario (data),
ADD CONSTRAINT fk_data_envio_transportadora
FOREIGN KEY (data_envio_transportadora)
REFERENCES dim_calendario (data),
ADD CONSTRAINT fk_data_entrega
FOREIGN KEY (data_entrega)
REFERENCES dim_calendario (data),
ADD CONSTRAINT fk_data_prevista_entrega
FOREIGN KEY (data_prevista_entrega)
REFERENCES dim_calendario (data);

-- modelo esperado: fato_pedidos com 99441 registros e 23 colunas,
-- dim_clientes com 99441 registros e 5 colunas,
-- dim_calendario com 1096 registros e 11 colunas.
-- no power bi: relacionamento ativo pela data_compra e os demais
-- relacionamentos temporais inativos, conforme as medidas dax.
