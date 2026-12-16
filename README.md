# Doceria E-commerce

E-commerce da **Sequilhos da Marília**, biscoitinhos de polvilho feitos à mão em Brasília.

## Stack

- **Elixir 1.19** / **Erlang/OTP 28** + **Phoenix 1.8** (LiveView)
- **PostgreSQL 17** (Ecto)
- **Tailwind CSS v4** + **daisyUI**, com os tokens do design system da marca (temas claro e escuro automático)
- Gateway de pagamento com tokenização de cartão e Pix (a definir: Mercado Pago, Pagar.me ou Stripe)

## Rodando localmente

### Pré-requisitos

| Ferramenta | Versão | Observação |
|---|---|---|
| Erlang | 28.5 | definida no `.tool-versions` |
| Elixir | 1.19.4 | definida no `.tool-versions` |
| Docker + Docker Compose | qualquer recente | para o PostgreSQL |

Com o [asdf](https://asdf-vm.com/), `asdf install` na raiz instala as versões certas. Se preferir um PostgreSQL instalado na máquina em vez do Docker, ele precisa aceitar o usuário `postgres` / senha `postgres` em `localhost:5432` (veja `config/dev.exs`).

### Passo a passo

```bash
git clone https://github.com/sidts/doceria-ecommerce.git
cd doceria-ecommerce

docker compose up -d   # sobe o PostgreSQL na porta 5432
mix setup              # dependências, banco (com seeds) e assets
mix phx.server         # http://localhost:4000
```

Para rodar com um console interativo: `iex -S mix phx.server`.

Em desenvolvimento os e-mails (confirmação de conta, recuperação de senha) não são enviados: ficam na caixa local em http://localhost:4000/dev/mailbox.

### Banco de dados

```bash
mix ecto.migrate                 # aplica migrations pendentes
mix ecto.reset                   # apaga, recria e popula com os seeds
mix run priv/repo/seeds.exs      # roda só os seeds (pode repetir sem duplicar)
docker compose down              # para o PostgreSQL (os dados ficam no volume)
docker compose down -v           # para e apaga os dados
```

### Administrador

A área administrativa fica em `/admin` e só abre para usuários com papel `admin`.

- **Desenvolvimento:** os seeds criam `admin@example.com` com a senha `polvilho123`.
- **Criar ou promover um admin:**

  ```bash
  mix doceria.criar_admin marilia@exemplo.com --nome "Marília"            # gera e mostra a senha
  mix doceria.criar_admin marilia@exemplo.com --nome "Marília" --senha "…"  # senha escolhida
  mix doceria.criar_admin cliente@exemplo.com                              # promove conta existente
  ```

- **Produção (release, sem Mix):** `bin/doceria eval 'Doceria.Release.create_admin("marilia@exemplo.com", "Marília")'`.

### Variáveis de ambiente

Em desenvolvimento e teste nenhuma variável é necessária. As usadas em produção estão documentadas em [`.env.example`](.env.example).

## Testes e qualidade

```bash
mix test                          # roda todos os testes
mix test test/doceria/catalog_test.exs:30   # um arquivo ou uma linha
mix format                        # formata o código
mix credo --strict                # análise estática
mix precommit                     # tudo acima + compile sem warnings
```

**Rode `mix precommit` antes de abrir um PR.** O CI (GitHub Actions) roda as mesmas verificações em todo PR e em push na `main`.

## Estrutura do projeto

```
lib/
├── doceria/                 # regras de negócio (contextos)
│   ├── accounts.ex          #   Accounts: usuários e papéis
│   ├── accounts/user.ex
│   ├── catalog.ex           #   Catalog: categorias e produtos
│   ├── catalog/             #     category.ex, product.ex, slug.ex
│   ├── payments/            #   Payments: cartões tokenizados
│   └── repo.ex
└── doceria_web/             # camada web
    ├── components/
    │   ├── core_components.ex   # botão, inputs, flash, ícones (gerados pelo Phoenix)
    │   ├── ui_components.ex     # componentes da marca: cartão de produto, etiqueta, recado...
    │   └── layouts.ex           # header, footer e layout das páginas
    ├── controllers/         # páginas estáticas (ex.: home)
    ├── store_info.ex        # dados públicos da loja (config :doceria, :store)
    └── router.ex
priv/
├── repo/migrations/         # migrations do Ecto
├── repo/seeds.exs           # dados de exemplo
└── static/images/marca/     # logos e ícones da marca (veja o README da pasta)
assets/css/app.css           # tokens de cor, tipografia e escala do design system
test/                        # espelha lib/; fixtures em test/support/fixtures
```

### Contextos

O código de negócio fica em [contextos do Phoenix](https://hexdocs.pm/phoenix/contexts.html). A camada web chama **só as funções públicas do contexto** (ex.: `Catalog.list_featured_products/1`), nunca o `Repo` direto.

| Contexto | Responsabilidade | Tabelas |
|---|---|---|
| `Doceria.Accounts` | usuários, papéis (`customer` / `admin`), cadastro, login, confirmação de e-mail e recuperação de senha | `users`, `users_tokens` |
| `Doceria.Catalog` | categorias, sabores, tamanhos do pote (preço e estoque por tamanho) e destaques | `categories`, `products`, `product_variants` |
| `Doceria.Payments` | cartões salvos (só o token do gateway) | `payment_methods` |

Contextos previstos: `Orders` (carrinho e pedidos, #15).

### Convenções

- Valores em dinheiro são guardados **em centavos** (`price_cents`) e formatados com `<.price cents={...} />`.
- **Preço e estoque ficam no tamanho do pote** (`ProductVariant`), não no sabor: cada sabor tem os seus tamanhos (o peso muda por sabor). O cartão usa `Product.default_variant/1` (o pote do meio) e `Product.selected_variant/2`; peso sempre com `ProductVariant.weight_label/1` (`"200 g"`). Telas que mostram cartões de sabor tratam o evento `"selecionar_tamanho"` com `DoceriaWeb.Cardapio.parse_selection/1`.
- URLs de produtos e categorias usam **slug**, gerado automaticamente a partir do nome.
- Dados de contato da loja ficam em `config :doceria, :store` (`config/config.exs`).
- **Usuário logado**: use `@current_scope.user` (nunca `@current_user`) e passe `current_scope={@current_scope}` para o `<Layouts.app>`. Páginas que exigem login entram no `live_session :require_authenticated_user` do router; páginas abertas, no `live_session :current_user`. Páginas do painel ficam em `DoceriaWeb.Admin`, no `live_session :require_admin` do scope `/admin`, e usam `<Layouts.admin active={:secao}>`; ao criar uma seção, troque o `nil` dela em `admin_sections/0` (`layouts.ex`) pelo caminho.
- **Visual**: siga o design system Sequilhos da Marília. Cores só pelos tokens com os nomes do manual (`bg-nuvem`, `text-tinta-suave`, `bg-roxo`, `bg-azul-ceu`, `bg-lilas-clarinho`...), nunca hex soltos, porque eles trocam juntos no tema escuro. `roxo` é a cor de ação (botão principal); `manteiga` e `manteiga-borda` são só para desenhar biscoito. Cada sabor aparece com o seu personagem (`priv/static/images/marca/personagens`). Tipografia: `titulo-xl` a `titulo-s` (Fraunces), `corpo-l`, `preco`, `legenda`, `rotulo` e `recado` (Caveat). Caixa alta só no `rotulo`.

## Contribuindo

Veja o [CONTRIBUTING.md](CONTRIBUTING.md): fluxo de branches, padrão de commits e de PRs.

## Escopo

### Área pública
- **Página inicial**: apresentação da loja e destaques
- **Catálogo de produtos** (`/sabores`): listagem dos doces, com filtro por categoria, busca (sem diferenciar acentos), paginação e página de detalhe (`/sabores/:slug`) com o seletor de tamanho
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
