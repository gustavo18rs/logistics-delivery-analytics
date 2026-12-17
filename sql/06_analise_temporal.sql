-- evolução mensal das entregas e da taxa de atraso
WITH performance_mensal AS (
    SELECT
        DATE_TRUNC('month', order_delivered_customer_date)::DATE AS mes,
        COUNT(*) AS total_entregas,
        SUM(
            CASE
                WHEN order_estimated_delivery_date::DATE >= order_delivered_customer_date::DATE THEN 1
                ELSE 0
            END
        ) AS entregas_no_prazo,
        SUM(
            CASE
                WHEN order_estimated_delivery_date::DATE < order_delivered_customer_date::DATE THEN 1
                ELSE 0
            END
        ) AS entregas_atrasadas,
        ROUND(
            AVG(
                CASE
                    WHEN order_estimated_delivery_date::DATE < order_delivered_customer_date::DATE THEN 1.0
                    ELSE 0.0
                END
            ) * 100, 2
        ) AS pct_atrasado
    FROM olist_orders oo
    WHERE order_status IN ('delivered')
        AND order_estimated_delivery_date IS NOT NULL
        AND order_delivered_customer_date IS NOT NULL
        AND order_purchase_timestamp IS NOT NULL
        AND order_delivered_customer_date >= order_purchase_timestamp
    GROUP BY 1
),

tabela_mes_anterior AS (
    -- recupera a taxa de atraso do mês anterior disponível na base.
    SELECT
        *,
        LAG(pct_atrasado) OVER (ORDER BY mes ASC) AS mes_anterior
    FROM performance_mensal
)

SELECT
    TO_CHAR(mes, 'mm/yyyy') mes_formatado,
    total_entregas,
    SUM(total_entregas) OVER (
        ORDER BY mes ASC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS entregas_acumuladas,
    entregas_no_prazo,
    entregas_atrasadas,
    pct_atrasado,
    mes_anterior,
    -- variação em pontos percentuais, não em percentual de crescimento.
    ROUND((pct_atrasado - mes_anterior)::NUMERIC, 2) AS variacao_pp
FROM tabela_mes_anterior
ORDER BY mes ASC;
