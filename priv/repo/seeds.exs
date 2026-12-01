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
# Goiabinha, depois os novos). Preço do pote de 200 g.
# ATENÇÃO: preços e estoque são de exemplo (base R$ 90,00/kg); confirme antes de publicar.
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
      price_cents: 1800,
      stock: 0
    },
    %{
      name: "Chocolate Branco com Avelã",
      description: "Polvilho, chocolate branco e pedacinhos de avelã tostada.",
      price_cents: 1800,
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
