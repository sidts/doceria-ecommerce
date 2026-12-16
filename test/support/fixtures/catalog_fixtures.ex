defmodule Doceria.CatalogFixtures do
  @moduledoc """
  Helpers para criar categorias e produtos nos testes.
  """
  alias Doceria.Catalog

  def category_fixture(attrs \\ %{}) do
    {:ok, category} =
      attrs
      |> Enum.into(%{name: "Categoria #{System.unique_integer([:positive])}"})
      |> Catalog.create_category()

    category
  end

  @doc """
  Cria um sabor. Sem `:variants`, cria um tamanho "Médio" de 200 g; os
  atalhos `:price_cents` e `:stock` valem para esse tamanho.
  """
  def product_fixture(attrs \\ %{}) do
    attrs = Map.new(attrs)
    category_id = Map.get_lazy(attrs, :category_id, fn -> category_fixture().id end)

    variants =
      Map.get_lazy(attrs, :variants, fn ->
        [
          variant_attrs(%{
            price_cents: Map.get(attrs, :price_cents, 450),
            stock: Map.get(attrs, :stock, 10)
          })
        ]
      end)

    {:ok, product} =
      attrs
      |> Map.drop([:price_cents, :stock])
      |> Enum.into(%{
        name: "Produto #{System.unique_integer([:positive])}",
        category_id: category_id
      })
      |> Map.put(:variants, variants)
      |> Catalog.create_product()

    product
  end

  @doc "Atributos de um tamanho de pote."
  def variant_attrs(attrs \\ %{}) do
    Enum.into(attrs, %{name: "Médio", weight_grams: 200, price_cents: 450, stock: 10, position: 2})
  end

  @doc "Os três tamanhos do Tradicional, com estoque."
  def three_sizes(stocks \\ {10, 10, 10}) do
    {p, m, g} = stocks

    [
      variant_attrs(%{
        name: "Pequeno",
        weight_grams: 60,
        price_cents: 540,
        stock: p,
        position: 1
      }),
      variant_attrs(%{
        name: "Médio",
        weight_grams: 200,
        price_cents: 1800,
        stock: m,
        position: 2
      }),
      variant_attrs(%{
        name: "Grande",
        weight_grams: 350,
        price_cents: 3150,
        stock: g,
        position: 3
      })
    ]
  end
end
