defmodule Doceria.Catalog.Category do
  @moduledoc """
  Categoria de produtos (ex.: brigadeiros, bolos).
  """
  use Ecto.Schema
  import Ecto.Changeset

  alias Doceria.Catalog.Slug

  schema "categories" do
    field :name, :string
    field :slug, :string

    has_many :products, Doceria.Catalog.Product

    timestamps(type: :utc_datetime)
  end

  def changeset(category, attrs) do
    category
    |> cast(attrs, [:name, :slug])
    |> validate_required([:name])
    |> validate_length(:name, max: 80)
    |> Slug.put_and_validate()
    |> unique_constraint(:slug)
  end
end
