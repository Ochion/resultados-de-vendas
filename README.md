# Resultados de Vendas

Análise de vendas do comércio eletrônico brasileiro para entender a evolução dos resultados e a participação de categorias e estados.

![Painel de resultados de vendas](overview.png)

## Qual era o problema?

Os dados de pedidos, itens, produtos e clientes estavam distribuídos em arquivos separados. O objetivo foi reunir essas informações e responder: como as vendas evoluíram, quais categorias mais venderam e onde os compradores estavam concentrados?

## O que descobrimos?

Entre janeiro de 2017 e julho de 2018, os pedidos entregues analisados somaram:

- R$ 12,34 milhões em produtos vendidos, sem frete.
- 89.860 pedidos e 86.960 clientes distintos.
- Ticket médio de R$ 137,35.

São Paulo concentrou 37,82% do valor vendido. Beleza e saúde liderou entre as categorias, com aproximadamente R$ 1,11 milhão.

Na comparação de janeiro a julho, o valor vendido cresceu cerca de 162% de 2017 para 2018. O crescimento acompanhou principalmente o aumento dos pedidos, enquanto o ticket médio permaneceu próximo de R$ 137.

Esses resultados ajudam a direcionar investigações sobre concentração geográfica, composição das vendas e evolução do volume de pedidos.

## Como foi resolvido?

Os arquivos foram integrados com SQL no DuckDB. Foram verificadas duplicidades, correspondências entre tabelas, preços e categorias ausentes.

Os produtos sem categoria foram mantidos como “Não informada”. Após a integração, a quantidade de itens e o valor vendido foram reconciliados com a origem.

A base tratada foi utilizada em um painel no Power BI, com indicadores, evolução mensal, rankings e filtros de período e estado.

## Quais tecnologias foram usadas?

- SQL e DuckDB: integração, validação e análise dos dados.
- Power Query: importação e definição dos tipos das colunas.
- Power BI e DAX: indicadores e dashboard interativo.

## O que aprendi?

A controlar a granularidade das tabelas para evitar duplicação de valores, calcular pedidos e clientes distintos e comparar períodos equivalentes.

Também pratiquei a conferência dos resultados entre SQL e Power BI e a tradução de números em informações úteis para o negócio.

## Fonte e limites da análise

Dados públicos da Olist:
https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce

O estudo considera compras de janeiro de 2017 a julho de 2018 que constam como entregues na base. Agosto de 2018 foi excluído por cautela quanto à cobertura do encerramento.

O valor vendido corresponde aos preços dos produtos, sem frete. Não representa lucro nem receita da Olist. Os resultados descrevem essa base histórica e não comprovam as causas das variações observadas.

## Como consultar ou reproduzir

- `overview.png`: visão geral dos resultados.
- `Resultados de Vendas.pbix`: painel para abrir no Power BI Desktop.
- `analise_de_vendas.sql`: preparação, validações e análises.

Para reproduzir, baixe a base original e coloque os quatro arquivos abaixo em uma pasta chamada `dados`:

- olist_orders_dataset.csv
- olist_order_items_dataset.csv
- olist_products_dataset.csv
- olist_customers_dataset.csv

Execute o script no DuckDB a partir da pasta do projeto. Ele exportará `dados/vendas_tratadas.csv`. No Power BI, ajuste o caminho da fonte para esse arquivo.
