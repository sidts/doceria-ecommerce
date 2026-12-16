# Popula o banco com categorias e produtos de exemplo.
#
#     mix run priv/repo/seeds.exs
#
# Pode ser rodado mais de uma vez: registros com o mesmo slug não são duplicados.

import Ecto.Query

alias Doceria.Catalog.{Category, Product, ProductVariant, Slug}
alias Doceria.Repo

upsert_category = fn name ->
  slug = Slug.slugify(name)

  Repo.get_by(Category, slug: slug) ||
    %Category{} |> Category.changeset(%{name: name}) |> Repo.insert!()
end

# Cria o sabor com os tamanhos. Se o sabor já existe, só acrescenta os
# tamanhos que faltam (pelo peso) e atualiza o preço dos que já existem.
upsert_product = fn category, attrs ->
  slug = Slug.slugify(attrs.name)

  case Repo.get_by(Product, slug: slug) do
    nil ->
      %Product{}
      |> Product.changeset(Map.put(attrs, :category_id, category.id))
      |> Repo.insert!()

    product ->
      for variant <- attrs.variants do
        existing =
          Repo.one(
            from v in ProductVariant,
              where: v.product_id == ^product.id and v.weight_grams == ^variant.weight_grams
          )

        case existing do
          nil ->
            %ProductVariant{product_id: product.id}
            |> ProductVariant.changeset(variant)
            |> Repo.insert!()

          existing ->
            existing
            |> ProductVariant.changeset(Map.take(variant, [:name, :price_cents, :position]))
            |> Repo.update!()
        end
      end

      # Tamanho de 200 g criado pela migration nos sabores recheados (que
      # têm 220 g): sai do cardápio, mas fica no banco.
      Repo.update_all(
        from(v in ProductVariant,
          where:
            v.product_id == ^product.id and
              v.weight_grams not in ^Enum.map(attrs.variants, & &1.weight_grams)
        ),
        set: [active: false]
      )

      product
  end
end

# Sabores do cardápio, na ordem em que aparecem no site (Tradicional,
# Goiabinha, depois os novos), com os tamanhos e preços da Marília
# (dez/2026). O estoque é de exemplo.
size = fn name, position, grams, cents, stock ->
  %{name: name, position: position, weight_grams: grams, price_cents: cents, stock: stock}
end

catalog = %{
  "Sequilhos" => [
    %{
      name: "Tradicional",
      description: "O sequilho de polvilho que começou tudo. Derrete na boca.",
      featured: true,
      variants: [
        size.("Pequeno", 1, 60, 540, 20),
        size.("Médio", 2, 200, 1800, 30),
        size.("Grande", 3, 350, 3150, 10)
      ]
    },
    %{
      name: "Goiabinha",
      description: "Sequilho recheado com goiabada. Volta na próxima fornada.",
      variants: [
        size.("Pequeno", 1, 80, 910, 0),
        size.("Médio", 2, 220, 2260, 0),
        size.("Grande", 3, 370, 3755, 0)
      ]
    },
    %{
      name: "Chocolate Branco com Avelã",
      description: "Polvilho, chocolate branco e pedacinhos de avelã tostada.",
      variants: [
        size.("Pequeno", 1, 80, 1000, 15),
        size.("Médio", 2, 220, 2510, 20),
        size.("Grande", 3, 370, 4180, 0)
      ]
    }
  ]
}

for {category_name, products} <- catalog do
  category = upsert_category.(category_name)
  Enum.each(products, &upsert_product.(category, &1))
end

IO.puts(
  "Seeds: #{Repo.aggregate(Category, :count)} categorias, #{Repo.aggregate(Product, :count)} produtos, #{Repo.aggregate(ProductVariant, :count)} tamanhos."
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
