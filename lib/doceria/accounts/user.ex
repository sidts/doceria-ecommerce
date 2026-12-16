defmodule Doceria.Accounts.User do
  @moduledoc """
  Usuário da loja: cliente (`:customer`) ou administrador (`:admin`).

  A autenticação segue o `mix phx.gen.auth`, adaptado para cadastro com
  senha: a pessoa se cadastra com nome, e-mail, telefone e senha, confirma
  o e-mail por um link e só então consegue entrar.
  """
  use Ecto.Schema
  import Ecto.Changeset

  @roles [:customer, :admin]

  @password_min 8
  @password_max 72

  schema "users" do
    field :name, :string
    field :email, :string
    field :phone, :string
    field :password, :string, virtual: true, redact: true
    field :hashed_password, :string, redact: true
    field :role, Ecto.Enum, values: @roles, default: :customer
    field :confirmed_at, :utc_datetime
    field :authenticated_at, :utc_datetime, virtual: true

    has_many :payment_methods, Doceria.Payments.PaymentMethod

    timestamps(type: :utc_datetime)
  end

  def roles, do: @roles

  def password_min, do: @password_min

  @doc """
  Changeset do cadastro: nome, e-mail, telefone e senha.

  ## Opções

    * `:hash_password` - gera o hash da senha (padrão `true`). Use `false`
      na validação ao vivo do formulário, para não calcular o hash a cada tecla.
    * `:validate_unique` - checa se o e-mail já existe (padrão `true`). Use
      `false` na validação ao vivo, para não consultar o banco a cada tecla.
  """
  def registration_changeset(user, attrs, opts \\ []) do
    user
    |> cast(attrs, [:name, :email, :phone, :password])
    |> validate_required([:name, :phone])
    |> validate_name()
    |> validate_phone()
    |> validate_email(opts)
    |> validate_password(opts)
  end

  @doc "Changeset dos dados de perfil (nome, e-mail e telefone)."
  def profile_changeset(user, attrs) do
    user
    |> cast(attrs, [:name, :email, :phone])
    |> validate_required([:name])
    |> validate_name()
    |> validate_phone()
    |> validate_email(validate_changed: false)
  end

  @doc """
  Changeset para trocar o e-mail. Exige que o e-mail mude.

  Aceita a opção `:validate_unique`, como em `registration_changeset/3`.
  """
  def email_changeset(user, attrs, opts \\ []) do
    user
    |> cast(attrs, [:email])
    |> validate_email(opts)
  end

  @doc """
  Changeset para trocar a senha (com confirmação).

  Aceita a opção `:hash_password`, como em `registration_changeset/3`.
  """
  def password_changeset(user, attrs, opts \\ []) do
    user
    |> cast(attrs, [:password])
    |> validate_confirmation(:password, message: "as senhas não conferem")
    |> validate_password(opts)
  end

  @doc "Confirma a conta, preenchendo `confirmed_at`."
  def confirm_changeset(user) do
    change(user, confirmed_at: DateTime.utc_now(:second))
  end

  @doc """
  Changeset de um administrador novo, criado pela task `mix doceria.criar_admin`
  (ou `Doceria.Release.create_admin/2`). Telefone é opcional e a conta já
  nasce confirmada, porque quem cria é quem administra o servidor.
  """
  def admin_changeset(user, attrs) do
    user
    |> cast(attrs, [:name, :email, :password])
    |> validate_required([:name])
    |> validate_name()
    |> validate_email([])
    |> validate_password([])
    |> put_change(:role, :admin)
    |> put_change(:confirmed_at, DateTime.utc_now(:second))
  end

  @doc "Changeset restrito ao admin para alterar o papel do usuário."
  def role_changeset(user, attrs) do
    user
    |> cast(attrs, [:role])
    |> validate_required([:role])
    |> check_constraint(:role, name: :role_must_be_valid)
  end

  @doc """
  Confere a senha.

  Sem usuário ou sem senha cadastrada, chama `Bcrypt.no_user_verify/0` para
  a resposta levar o mesmo tempo e não revelar se o e-mail existe.
  """
  def valid_password?(%__MODULE__{hashed_password: hashed_password}, password)
      when is_binary(hashed_password) and byte_size(password) > 0 do
    Bcrypt.verify_pass(password, hashed_password)
  end

  def valid_password?(_, _) do
    Bcrypt.no_user_verify()
    false
  end

  defp validate_name(changeset) do
    changeset
    |> update_change(:name, &String.trim/1)
    |> validate_length(:name, max: 120)
  end

  defp validate_phone(changeset) do
    validate_format(changeset, :phone, ~r/^\+?[\d\s()-]{8,20}$/,
      message: "deve ser um telefone válido"
    )
  end

  defp validate_email(changeset, opts) do
    changeset =
      changeset
      |> update_change(:email, &String.trim/1)
      |> validate_required([:email])
      |> validate_format(:email, ~r/^[^@,;\s]+@[^@,;\s]+$/, message: "deve ser um e-mail válido")
      |> validate_length(:email, max: 160)

    cond do
      not Keyword.get(opts, :validate_unique, true) ->
        changeset

      Keyword.get(opts, :validate_changed, true) ->
        changeset |> validate_unique_email() |> validate_email_changed()

      true ->
        validate_unique_email(changeset)
    end
  end

  defp validate_unique_email(changeset) do
    changeset
    |> unsafe_validate_unique(:email, Doceria.Repo)
    |> unique_constraint(:email)
  end

  defp validate_email_changed(changeset) do
    if get_field(changeset, :email) && get_change(changeset, :email) == nil do
      add_error(changeset, :email, "é o mesmo e-mail de agora")
    else
      changeset
    end
  end

  defp validate_password(changeset, opts) do
    changeset
    |> validate_required([:password])
    |> validate_length(:password, min: @password_min, max: @password_max)
    |> maybe_hash_password(opts)
  end

  defp maybe_hash_password(changeset, opts) do
    hash_password? = Keyword.get(opts, :hash_password, true)
    password = get_change(changeset, :password)

    if hash_password? && password && changeset.valid? do
      changeset
      # O Bcrypt só considera os primeiros 72 bytes da senha
      |> validate_length(:password, max: @password_max, count: :bytes)
      |> put_change(:hashed_password, Bcrypt.hash_pwd_salt(password))
      |> delete_change(:password)
    else
      changeset
    end
  end
end
