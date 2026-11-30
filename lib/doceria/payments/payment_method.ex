defmodule Doceria.Payments.PaymentMethod do
  @moduledoc """
  Cartão salvo do cliente.

  Guardamos apenas o token gerado pelo gateway e dados de exibição
  (bandeira, últimos 4 dígitos e validade). Número completo e CVV nunca
  passam pelo nosso banco.
  """
  use Ecto.Schema
  import Ecto.Changeset

  schema "payment_methods" do
    field :gateway_token, :string, redact: true
    field :brand, :string
    field :last4, :string
    field :exp_month, :integer
    field :exp_year, :integer
    field :default, :boolean, default: false

    belongs_to :user, Doceria.Accounts.User

    timestamps(type: :utc_datetime)
  end

  def changeset(payment_method, attrs) do
    payment_method
    |> cast(attrs, [:gateway_token, :brand, :last4, :exp_month, :exp_year, :default, :user_id])
    |> validate_required([:gateway_token, :brand, :last4, :exp_month, :exp_year, :user_id])
    |> validate_format(:last4, ~r/^\d{4}$/, message: "deve ter 4 dígitos")
    |> validate_number(:exp_month, greater_than_or_equal_to: 1, less_than_or_equal_to: 12)
    |> validate_number(:exp_year, greater_than_or_equal_to: 2000)
    |> unique_constraint(:gateway_token)
    |> unique_constraint(:default,
      name: :payment_methods_one_default_per_user,
      message: "já existe um cartão padrão"
    )
    |> foreign_key_constraint(:user_id)
  end

  @doc "Indica se o cartão está vencido na data informada."
  def expired?(%__MODULE__{exp_month: month, exp_year: year}, today \\ Date.utc_today()) do
    {year, month} < {today.year, today.month}
  end
end
