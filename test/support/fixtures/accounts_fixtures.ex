defmodule Doceria.AccountsFixtures do
  @moduledoc """
  Auxiliares de teste para criar usuários pelo contexto `Doceria.Accounts`.
  """

  import Ecto.Query

  alias Doceria.Accounts
  alias Doceria.Accounts.Scope

  def unique_user_email, do: "cliente#{System.unique_integer()}@example.com"
  def valid_user_password, do: "polvilho123"

  def valid_user_attributes(attrs \\ %{}) do
    Enum.into(attrs, %{
      name: "Maria da Silva",
      email: unique_user_email(),
      phone: "(61) 99999-0000",
      password: valid_user_password()
    })
  end

  @doc "Usuário cadastrado que ainda não confirmou o e-mail."
  def unconfirmed_user_fixture(attrs \\ %{}) do
    {:ok, user} =
      attrs
      |> valid_user_attributes()
      |> Accounts.register_user()

    user
  end

  @doc "Usuário cadastrado e com o e-mail confirmado."
  def user_fixture(attrs \\ %{}) do
    user = unconfirmed_user_fixture(attrs)

    token =
      extract_user_token(fn url ->
        Accounts.deliver_user_confirmation_instructions(user, url)
      end)

    {:ok, {user, _expired_tokens}} = Accounts.confirm_user(token)
    user
  end

  @doc "Administrador com o e-mail confirmado."
  def admin_fixture(attrs \\ %{}) do
    {:ok, admin} =
      attrs
      |> user_fixture()
      |> Accounts.User.role_changeset(%{role: :admin})
      |> Doceria.Repo.update()

    admin
  end

  def user_scope_fixture, do: user_scope_fixture(user_fixture())

  def user_scope_fixture(user), do: Scope.for_user(user)

  def extract_user_token(fun) do
    {:ok, captured_email} = fun.(&"[TOKEN]#{&1}[TOKEN]")
    [_, token | _] = String.split(captured_email.text_body, "[TOKEN]")
    token
  end

  def override_token_authenticated_at(token, authenticated_at) when is_binary(token) do
    Doceria.Repo.update_all(
      from(t in Accounts.UserToken, where: t.token == ^token),
      set: [authenticated_at: authenticated_at]
    )
  end

  def offset_user_token(token, amount_to_add, unit) do
    dt = DateTime.add(DateTime.utc_now(:second), amount_to_add, unit)

    Doceria.Repo.update_all(
      from(ut in Accounts.UserToken, where: ut.token == ^token),
      set: [inserted_at: dt, authenticated_at: dt]
    )
  end
end
