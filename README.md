# Doceria E-commerce

E-commerce para uma microempresa de venda de doces.

## Stack planejada

- **Elixir** + **Phoenix** (LiveView)
- **PostgreSQL** (Ecto)
- **Tailwind CSS**
- Gateway de pagamento com tokenização de cartão (a definir: Mercado Pago, Pagar.me ou Stripe)

## Escopo

### Área pública
- **Página inicial**: apresentação da loja e destaques
- **Catálogo de produtos**: listagem dos doces, com filtro por categoria e página de detalhe

### Área do cliente
- **Cadastro e login**
- **Métodos de pagamento**: cadastro de cartão por tokenização no gateway (nenhum dado sensível do cartão é guardado no banco)
- **Minha conta**: dados do usuário logado, edição de perfil e gestão dos métodos de pagamento

### Área administrativa
- Acesso restrito a administradores
- CRUD de produtos e categorias
- Gestão de usuários
- Dashboard com visão geral

O andamento está nas [issues](../../issues).
