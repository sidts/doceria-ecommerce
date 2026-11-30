defmodule Doceria.Repo.Migrations.CreateCategoriesAndProducts do
  use Ecto.Migration

  def change do
    create table(:categories) do
      add :name, :string, null: false
      add :slug, :string, null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:categories, [:slug])

    create table(:products) do
      add :name, :string, null: false
      add :slug, :string, null: false
      add :description, :text
      add :price_cents, :integer, null: false
      add :stock, :integer, null: false, default: 0
      add :image_url, :string
      add :active, :boolean, null: false, default: true
      add :featured, :boolean, null: false, default: false
      add :category_id, references(:categories, on_delete: :restrict), null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:products, [:slug])
    create index(:products, [:category_id])
    create constraint(:products, :price_must_be_positive, check: "price_cents > 0")
    create constraint(:products, :stock_must_not_be_negative, check: "stock >= 0")
  end
end
