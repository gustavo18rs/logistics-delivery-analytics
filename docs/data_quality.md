# Data Quality Report



#### DQ-001 | Pedidos entregues sem data de entrega realizada



##### Problema identificado



Foram identificados oito pedidos com status delivered, mas sem preenchimento da coluna order\_delivered\_customer\_date.



##### Impacto



A ausência da data de entrega realizada impossibilita a classificação desses pedidos quanto ao cumprimento do prazo estimado.



##### Regra de tratamento



Os registros foram mantidos na base original, mas excluídos do cálculo do indicador de pontualidade das entregas.



#### Resultados



* Pedidos com status delivered: 96.478.
* Pedidos excluídos do indicador: 8.
* Entregas válidas para análise: 96.470.
* Percentual de registros inconsistentes: 0,0083%.
* Taxa de entregas dentro do prazo: 93,23%.



##### Conclusão



A exclusão desses registros garante que o indicador de pontualidade considere somente pedidos com informações suficientes para a comparação entre as datas previstas e realizadas.



A causa da ausência das datas não pode ser determinada com os dados disponíveis.

