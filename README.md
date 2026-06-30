Modelo conceitual de banco de dados para um sistema de e-commerce, desenvolvido como parte do desafio proposto na plataforma DIO. O esquema foi construído em MySQL e contempla as principais entidades do domínio, com três refinamentos aplicados sobre o modelo inicial.

---

## Refinamentos aplicados

### 1. Cliente PJ e PF
Uma conta pode ser **Pessoa Física (PF)** ou **Pessoa Jurídica (PJ)**, mas nunca as duas ao mesmo tempo. O modelo utiliza uma tabela base `cliente` com uma coluna discriminadora (`tipo`) e duas tabelas especializadas com vínculo 1:1:

- `cliente_pf` — armazena CPF e data de nascimento
- `cliente_pj` — armazena CNPJ, razão social e nome fantasia

A exclusividade é garantida por `UNIQUE KEY` sobre `id_cliente` em cada tabela filha.

### 2. Pagamento com múltiplas formas
Um pedido pode ser pago com mais de uma forma de pagamento. A tabela `pagamento` possui relação **N:1** com `pedido`, permitindo registrar transações independentes por pedido — por exemplo, parte em PIX e parte em cartão de crédito, cada uma com seu próprio status de aprovação.

### 3. Entrega com status e código de rastreio
A tabela `entrega` possui os campos `status_entrega` e `codigo_rastreio`, além de `transportadora`, `prazo_estimado`, `data_envio` e `data_entrega`, cobrindo o ciclo completo de envio de um pedido.

---

## Diagrama do modelo

```
CLIENTE (PF ou PJ, nunca os dois)
    ├── CLIENTE_PF (cpf, data_nascimento)
    ├── CLIENTE_PJ (cnpj, razao_social, nome_fantasia)
    ├── ENDERECO (logradouro, cidade, estado, cep, tipo)
    └── PEDIDO
            ├── ITEM_PEDIDO ──► PRODUTO ──► CATEGORIA
            │                       └── PRODUTO_FORNECEDOR ──► FORNECEDOR
            │                       └── PRODUTO_ESTOQUE    ──► ESTOQUE
            ├── PAGAMENTO (múltiplas por pedido)
            └── ENTREGA ──► ENDERECO
                  └── status_entrega, codigo_rastreio
```

---

## Relacionamentos

### Cliente → Especialização PF / PJ (1:1 exclusivo)
Cada cliente possui vínculo com `cliente_pf` **ou** `cliente_pj`, nunca com ambos. A coluna `tipo ENUM('PF','PJ')` na tabela base serve como discriminador, e a chave única nas tabelas filhas garante a regra no banco.

### Cliente → Endereço (1:N)
Um cliente pode ter múltiplos endereços cadastrados. A tabela `entrega` referencia o endereço específico de destino de cada pedido.

### Pedido → Item → Produto (N:N desmembrada)
A relação muitos-para-muitos entre `pedido` e `produto` é resolvida pela tabela `item_pedido`, que também preserva o `preco_unitario` no momento da compra — protegendo o histórico mesmo que o preço do produto seja alterado depois.

### Pedido → Pagamento (1:N)
Um pedido pode ter mais de uma forma de pagamento registrada. Cada entrada em `pagamento` tem forma, valor, parcelas e status independentes, viabilizando cenários como pagamento combinado (vale + cartão).

### Pedido → Entrega (1:1)
Cada pedido gera exatamente uma entrega. A tabela `entrega` controla o ciclo completo: da postagem à confirmação de recebimento, com código de rastreio e status detalhado.

### Produto → Fornecedor (N:N)
Um produto pode ser fornecido por mais de uma empresa e vice-versa. A tabela `produto_fornecedor` registra o `preco_custo` de cada combinação, permitindo comparação entre fornecedores.

### Produto → Estoque (N:N)
Um produto pode estar distribuído em múltiplos locais, e cada estoque pode conter diferentes produtos. A tabela `produto_estoque` registra a quantidade disponível por local.

---

## Tecnologias utilizadas

- MySQL 8+
- MySQL Workbench (modelagem EER)
