-- RESULTADOS DE VENDAS
-- Fonte: base pública da Olist.
-- Recorte: compras de janeiro/2017 a julho/2018,
-- considerando somente pedidos entregues.
-- Valor vendido: preço dos produtos, sem frete.
--
-- Os quatro CSVs originais devem estar na pasta dados.
-- Execute a partir da pasta principal do projeto.


-- 1. Importar os arquivos

CREATE OR REPLACE TABLE pedidos AS
SELECT *
FROM read_csv_auto('dados/olist_orders_dataset.csv');

CREATE OR REPLACE TABLE itens_pedidos AS
SELECT *
FROM read_csv_auto('dados/olist_order_items_dataset.csv');

CREATE OR REPLACE TABLE produtos AS
SELECT *
FROM read_csv_auto('dados/olist_products_dataset.csv');

CREATE OR REPLACE TABLE clientes AS
SELECT *
FROM read_csv_auto('dados/olist_customers_dataset.csv');


-- 2. Conferir a quantidade de registros

SELECT 'Pedidos' AS tabela, COUNT(*) AS quantidade
FROM pedidos

UNION ALL

SELECT 'Itens dos pedidos', COUNT(*)
FROM itens_pedidos

UNION ALL

SELECT 'Produtos', COUNT(*)
FROM produtos

UNION ALL

SELECT 'Clientes', COUNT(*)
FROM clientes;


-- 3. Verificar identificadores duplicados e ausentes
-- Esperado: zero nas duas colunas de problemas.

SELECT
    'Pedidos' AS tabela,
    COUNT(*) - COUNT(order_id) AS identificadores_ausentes,
    COUNT(order_id) - COUNT(DISTINCT order_id)
        AS identificadores_repetidos
FROM pedidos

UNION ALL

SELECT
    'Produtos',
    COUNT(*) - COUNT(product_id),
    COUNT(product_id) - COUNT(DISTINCT product_id)
FROM produtos

UNION ALL

SELECT
    'Clientes',
    COUNT(*) - COUNT(customer_id),
    COUNT(customer_id) - COUNT(DISTINCT customer_id)
FROM clientes;


-- 4. Verificar itens duplicados
-- Cada combinação de pedido + número do item deve ser única.
-- Esperado: nenhuma linha.

SELECT
    order_id,
    order_item_id,
    COUNT(*) AS quantidade
FROM itens_pedidos
GROUP BY order_id, order_item_id
HAVING COUNT(*) > 1;


-- 5. Identificar o período das compras

SELECT
    MIN(order_purchase_timestamp) AS primeira_compra,
    MAX(order_purchase_timestamp) AS ultima_compra,
    COUNT(*) FILTER (
        WHERE order_purchase_timestamp IS NULL
    ) AS pedidos_sem_data
FROM pedidos;


-- 6. Conhecer a situação dos pedidos

SELECT
    order_status AS situacao,
    COUNT(*) AS quantidade
FROM pedidos
GROUP BY order_status
ORDER BY quantidade DESC;


-- 7. Conferir os relacionamentos entre as tabelas
-- Um resultado diferente de zero precisa ser investigado.

SELECT
    'Itens sem pedido correspondente' AS verificacao,
    COUNT(*) AS quantidade
FROM itens_pedidos i
WHERE NOT EXISTS (
    SELECT 1
    FROM pedidos p
    WHERE p.order_id = i.order_id
)

UNION ALL

SELECT
    'Itens sem produto correspondente',
    COUNT(*)
FROM itens_pedidos i
WHERE NOT EXISTS (
    SELECT 1
    FROM produtos pr
    WHERE pr.product_id = i.product_id
)

UNION ALL

SELECT
    'Pedidos sem cliente correspondente',
    COUNT(*)
FROM pedidos p
WHERE NOT EXISTS (
    SELECT 1
    FROM clientes c
    WHERE c.customer_id = p.customer_id
)

UNION ALL

SELECT
    'Pedidos entregues sem itens',
    COUNT(*)
FROM pedidos p
WHERE p.order_status = 'delivered'
  AND NOT EXISTS (
      SELECT 1
      FROM itens_pedidos i
      WHERE i.order_id = p.order_id
  );


