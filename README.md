# Doceria E-commerce

E-commerce para uma microempresa de venda de doces.

## Stack planejada

- **Elixir** + **Phoenix** (LiveView)
- **PostgreSQL** (Ecto)
- **Tailwind CSS**
- Gateway de pagamento com tokenização de cartão e Pix (a definir: Mercado Pago, Pagar.me ou Stripe)

## Rodando localmente

Pré-requisitos: Elixir e Erlang nas versões do `.tool-versions` (recomendado [asdf](https://asdf-vm.com/)) e Docker.

```bash
docker compose up -d   # sobe o PostgreSQL na porta 5432
mix setup              # instala dependências, cria o banco e compila os assets
mix phx.server         # http://localhost:4000
```

Antes de abrir um PR, rode `mix precommit` (compila sem warnings, formata, roda o Credo e os testes).

## Escopo

### Área pública
- **Página inicial**: apresentação da loja e destaques
- **Catálogo de produtos**: listagem dos doces, com filtro por categoria, busca e página de detalhe
- **Carrinho**: funciona também para visitantes e é mesclado ao carrinho do usuário no login

### Área do cliente
- **Cadastro e login**
- **Métodos de pagamento**: cadastro de cartão por tokenização no gateway (nenhum dado sensível do cartão é guardado no banco)
- **Checkout**: endereço de entrega ou retirada na loja, frete, pagamento com cartão ou Pix
- **Minha conta**: dados do usuário logado, edição de perfil, métodos de pagamento e histórico de pedidos
- **Notificações por e-mail** sobre o andamento do pedido

### Área administrativa
- Acesso restrito a administradores
- CRUD de produtos e categorias, com controle de estoque
- Gestão de pedidos, com atualização em tempo real
- Gestão de usuários
- Dashboard com visão geral e faturamento

## Planejamento

Sprints de 1 semana, de **15/12/2026** a **01/02/2027**. Cada sprint é um [milestone](../../milestones).

| Sprint | Período | Entregas |
|---|---|---|
| 1 — Fundação | 15/12 a 21/12 | #1 Setup Phoenix · #2 CI · #4 Modelagem do banco · #3 Layout base · #21 Documentação inicial |
| 2 — Autenticação e home | 22/12 a 28/12 | #5 Cadastro e login · #6 Página inicial |
| 3 — Catálogo e acesso admin | 29/12 a 04/01 | #7 Catálogo de produtos · #10 Controle de acesso do admin |
| 4 — Admin do catálogo e Minha Conta | 05/01 a 11/01 | #11 Gestão de produtos e categorias · #9 Minha Conta |
| 5 — Pagamento e carrinho | 12/01 a 18/01 | #8 Método de pagamento · #15 Modelagem de carrinho e pedidos · #16 Carrinho |
| 6 — Checkout e pedidos | 19/01 a 25/01 | #17 Checkout · #18 Histórico de pedidos · #19 Notificações por e-mail |
| 7 — Admin de pedidos e deploy | 26/01 a 01/02 | #20 Gestão de pedidos · #12 Gestão de usuários · #13 Dashboard · #14 Deploy · #22 Documentação final |

As sprints 2 e 3 caem nas semanas de Natal e Ano Novo e por isso têm menos itens.

### Decisões pendentes

Estas issues precisam de uma decisão antes de começar:

- #8 / #17: qual gateway de pagamento usar
- #17: regra de frete e taxa de entrega
- #14: onde hospedar

## Labels

| Grupo | Labels |
|---|---|
| Área | `setup` `infra` `banco` `auth` `frontend` `pagamento` `pedidos` `admin` |
| Tipo | `tipo: feature` `tipo: bug` `tipo: melhoria` `tipo: docs` |
| Prioridade | `prioridade: alta` `prioridade: média` `prioridade: baixa` |
| Status | `decisão pendente` `bloqueado` |
