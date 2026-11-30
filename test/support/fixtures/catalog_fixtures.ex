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

  def product_fixture(attrs \\ %{}) do
    attrs = Map.new(attrs)
    category_id = Map.get_lazy(attrs, :category_id, fn -> category_fixture().id end)

    {:ok, product} =
      attrs
      |> Enum.into(%{
        name: "Produto #{System.unique_integer([:positive])}",
        price_cents: 450,
        stock: 10,
        category_id: category_id
      })
      |> Catalog.create_product()

    product
  end
end