-- 8. Verificar preços e categorias
-- Produtos sem categoria serão mantidos como "Não informada".

SELECT
    'Itens com preço ausente' AS verificacao,
    COUNT(*) AS quantidade
FROM itens_pedidos
WHERE price IS NULL

UNION ALL

SELECT
    'Itens com preço zero ou negativo',
    COUNT(*)
FROM itens_pedidos
WHERE price <= 0

UNION ALL

SELECT
    'Produtos sem categoria preenchida',
    COUNT(*)
FROM produtos
WHERE product_category_name IS NULL
   OR TRIM(product_category_name) = '';


-- 9. Ver a distribuição mensal dos pedidos entregues
-- Cada pedido é contado uma única vez, sem juntar aos itens.

SELECT
    STRFTIME(order_purchase_timestamp, '%Y-%m') AS mes,
    COUNT(*) AS pedidos_entregues
FROM pedidos
WHERE order_status = 'delivered'
GROUP BY mes
ORDER BY mes;


-- 10. Conferir o final do período disponível

SELECT
    STRFTIME(order_purchase_timestamp, '%Y-%m') AS mes,
    MIN(CAST(order_purchase_timestamp AS DATE)) AS primeira_compra,
    MAX(CAST(order_purchase_timestamp AS DATE)) AS ultima_compra,
    COUNT(*) AS pedidos_entregues
FROM pedidos
WHERE order_status = 'delivered'
GROUP BY mes
ORDER BY mes DESC
LIMIT 6;


-- 11. Confirmar que cada identificador aparece uma única vez
-- Esperado: zero nas três linhas.

SELECT
    'Pedidos' AS tabela,
    COUNT(*) - COUNT(DISTINCT order_id) AS repetidos_ou_nulos
FROM pedidos

UNION ALL

SELECT
    'Produtos',
    COUNT(*) - COUNT(DISTINCT product_id)
FROM produtos

UNION ALL

SELECT
    'Clientes',
    COUNT(*) - COUNT(DISTINCT customer_id)
FROM clientes;


-- 12. Montar a base de vendas
-- Cada linha representa um item de um pedido entregue.
-- Recorte pela data da compra: 01/01/2017 a 31/07/2018.
-- Agosto/2018 foi excluído por cautela quanto à cobertura final.

CREATE OR REPLACE VIEW base_vendas AS
SELECT
    p.order_id AS id_pedido,
    i.order_item_id AS numero_item,
    CAST(p.order_purchase_timestamp AS DATE) AS data_compra,

    c.customer_unique_id AS id_cliente,
    c.customer_city AS cidade,
    c.customer_state AS estado,

    i.product_id AS id_produto,

    COALESCE(
        NULLIF(TRIM(pr.product_category_name), ''),
        'Não informada'
    ) AS categoria,

    CAST(i.price AS DECIMAL(18, 2)) AS valor_produto,
    CAST(i.freight_value AS DECIMAL(18, 2)) AS valor_frete

FROM itens_pedidos i

JOIN pedidos p
    ON i.order_id = p.order_id

LEFT JOIN clientes c
    ON p.customer_id = c.customer_id

LEFT JOIN produtos pr
    ON i.product_id = pr.product_id

WHERE p.order_status = 'delivered'
  AND p.order_purchase_timestamp >= DATE '2017-01-01'
  AND p.order_purchase_timestamp < DATE '2018-08-01';


-- 13. Visualizar uma amostra

SELECT *
FROM base_vendas
ORDER BY data_compra, id_pedido, numero_item
LIMIT 10;


-- 14. Indicadores do período
-- Valor vendido: soma dos produtos, sem frete.
-- Ticket médio: valor vendido dividido por pedidos distintos.
-- Clientes: contagem distinta de customer_unique_id.

SELECT
    MIN(data_compra) AS primeira_compra,
    MAX(data_compra) AS ultima_compra,
    COUNT(*) AS itens_vendidos,
    COUNT(DISTINCT id_pedido) AS pedidos_entregues,
    COUNT(DISTINCT id_cliente) AS clientes_compradores,
    SUM(valor_produto) AS valor_vendido,
    ROUND(
        SUM(valor_produto)
        / NULLIF(COUNT(DISTINCT id_pedido), 0),
        2
    ) AS ticket_medio
