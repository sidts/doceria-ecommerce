defmodule Doceria.Accounts.User do
  @moduledoc """
  Usuário da loja: cliente (`:customer`) ou administrador (`:admin`).

  Os campos `hashed_password` e `confirmed_at` seguem o formato do
  `mix phx.gen.auth`, que será usado no cadastro e login.
  """
  use Ecto.Schema
  import Ecto.Changeset

  @roles [:customer, :admin]

  schema "users" do
    field :name, :string
    field :email, :string
    field :phone, :string
    field :hashed_password, :string, redact: true
    field :role, Ecto.Enum, values: @roles, default: :customer
    field :confirmed_at, :utc_datetime

    has_many :payment_methods, Doceria.Payments.PaymentMethod

    timestamps(type: :utc_datetime)
  end

  def roles, do: @roles

  @doc "Changeset dos dados de perfil (nome, e-mail e telefone)."
  def profile_changeset(user, attrs) do
    user
    |> cast(attrs, [:name, :email, :phone])
    |> validate_required([:name, :email])
    |> validate_length(:name, max: 120)
    |> validate_format(:email, ~r/^[^@,;\s]+@[^@,;\s]+$/, message: "deve ser um e-mail válido")
    |> validate_length(:email, max: 160)
    |> validate_format(:phone, ~r/^\+?[\d\s()-]{8,20}$/, message: "deve ser um telefone válido")
    |> unsafe_validate_unique(:email, Doceria.Repo)
    |> unique_constraint(:email)
  end

  @doc "Changeset restrito ao admin para alterar o papel do usuário."
  def role_changeset(user, attrs) do
    user
    |> cast(attrs, [:role])
    |> validate_required([:role])
    |> check_constraint(:role, name: :role_must_be_valid)
  end
end
