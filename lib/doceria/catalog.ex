defmodule Doceria.Catalog do
  @moduledoc """
  Contexto do catálogo: categorias, sabores e tamanhos do pote.

  Os sabores sempre vêm com a categoria e os tamanhos (`:variants`)
  pré-carregados, na ordem do cardápio.
  """
  import Ecto.Query

  alias Doceria.Catalog.{Category, Product, ProductVariant}
  alias Doceria.Repo

  ## Categorias

  def list_categories do
    Repo.all(from c in Category, order_by: c.name)
  end

  def get_category_by_slug!(slug), do: Repo.get_by!(Category, slug: slug)

  def create_category(attrs) do
    %Category{}
    |> Category.changeset(attrs)
    |> Repo.insert()
  end

  ## Produtos

  @doc "Produtos ativos, visíveis na loja."
  def list_active_products do
    Repo.all(from p in active_products(), order_by: p.name, preload: ^product_preloads())
  end

  @doc """
  Produtos ativos na ordem do cardápio: a ordem de cadastro (os sabores da
  casa primeiro, os novos depois). Esgotados continuam na lista.
  """
  def list_menu_products do
    Repo.all(
      from p in active_products(),
        order_by: [asc: p.inserted_at, asc: p.id],
        preload: ^product_preloads()
    )
  end

  @doc "Produtos ativos marcados como destaque, para a página inicial."
  def list_featured_products(limit \\ 4) do
    Repo.all(
      from p in active_products(),
        where: p.featured,
        order_by: [desc: p.inserted_at, asc: p.name],
        limit: ^limit,
        preload: ^product_preloads()
    )
  end

  def get_active_product_by_slug!(slug) do
    Repo.one!(from p in active_products(), where: p.slug == ^slug, preload: ^product_preloads())
  end

  @doc "Sabor ativo pelo id, com categoria e tamanhos. `nil` se não existir."
  def get_active_product(id) do
    Repo.one(from p in active_products(), where: p.id == ^id, preload: ^product_preloads())
  end

  def create_product(attrs) do
    %Product{}
    |> Product.changeset(attrs)
    |> Repo.insert()
    |> case do
      {:ok, product} -> {:ok, Repo.preload(product, product_preloads(), force: true)}
      error -> error
    end
  end

  defp active_products, do: from(p in Product, where: p.active)

  defp product_preloads do
    [
      :category,
      variants: from(v in ProductVariant, order_by: [asc: v.position, asc: v.weight_grams])
    ]
  end
end