FROM base_vendas;


-- 15. Comparar a origem com a base montada
-- As duas linhas devem ter a mesma quantidade e o mesmo valor.

SELECT
    'Origem' AS verificacao,
    COUNT(*) AS quantidade_itens,
    SUM(CAST(i.price AS DECIMAL(18, 2))) AS valor_vendido
FROM itens_pedidos i
JOIN pedidos p
    ON i.order_id = p.order_id
WHERE p.order_status = 'delivered'
  AND p.order_purchase_timestamp >= DATE '2017-01-01'
  AND p.order_purchase_timestamp < DATE '2018-08-01'

UNION ALL

SELECT
    'Base de vendas',
    COUNT(*),
    SUM(valor_produto)
FROM base_vendas;


-- 16. Evolução mensal
-- Clientes distintos por mês não devem ser somados para obter
-- o total de clientes distintos do período.

SELECT
    STRFTIME(data_compra, '%Y-%m') AS mes,
    COUNT(DISTINCT id_pedido) AS pedidos_entregues,
    COUNT(DISTINCT id_cliente) AS clientes_compradores,
    SUM(valor_produto) AS valor_vendido,
    ROUND(
        SUM(valor_produto)
        / NULLIF(COUNT(DISTINCT id_pedido), 0),
        2
    ) AS ticket_medio
FROM base_vendas
GROUP BY mes
ORDER BY mes;


-- 17. As 10 categorias com maior valor vendido
-- A participação considera todas as categorias, antes do LIMIT.
-- Um pedido pode conter itens de mais de uma categoria.

SELECT
    REPLACE(categoria, '_', ' ') AS categoria,
    COUNT(*) AS itens_vendidos,
    COUNT(DISTINCT id_pedido) AS pedidos,
    SUM(valor_produto) AS valor_vendido,
    ROUND(
        100.0 * SUM(valor_produto)
        / SUM(SUM(valor_produto)) OVER (),
        2
    ) AS participacao_percentual
FROM base_vendas
GROUP BY categoria
ORDER BY valor_vendido DESC
LIMIT 10;


-- 18. Os 10 estados com maior valor vendido

SELECT
    estado,
    COUNT(DISTINCT id_pedido) AS pedidos,
    COUNT(DISTINCT id_cliente) AS clientes_compradores,
    SUM(valor_produto) AS valor_vendido,
    ROUND(
        100.0 * SUM(valor_produto)
        / SUM(SUM(valor_produto)) OVER (),
        2
    ) AS participacao_percentual
FROM base_vendas
GROUP BY estado
ORDER BY valor_vendido DESC
LIMIT 10;


-- 19. Comparar janeiro a julho de 2017 e de 2018
-- A comparação utiliza os mesmos meses nos dois anos.

SELECT
    EXTRACT(YEAR FROM data_compra) AS ano,
    COUNT(DISTINCT id_pedido) AS pedidos,
    SUM(valor_produto) AS valor_vendido,
    ROUND(
        SUM(valor_produto)
        / NULLIF(COUNT(DISTINCT id_pedido), 0),
        2
    ) AS ticket_medio
FROM base_vendas
WHERE EXTRACT(MONTH FROM data_compra) BETWEEN 1 AND 7
GROUP BY ano
ORDER BY ano;


-- 20. Exportar a base detalhada para o Power BI
-- Mantemos uma linha por item para permitir filtros
-- e contagens distintas de pedidos e clientes.
-- O arquivo será gravado na pasta dados.

COPY (
    SELECT
        id_pedido,
        numero_item,
        data_compra,
        id_cliente,
        cidade,
        estado,
        id_produto,
        REPLACE(categoria, '_', ' ') AS categoria,
        valor_produto,
        valor_frete
    FROM base_vendas
    ORDER BY data_compra, id_pedido, numero_item
)
TO 'dados/vendas_tratadas.csv'
WITH (
    FORMAT CSV,
    HEADER TRUE,
    DELIMITER ';'
);
