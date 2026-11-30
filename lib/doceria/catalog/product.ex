defmodule Doceria.Catalog.Product do
  @moduledoc """
  Produto à venda. O preço é guardado em centavos para evitar erros de
  arredondamento.
  """
  use Ecto.Schema
  import Ecto.Changeset

  alias Doceria.Catalog.Slug

  schema "products" do
    field :name, :string
    field :slug, :string
    field :description, :string
    field :price_cents, :integer
    field :stock, :integer, default: 0
    field :image_url, :string
    field :active, :boolean, default: true
    field :featured, :boolean, default: false

    belongs_to :category, Doceria.Catalog.Category

    timestamps(type: :utc_datetime)
  end

  def changeset(product, attrs) do
    product
    |> cast(attrs, [
      :name,
      :slug,
      :description,
      :price_cents,
      :stock,
      :image_url,
      :active,
      :featured,
      :category_id
    ])
    |> validate_required([:name, :price_cents, :stock, :category_id])
    |> validate_length(:name, max: 120)
    |> validate_number(:price_cents, greater_than: 0)
    |> validate_number(:stock, greater_than_or_equal_to: 0)
    |> Slug.put_and_validate()
    |> unique_constraint(:slug)
    |> foreign_key_constraint(:category_id)
    |> check_constraint(:price_cents, name: :price_must_be_positive)
    |> check_constraint(:stock, name: :stock_must_not_be_negative)
  end

  def in_stock?(%__MODULE__{stock: stock}), do: stock > 0
end
