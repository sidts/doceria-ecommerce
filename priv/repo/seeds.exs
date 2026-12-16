# Popula o banco com categorias e produtos de exemplo.
#
#     mix run priv/repo/seeds.exs
#
# Pode ser rodado mais de uma vez: registros com o mesmo slug não são duplicados.

alias Doceria.Catalog.{Category, Product, Slug}
alias Doceria.Repo

upsert_category = fn name ->
  slug = Slug.slugify(name)

  Repo.get_by(Category, slug: slug) ||
    %Category{} |> Category.changeset(%{name: name}) |> Repo.insert!()
end

upsert_product = fn category, attrs ->
  slug = Slug.slugify(attrs.name)

  Repo.get_by(Product, slug: slug) ||
    %Product{}
    |> Product.changeset(Map.put(attrs, :category_id, category.id))
    |> Repo.insert!()
end

# Sabores do cardápio, na ordem em que aparecem no site (Tradicional,
# Goiabinha, depois os novos). Preço do pote médio, até os tamanhos do pote
# (#31) entrarem. Tabela de preços da Marília (dez/2026):
#
#   Sabor                       Pequeno         Médio            Grande
#   Tradicional                 60 g  R$ 5,40   200 g  R$ 18,00   350 g  R$ 31,50
#   Goiabinha                   80 g  R$ 9,10   220 g  R$ 22,60   370 g  R$ 37,55
#   Chocolate Branco com Avelã  80 g  R$ 10,00  220 g  R$ 25,10   370 g  R$ 41,80
#
# O estoque é de exemplo.
catalog = %{
  "Sequilhos" => [
    %{
      name: "Tradicional",
      description: "O sequilho de polvilho que começou tudo. Derrete na boca.",
      price_cents: 1800,
      stock: 30,
      featured: true
    },
    %{
      name: "Goiabinha",
      description: "Sequilho recheado com goiabada. Volta na próxima fornada.",
      price_cents: 2260,
      stock: 0
    },
    %{
      name: "Chocolate Branco com Avelã",
      description: "Polvilho, chocolate branco e pedacinhos de avelã tostada.",
      price_cents: 2510,
      stock: 20
    }
  ]
}

for {category_name, products} <- catalog do
  category = upsert_category.(category_name)
  Enum.each(products, &upsert_product.(category, &1))
end

IO.puts(
  "Seeds: #{Repo.aggregate(Category, :count)} categorias, #{Repo.aggregate(Product, :count)} produtos."
)

# Administrador de exemplo, só em desenvolvimento. Em produção, crie o
# administrador com `mix doceria.criar_admin` ou `Doceria.Release.create_admin/3`.
if Mix.env() == :dev do
  case Doceria.Accounts.create_or_promote_admin(%{
         email: "admin@example.com",
         name: "Admin de desenvolvimento",
         password: "polvilho123"
       }) do
    {:ok, :created, _user, _password} ->
      IO.puts("Seeds: admin@example.com criado (senha polvilho123).")

    {:ok, :promoted, _user} ->
      IO.puts("Seeds: admin@example.com já existe e é admin.")
  end
end
