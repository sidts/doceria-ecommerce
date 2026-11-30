defmodule Doceria.Repo.Migrations.CreatePaymentMethods do
  use Ecto.Migration

  def change do
    create table(:payment_methods) do
      add :user_id, references(:users, on_delete: :delete_all), null: false
      add :gateway_token, :string, null: false
      add :brand, :string, null: false
      add :last4, :string, size: 4, null: false
      add :exp_month, :integer, null: false
      add :exp_year, :integer, null: false
      add :default, :boolean, null: false, default: false

      timestamps(type: :utc_datetime)
    end

    create index(:payment_methods, [:user_id])
    create unique_index(:payment_methods, [:gateway_token])

    # No máximo um cartão padrão por usuário
    create unique_index(:payment_methods, [:user_id],
             where: "\"default\"",
             name: :payment_methods_one_default_per_user
           )
  end
end
