defmodule Doceria.Catalog do
  @moduledoc """
  Contexto do catálogo: categorias e produtos.
  """
  import Ecto.Query

  alias Doceria.Catalog.{Category, Product}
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
    Repo.all(from p in active_products(), order_by: p.name, preload: :category)
  end

  @doc """
  Produtos ativos na ordem do cardápio: a ordem de cadastro (os sabores da
  casa primeiro, os novos depois). Esgotados continuam na lista.
  """
  def list_menu_products do
    Repo.all(
      from p in active_products(), order_by: [asc: p.inserted_at, asc: p.id], preload: :category
    )
  end

  @doc "Produtos ativos marcados como destaque, para a página inicial."
  def list_featured_products(limit \\ 4) do
    Repo.all(
      from p in active_products(),
        where: p.featured,
        order_by: [desc: p.inserted_at, asc: p.name],
        limit: ^limit,
        preload: :category
    )
  end

  def get_active_product_by_slug!(slug) do
    Repo.one!(from p in active_products(), where: p.slug == ^slug, preload: :category)
  end

  def create_product(attrs) do
    %Product{}
    |> Product.changeset(attrs)
    |> Repo.insert()
  end

  defp active_products, do: from(p in Product, where: p.active)
end
