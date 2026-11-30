defmodule Doceria.Repo.Migrations.CreateUsers do
  use Ecto.Migration

  def change do
    execute "CREATE EXTENSION IF NOT EXISTS citext", ""

    create table(:users) do
      add :name, :string, null: false
      add :email, :citext, null: false
      add :phone, :string
      add :hashed_password, :string
      add :role, :string, null: false, default: "customer"
      add :confirmed_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    create unique_index(:users, [:email])
    create constraint(:users, :role_must_be_valid, check: "role IN ('customer', 'admin')")
  end
end
