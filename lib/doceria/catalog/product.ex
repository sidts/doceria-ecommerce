defmodule Doceria.Catalog.Product do
  @moduledoc """
  Sabor à venda. Preço e estoque ficam nos tamanhos do pote
  (`Doceria.Catalog.ProductVariant`): cada sabor tem os seus.
  """
  use Ecto.Schema
  import Ecto.Changeset

  alias Doceria.Catalog.{ProductVariant, Slug}

  schema "products" do
    field :name, :string
    field :slug, :string
    field :description, :string
    field :image_url, :string
    field :active, :boolean, default: true
    field :featured, :boolean, default: false

    belongs_to :category, Doceria.Catalog.Category

    has_many :variants, ProductVariant,
      preload_order: [asc: :position, asc: :weight_grams],
      on_replace: :delete

    timestamps(type: :utc_datetime)
  end

  @doc """
  Changeset do sabor. Os tamanhos vêm em `:variants` (pelo menos um ao criar).
  """
  def changeset(product, attrs) do
    product
    |> cast(attrs, [:name, :slug, :description, :image_url, :active, :featured, :category_id])
    |> validate_required([:name, :category_id])
    |> validate_length(:name, max: 120)
    |> Slug.put_and_validate()
    |> cast_assoc(:variants,
      with: &ProductVariant.changeset/2,
      required: true,
      required_message: "cadastre pelo menos um tamanho"
    )
    |> unique_constraint(:slug)
    |> foreign_key_constraint(:category_id)
  end

  @doc "Tamanhos ativos, na ordem do cardápio. Espera `:variants` pré-carregado."
  def active_variants(%__MODULE__{variants: variants}) when is_list(variants) do
    Enum.filter(variants, & &1.active)
  end

  @doc "Diz se o sabor tem algum tamanho com estoque."
  def in_stock?(%__MODULE__{} = product) do
    product |> active_variants() |> Enum.any?(&ProductVariant.in_stock?/1)
  end

  @doc """
  Tamanho que já vem marcado no cartão: o do meio (o pote médio, o mais
  pedido). Se ele acabou, o primeiro que ainda tem estoque. Se todos
  acabaram, o do meio mesmo. `nil` se o sabor não tem tamanhos ativos.
  """
  def default_variant(%__MODULE__{} = product) do
    case active_variants(product) do
      [] ->
        nil

      variants ->
        middle = Enum.at(variants, div(length(variants) - 1, 2))

        cond do
          ProductVariant.in_stock?(middle) -> middle
          available = Enum.find(variants, &ProductVariant.in_stock?/1) -> available
          true -> middle
        end
    end
  end

  @doc """
  Tamanho escolhido pelo id (inteiro ou texto vindo do navegador), se for um
  tamanho ativo e com estoque do sabor; senão, o tamanho padrão.
  """
  def selected_variant(%__MODULE__{} = product, variant_id) do
    id = to_id(variant_id)

    Enum.find(active_variants(product), &(&1.id == id and ProductVariant.in_stock?(&1))) ||
      default_variant(product)
  end

  defp to_id(id) when is_integer(id), do: id

  defp to_id(id) when is_binary(id) do
    case Integer.parse(id) do
      {int, ""} -> int
      _ -> nil
    end
  end

  defp to_id(_), do: nil
end
