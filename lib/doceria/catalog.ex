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

  @catalog_page_size 12

  @doc """
  Página do catálogo: sabores ativos, na ordem do cardápio, com filtros.

  Opções (todas opcionais):

    * `:categoria` - slug da categoria;
    * `:busca` - parte do nome, sem diferenciar maiúsculas nem acentos;
    * `:pagina` - número da página, a partir de 1;
    * `:por_pagina` - itens por página (padrão #{@catalog_page_size}).

  Retorna `%{entries: [...], page: 1, total_pages: 1, total: 0}`. Uma página
  além da última vira a última.
  """
  def list_catalog(opts \\ []) do
    per_page = Keyword.get(opts, :por_pagina, @catalog_page_size)

    query =
      active_products()
      |> filter_category(Keyword.get(opts, :categoria))
      |> filter_search(Keyword.get(opts, :busca))

    total = Repo.aggregate(query, :count)
    total_pages = max(ceil(total / per_page), 1)
    page = opts |> Keyword.get(:pagina, 1) |> max(1) |> min(total_pages)

    entries =
      Repo.all(
        from p in query,
          order_by: [asc: p.inserted_at, asc: p.id],
          limit: ^per_page,
          offset: ^((page - 1) * per_page),
          preload: ^product_preloads()
      )

    %{entries: entries, page: page, total_pages: total_pages, total: total}
  end

  defp filter_category(query, slug) when is_binary(slug) and slug != "" do
    from p in query, join: c in assoc(p, :category), where: c.slug == ^slug
  end

  defp filter_category(query, _slug), do: query

  defp filter_search(query, term) when is_binary(term) do
    case String.trim(term) do
      "" ->
        query

      term ->
        pattern = "%" <> escape_like(term) <> "%"
        from p in query, where: fragment("unaccent(?) ILIKE unaccent(?)", p.name, ^pattern)
    end
  end

  defp filter_search(query, _term), do: query

  defp escape_like(term), do: String.replace(term, ~r/([\\%_])/, "\\\\\\1")

  @doc "Categorias que têm algum sabor ativo, por nome (para o filtro do catálogo)."
  def list_categories_with_products do
    Repo.all(
      from c in Category,
        join: p in assoc(c, :products),
        where: p.active,
        distinct: true,
        order_by: c.name
    )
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
