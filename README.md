# Logistics Delivery Performance Analytics

## Sobre o projeto

Este projeto tem como objetivo analisar o desempenho logístico de entregas no e-commerce brasileiro, utilizando SQL e Business Intelligence para identificar padrões, avaliar indicadores operacionais e gerar insights para a tomada de decisão.

O projeto faz parte do meu desenvolvimento profissional em Análise de Dados, aplicando conhecimentos de planejamento logístico a um cenário real de negócio.

## Tecnologias previstas

* **PostgreSQL:** armazenamento e consultas SQL.
* **DBeaver:** gerenciamento e exploração do banco de dados.
* **SQL:** análise, transformação e validação dos dados.
* **Power Query:** tratamento e preparação dos dados.
* **Power BI:** modelagem, indicadores e visualização.
* **DAX:** criação de medidas analíticas.
* **Git e GitHub:** versionamento e documentação.

## Fonte de dados

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), disponibilizado no Kaggle.

## Indicadores planejados

* Volume de pedidos entregues.
* Percentual de entregas dentro do prazo.
* Lead time médio de entrega.
* Evolução dos atrasos.
* Análise regional das entregas.
* Análise dos valores de frete.

## Etapas de desenvolvimento

* \[ ] Configurar o ambiente PostgreSQL.
* \[ ] Importar e explorar os dados.
* \[ ] Desenvolver consultas SQL.
* \[ ] Aplicar CTEs e Window Functions.
* \[ ] Criar o modelo dimensional.
* \[ ] Tratar dados com Power Query.
* \[ ] Desenvolver medidas DAX.
* \[ ] Construir o dashboard no Power BI.
* \[ ] Validar resultados e documentar conclusões.

## Análises SQL desenvolvidas

##### 07 - Performance de custos de frete

##### 

Consolidação dos valores financeiros por pedido.



Tratamento de relacionamentos 1:N.



Validação de dados financeiros com HAVING.



Análise dos valores totais e médios de frete por estado.



Representatividade do frete sobre o valor dos produtos.



Comparação entre valores de frete e taxas de atraso.



Técnicas utilizadas: múltiplas CTEs, INNER JOIN, GROUP BY, HAVING, CASE WHEN, NULLIF e funções de agregação.



sql/07\_analise\_fretes.sql

## 

## Status

Projeto em desenvolvimento.

## Autor

**Gustavo Rodrigues**

