defmodule Doceria.Repo.Migrations.CreateProductVariants do
  use Ecto.Migration

  # Cada sabor passa a ser vendido em tamanhos de pote (variantes), cada um
  # com peso, preço e estoque próprios. O preço e o estoque que estavam em
  # `products` viram o tamanho "Médio" (200 g), para nada se perder.
  def up do
    create table(:product_variants) do
      add :product_id, references(:products, on_delete: :delete_all), null: false
      add :name, :string, null: false
      add :weight_grams, :integer, null: false
      add :price_cents, :integer, null: false
      add :stock, :integer, null: false, default: 0
      add :active, :boolean, null: false, default: true
      add :position, :integer, null: false, default: 0

      timestamps(type: :utc_datetime)
    end

    create index(:product_variants, [:product_id])
    create unique_index(:product_variants, [:product_id, :weight_grams])

    create constraint(:product_variants, :variant_price_must_be_positive,
             check: "price_cents > 0"
           )

    create constraint(:product_variants, :variant_stock_must_not_be_negative, check: "stock >= 0")

    create constraint(:product_variants, :variant_weight_must_be_positive,
             check: "weight_grams > 0"
           )

    execute """
    INSERT INTO product_variants
      (product_id, name, weight_grams, price_cents, stock, active, position, inserted_at, updated_at)
    SELECT id, 'Médio', 200, price_cents, stock, true, 1, inserted_at, updated_at
    FROM products
    """

    drop constraint(:products, :price_must_be_positive)
    drop constraint(:products, :stock_must_not_be_negative)

    alter table(:products) do
      remove :price_cents
      remove :stock
    end
  end

  # Volta ao preço único: fica o preço e o estoque do tamanho do meio (ou do
  # primeiro) de cada produto.
  def down do
    alter table(:products) do
      add :price_cents, :integer
      add :stock, :integer, null: false, default: 0
    end

    execute """
    UPDATE products p
    SET price_cents = v.price_cents, stock = v.stock
    FROM (
      SELECT DISTINCT ON (product_id) product_id, price_cents, stock
      FROM product_variants
      ORDER BY product_id, (name = 'Médio') DESC, position
    ) v
    WHERE v.product_id = p.id
    """

    execute "UPDATE products SET price_cents = 1 WHERE price_cents IS NULL"

    alter table(:products) do
      modify :price_cents, :integer, null: false
    end

    create constraint(:products, :price_must_be_positive, check: "price_cents > 0")
    create constraint(:products, :stock_must_not_be_negative, check: "stock >= 0")

    drop table(:product_variants)
  end
end
