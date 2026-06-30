-- ============================================================
--  PROJETO CONCEITUAL DE BANCO DE DADOS - E-COMMERCE
--  Desafio: Refinando o Modelo
--  Refinamentos incluídos:
--    1. Cliente PJ ou PF (não ambos)
--    2. Pagamento com múltiplas formas por pedido
--    3. Entrega com status e código de rastreio
-- ============================================================

-- ============================================================
--  CLIENTE (base comum PJ e PF)
-- ============================================================

CREATE TABLE cliente (
    id_cliente    INT          NOT NULL AUTO_INCREMENT,
    nome          VARCHAR(150) NOT NULL,
    email         VARCHAR(150) NOT NULL,
    telefone      VARCHAR(20),
    tipo          ENUM('PF','PJ') NOT NULL,
    data_cadastro DATETIME     NOT NULL DEFAULT NOW(),
    ativo         BOOLEAN      NOT NULL DEFAULT TRUE,
    PRIMARY KEY (id_cliente),
    UNIQUE KEY uq_cliente_email (email)
);

-- Pessoa Física (somente quando tipo = 'PF')
CREATE TABLE cliente_pf (
    id_cliente_pf  INT      NOT NULL AUTO_INCREMENT,
    id_cliente     INT      NOT NULL,
    cpf            CHAR(11) NOT NULL,
    data_nascimento DATE,
    PRIMARY KEY (id_cliente_pf),
    UNIQUE KEY uq_cpf   (cpf),
    UNIQUE KEY uq_pf_cli (id_cliente),           -- 1-para-1 com cliente
    CONSTRAINT fk_pf_cliente
        FOREIGN KEY (id_cliente) REFERENCES cliente (id_cliente)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- Pessoa Jurídica (somente quando tipo = 'PJ')
CREATE TABLE cliente_pj (
    id_cliente_pj   INT          NOT NULL AUTO_INCREMENT,
    id_cliente      INT          NOT NULL,
    cnpj            CHAR(14)     NOT NULL,
    razao_social    VARCHAR(200) NOT NULL,
    nome_fantasia   VARCHAR(200),
    inscricao_est   VARCHAR(30),
    PRIMARY KEY (id_cliente_pj),
    UNIQUE KEY uq_cnpj   (cnpj),
    UNIQUE KEY uq_pj_cli (id_cliente),           -- 1-para-1 com cliente
    CONSTRAINT fk_pj_cliente
        FOREIGN KEY (id_cliente) REFERENCES cliente (id_cliente)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- ============================================================
--  ENDEREÇO
-- ============================================================

CREATE TABLE endereco (
    id_endereco   INT          NOT NULL AUTO_INCREMENT,
    id_cliente    INT          NOT NULL,
    logradouro    VARCHAR(250) NOT NULL,
    numero        VARCHAR(10),
    complemento   VARCHAR(100),
    bairro        VARCHAR(100),
    cidade        VARCHAR(100) NOT NULL,
    estado        CHAR(2)      NOT NULL,
    cep           CHAR(8)      NOT NULL,
    tipo_endereco ENUM('Residencial','Comercial','Entrega','Cobrança')
                               NOT NULL DEFAULT 'Entrega',
    PRIMARY KEY (id_endereco),
    CONSTRAINT fk_end_cliente
        FOREIGN KEY (id_cliente) REFERENCES cliente (id_cliente)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- ============================================================
--  CATEGORIA E PRODUTO
-- ============================================================

CREATE TABLE categoria (
    id_categoria INT          NOT NULL AUTO_INCREMENT,
    nome         VARCHAR(100) NOT NULL,
    descricao    TEXT,
    PRIMARY KEY (id_categoria)
);

CREATE TABLE produto (
    id_produto    INT            NOT NULL AUTO_INCREMENT,
    id_categoria  INT,
    nome          VARCHAR(200)   NOT NULL,
    descricao     TEXT,
    preco         DECIMAL(12, 2) NOT NULL,
    imagem_url    VARCHAR(500),
    ativo         BOOLEAN        NOT NULL DEFAULT TRUE,
    data_cadastro DATETIME       NOT NULL DEFAULT NOW(),
    PRIMARY KEY (id_produto),
    CONSTRAINT fk_prod_categoria
        FOREIGN KEY (id_categoria) REFERENCES categoria (id_categoria)
        ON DELETE SET NULL ON UPDATE CASCADE
);

-- ============================================================
--  FORNECEDOR
-- ============================================================

CREATE TABLE fornecedor (
    id_fornecedor INT          NOT NULL AUTO_INCREMENT,
    razao_social  VARCHAR(200) NOT NULL,
    cnpj          CHAR(14)     NOT NULL,
    contato       VARCHAR(100),
    telefone      VARCHAR(20),
    email         VARCHAR(150),
    PRIMARY KEY (id_fornecedor),
    UNIQUE KEY uq_forn_cnpj (cnpj)
);

-- Relação N:N produto ↔ fornecedor
CREATE TABLE produto_fornecedor (
    id_produto    INT            NOT NULL,
    id_fornecedor INT            NOT NULL,
    preco_custo   DECIMAL(12, 2),
    PRIMARY KEY (id_produto, id_fornecedor),
    CONSTRAINT fk_pf_produto
        FOREIGN KEY (id_produto)    REFERENCES produto    (id_produto)    ON DELETE CASCADE,
    CONSTRAINT fk_pf_fornecedor
        FOREIGN KEY (id_fornecedor) REFERENCES fornecedor (id_fornecedor) ON DELETE CASCADE
);

-- ============================================================
--  ESTOQUE
-- ============================================================

CREATE TABLE estoque (
    id_estoque  INT          NOT NULL AUTO_INCREMENT,
    local       VARCHAR(100) NOT NULL,
    responsavel VARCHAR(100),
    PRIMARY KEY (id_estoque)
);

-- Relação N:N produto ↔ estoque
CREATE TABLE produto_estoque (
    id_produto  INT NOT NULL,
    id_estoque  INT NOT NULL,
    quantidade  INT NOT NULL DEFAULT 0,
    PRIMARY KEY (id_produto, id_estoque),
    CONSTRAINT fk_pe_produto
        FOREIGN KEY (id_produto) REFERENCES produto  (id_produto)  ON DELETE CASCADE,
    CONSTRAINT fk_pe_estoque
        FOREIGN KEY (id_estoque) REFERENCES estoque  (id_estoque)  ON DELETE CASCADE
);

-- ============================================================
--  PEDIDO
-- ============================================================

CREATE TABLE pedido (
    id_pedido     INT            NOT NULL AUTO_INCREMENT,
    id_cliente    INT            NOT NULL,
    status_pedido ENUM(
        'Aguardando Pagamento',
        'Pagamento Confirmado',
        'Em Preparação',
        'Enviado',
        'Entregue',
        'Cancelado'
    )                            NOT NULL DEFAULT 'Aguardando Pagamento',
    frete         DECIMAL(10, 2) NOT NULL DEFAULT 0.00,
    descricao     TEXT,
    data_pedido   DATETIME       NOT NULL DEFAULT NOW(),
    PRIMARY KEY (id_pedido),
    CONSTRAINT fk_ped_cliente
        FOREIGN KEY (id_cliente) REFERENCES cliente (id_cliente)
        ON DELETE RESTRICT ON UPDATE CASCADE
);

-- Itens do pedido
CREATE TABLE item_pedido (
    id_item        INT            NOT NULL AUTO_INCREMENT,
    id_pedido      INT            NOT NULL,
    id_produto     INT            NOT NULL,
    quantidade     INT            NOT NULL,
    preco_unitario DECIMAL(12, 2) NOT NULL,
    PRIMARY KEY (id_item),
    CONSTRAINT fk_ip_pedido
        FOREIGN KEY (id_pedido)  REFERENCES pedido  (id_pedido)  ON DELETE CASCADE,
    CONSTRAINT fk_ip_produto
        FOREIGN KEY (id_produto) REFERENCES produto (id_produto) ON DELETE RESTRICT
);

-- ============================================================
--  PAGAMENTO
--  Refinamento: um pedido pode ter MÚLTIPLAS formas de pagamento
-- ============================================================

CREATE TABLE pagamento (
    id_pagamento     INT            NOT NULL AUTO_INCREMENT,
    id_pedido        INT            NOT NULL,
    forma_pagamento  ENUM(
        'Cartão de Crédito',
        'Cartão de Débito',
        'PIX',
        'Boleto',
        'Vale-Presente'
    )                               NOT NULL,
    valor            DECIMAL(12, 2) NOT NULL,
    status_pagamento ENUM(
        'Pendente',
        'Aprovado',
        'Recusado',
        'Estornado'
    )                               NOT NULL DEFAULT 'Pendente',
    num_parcelas     TINYINT        NOT NULL DEFAULT 1,
    codigo_transacao VARCHAR(100),
    data_pagamento   DATETIME,
    PRIMARY KEY (id_pagamento),
    CONSTRAINT fk_pag_pedido
        FOREIGN KEY (id_pedido) REFERENCES pedido (id_pedido)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- ============================================================
--  ENTREGA
--  Refinamento: possui status + código de rastreio
-- ============================================================

CREATE TABLE entrega (
    id_entrega      INT          NOT NULL AUTO_INCREMENT,
    id_pedido       INT          NOT NULL,
    id_endereco     INT          NOT NULL,
    status_entrega  ENUM(
        'Aguardando Postagem',
        'Postado',
        'Em Trânsito',
        'Saiu para Entrega',
        'Entregue',
        'Tentativa Falha',
        'Devolvido'
    )                            NOT NULL DEFAULT 'Aguardando Postagem',
    codigo_rastreio VARCHAR(50),              -- refinamento obrigatório
    transportadora  VARCHAR(100),
    prazo_estimado  DATE,
    data_envio      DATE,
    data_entrega    DATE,
    PRIMARY KEY (id_entrega),
    UNIQUE KEY uq_entrega_pedido (id_pedido), -- 1 entrega por pedido
    CONSTRAINT fk_ent_pedido
        FOREIGN KEY (id_pedido)   REFERENCES pedido    (id_pedido)   ON DELETE CASCADE,
    CONSTRAINT fk_ent_endereco
        FOREIGN KEY (id_endereco) REFERENCES endereco  (id_endereco) ON DELETE RESTRICT
);

-- ============================================================
--  DADOS DE EXEMPLO
-- ============================================================

-- Categorias
INSERT INTO categoria (nome, descricao) VALUES
    ('Eletrônicos',    'Smartphones, tablets e acessórios'),
    ('Informática',    'Notebooks, periféricos e componentes'),
    ('Moda',           'Roupas, calçados e acessórios');

-- Clientes
INSERT INTO cliente (nome, email, telefone, tipo) VALUES
    ('João Silva',          'joao@email.com',    '48991110001', 'PF'),
    ('Tech Solutions LTDA', 'contato@tech.com',  '48332220002', 'PJ'),
    ('Maria Oliveira',      'maria@email.com',   '48993330003', 'PF');

-- Dados PF
INSERT INTO cliente_pf (id_cliente, cpf, data_nascimento) VALUES
    (1, '12345678901', '1990-05-10'),
    (3, '98765432100', '1985-11-22');

-- Dados PJ
INSERT INTO cliente_pj (id_cliente, cnpj, razao_social, nome_fantasia) VALUES
    (2, '12345678000199', 'Tech Solutions LTDA', 'TechShop');

-- Endereços
INSERT INTO endereco (id_cliente, logradouro, numero, cidade, estado, cep, tipo_endereco) VALUES
    (1, 'Rua das Flores',     '100', 'Criciúma',   'SC', '88800000', 'Entrega'),
    (2, 'Av. Comercial',      '500', 'Florianópolis', 'SC', '88010000', 'Comercial'),
    (3, 'Rua dos Pinheiros',  '45',  'Joinville',  'SC', '89200000', 'Entrega');

-- Produtos
INSERT INTO produto (id_categoria, nome, descricao, preco) VALUES
    (1, 'Smartphone X Pro',  'Tela 6.7", 256 GB',  3499.90),
    (2, 'Notebook Ultra 15', 'i7, 16 GB RAM, SSD',  6999.00),
    (1, 'Fone Bluetooth Z',  'ANC, 30h bateria',     399.90);

-- Fornecedores
INSERT INTO fornecedor (razao_social, cnpj, contato, email) VALUES
    ('Distribuidora Alpha LTDA', '11111111000111', 'Carlos Lima',  'vendas@alpha.com'),
    ('Importadora Beta S.A.',    '22222222000122', 'Ana Ferreira', 'vendas@beta.com');

-- Produto ↔ Fornecedor
INSERT INTO produto_fornecedor (id_produto, id_fornecedor, preco_custo) VALUES
    (1, 1, 2100.00),
    (2, 1, 4500.00),
    (2, 2, 4300.00),
    (3, 2,  200.00);

-- Estoque
INSERT INTO estoque (local, responsavel) VALUES
    ('Galpão A - Criciúma',      'Pedro Santos'),
    ('Galpão B - Florianópolis', 'Lúcia Ramos');

INSERT INTO produto_estoque (id_produto, id_estoque, quantidade) VALUES
    (1, 1, 50), (2, 1, 20), (3, 1, 100),
    (2, 2, 15), (3, 2,  80);

-- Pedidos
INSERT INTO pedido (id_cliente, status_pedido, frete, descricao) VALUES
    (1, 'Pagamento Confirmado', 25.00, 'Pedido contém 1 smartphone'),
    (3, 'Em Preparação',        0.00,  'Frete grátis acima de R$ 500');

-- Itens do Pedido
INSERT INTO item_pedido (id_pedido, id_produto, quantidade, preco_unitario) VALUES
    (1, 1, 1, 3499.90),
    (2, 2, 1, 6999.00),
    (2, 3, 2,  399.90);

-- Pagamentos (Refinamento: múltiplas formas por pedido)
INSERT INTO pagamento (id_pedido, forma_pagamento, valor, status_pagamento, num_parcelas, data_pagamento) VALUES
    (1, 'Cartão de Crédito', 3499.90, 'Aprovado', 12, NOW()),
    (2, 'PIX',               4000.00, 'Aprovado',  1, NOW()),
    (2, 'Vale-Presente',     3798.80, 'Aprovado',  1, NOW());  -- saldo complementado com vale

-- Entregas (Refinamento: status + código de rastreio)
INSERT INTO entrega (id_pedido, id_endereco, status_entrega, codigo_rastreio, transportadora, prazo_estimado, data_envio) VALUES
    (1, 1, 'Em Trânsito',        'BR123456789SC', 'Correios - SEDEX', '2026-07-05', '2026-06-30'),
    (2, 3, 'Aguardando Postagem', NULL,            'Jadlog',           '2026-07-08', NULL);

-- ============================================================
--  CONSULTAS ÚTEIS
-- ============================================================

-- Ver todos os clientes com seu tipo (PF/PJ) e documento
-- SELECT c.id_cliente, c.nome, c.tipo,
--        COALESCE(pf.cpf, pj.cnpj) AS documento
-- FROM cliente c
-- LEFT JOIN cliente_pf pf ON pf.id_cliente = c.id_cliente
-- LEFT JOIN cliente_pj pj ON pj.id_cliente = c.id_cliente;

-- Ver pedidos com formas de pagamento e valores (múltiplos pagamentos)
-- SELECT p.id_pedido, c.nome, pa.forma_pagamento, pa.valor, pa.status_pagamento
-- FROM pedido p
-- JOIN cliente  c  ON c.id_cliente  = p.id_cliente
-- JOIN pagamento pa ON pa.id_pedido = p.id_pedido
-- ORDER BY p.id_pedido, pa.forma_pagamento;

-- Ver entregas com status e código de rastreio
-- SELECT e.id_entrega, p.id_pedido, e.status_entrega,
--        COALESCE(e.codigo_rastreio, '(não gerado)') AS rastreio,
--        e.transportadora, e.prazo_estimado
-- FROM entrega e
-- JOIN pedido p ON p.id_pedido = e.id_pedido;
