defmodule Doceria.Catalog.ProductVariant do
  @moduledoc """
  Tamanho do pote de um sabor (variante do produto): nome ("Pequeno",
  "Médio", "Grande"), peso em gramas, preço em centavos e estoque próprio.

  O peso muda por sabor (o Tradicional pequeno tem 60 g; os recheados, 80 g),
  por isso cada sabor tem os seus tamanhos.
  """
  use Ecto.Schema
  import Ecto.Changeset

  schema "product_variants" do
    field :name, :string
    field :weight_grams, :integer
    field :price_cents, :integer
    field :stock, :integer, default: 0
    field :active, :boolean, default: true
    field :position, :integer, default: 0

    belongs_to :product, Doceria.Catalog.Product

    timestamps(type: :utc_datetime)
  end

  def changeset(variant, attrs) do
    variant
    |> cast(attrs, [:name, :weight_grams, :price_cents, :stock, :active, :position])
    |> validate_required([:name, :weight_grams, :price_cents, :stock])
    |> validate_length(:name, max: 40)
    |> validate_number(:weight_grams, greater_than: 0)
    |> validate_number(:price_cents, greater_than: 0)
    |> validate_number(:stock, greater_than_or_equal_to: 0)
    |> unique_constraint([:product_id, :weight_grams],
      error_key: :weight_grams,
      message: "já existe um tamanho com esse peso"
    )
    |> check_constraint(:price_cents, name: :variant_price_must_be_positive)
    |> check_constraint(:stock, name: :variant_stock_must_not_be_negative)
    |> check_constraint(:weight_grams, name: :variant_weight_must_be_positive)
  end

  def in_stock?(%__MODULE__{stock: stock}), do: stock > 0

  @doc ~S|Rótulo do peso, como o manual pede: `"200 g"` (com espaço).|
  def weight_label(%__MODULE__{weight_grams: grams}), do: "#{grams} g"
end
