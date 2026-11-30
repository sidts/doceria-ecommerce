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

catalog = %{
  "Brigadeiros" => [
    %{
      name: "Brigadeiro tradicional",
      description: "Chocolate belga 50% cacau, finalizado com granulado.",
      price_cents: 450,
      stock: 120,
      featured: true
    },
    %{
      name: "Brigadeiro de pistache",
      description: "Pistache siciliano com pedacinhos crocantes.",
      price_cents: 650,
      stock: 60,
      featured: true
    },
    %{
      name: "Beijinho",
      description: "Coco fresco ralado e cravo.",
      price_cents: 450,
      stock: 80
    }
  ],
  "Bolos" => [
    %{
      name: "Bolo de cenoura com cobertura",
      description: "Massa fofinha com calda de chocolate. Serve 10 pessoas.",
      price_cents: 6500,
      stock: 5,
      featured: true
    },
    %{
      name: "Bolo de fubá com goiabada",
      description: "Receita de vó, com pedaços de goiabada cascão.",
      price_cents: 5500,
      stock: 4
    }
  ],
  "Tortas" => [
    %{
      name: "Torta de limão",
      description: "Base crocante, creme de limão siciliano e merengue maçaricado.",
      price_cents: 8900,
      stock: 3,
      featured: true
    },
    %{
      name: "Torta holandesa",
      description: "Creme de baunilha, biscoito e ganache de chocolate meio amargo.",
      price_cents: 9900,
      stock: 2
    }
  ],
  "Doces finos" => [
    %{
      name: "Camafeu de nozes",
      description: "Nozes, fondant e meia noz por cima. Caixa com 6 unidades.",
      price_cents: 4200,
      stock: 15
    },
    %{
      name: "Trufa de maracujá",
      description: "Ganache de chocolate branco com maracujá.",
      price_cents: 700,
      stock: 0
    }
  ],
  "Presentes" => [
    %{
      name: "Caixa presente com 12 doces",
      description: "Seleção sortida da casa em caixa de presente com laço.",
      price_cents: 7800,
      stock: 10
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
