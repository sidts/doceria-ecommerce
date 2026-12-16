defmodule Doceria.AccountsTest do
  use Doceria.DataCase, async: true

  import Doceria.AccountsFixtures

  alias Doceria.Accounts
  alias Doceria.Accounts.{User, UserToken}

  # Faz todos os tokens do usuário num contexto parecerem antigos
  defp age_tokens(user, context, days) do
    dt = DateTime.add(DateTime.utc_now(:second), -days, :day)

    Repo.update_all(
      from(t in UserToken, where: t.user_id == ^user.id and t.context == ^context),
      set: [inserted_at: dt]
    )
  end

  describe "get_user_by_email_and_password/2" do
    test "não retorna usuário com e-mail desconhecido" do
      refute Accounts.get_user_by_email_and_password("ninguem@example.com", "polvilho123")
    end

    test "não retorna usuário com senha errada" do
      user = user_fixture()
      refute Accounts.get_user_by_email_and_password(user.email, "senha-errada")
    end

    test "retorna o usuário com e-mail e senha certos, ignorando espaços no e-mail" do
      %{id: id} = user = user_fixture()

      assert %User{id: ^id} =
               Accounts.get_user_by_email_and_password(" #{user.email} ", valid_user_password())
    end
  end

  describe "register_user/1" do
    test "exige nome, e-mail, telefone e senha" do
      {:error, changeset} = Accounts.register_user(%{})

      assert %{
               name: ["can't be blank"],
               email: ["can't be blank"],
               phone: ["can't be blank"],
               password: ["can't be blank"]
             } = errors_on(changeset)
    end

    test "valida e-mail, telefone e tamanho da senha" do
      {:error, changeset} =
        Accounts.register_user(%{email: "sem arroba", phone: "abc", password: "curta"})

      assert "deve ser um e-mail válido" in errors_on(changeset).email
      assert "deve ser um telefone válido" in errors_on(changeset).phone
      assert "should be at least 8 character(s)" in errors_on(changeset).password
    end

    test "limita o tamanho de e-mail e senha" do
      too_long = String.duplicate("a", 200)
      {:error, changeset} = Accounts.register_user(%{email: too_long, password: too_long})

      assert "should be at most 160 character(s)" in errors_on(changeset).email
      assert "should be at most 72 character(s)" in errors_on(changeset).password
    end

    test "não aceita e-mail repetido, sem diferenciar maiúsculas" do
      %{email: email} = user_fixture()

      {:error, changeset} = Accounts.register_user(valid_user_attributes(email: email))
      assert "has already been taken" in errors_on(changeset).email

      {:error, changeset} =
        Accounts.register_user(valid_user_attributes(email: String.upcase(email)))

      assert "has already been taken" in errors_on(changeset).email
    end

    test "cadastra cliente com senha em hash e sem confirmação" do
      email = unique_user_email()
      {:ok, user} = Accounts.register_user(valid_user_attributes(email: email))

      assert user.email == email
      assert user.role == :customer
      assert is_binary(user.hashed_password)
      assert is_nil(user.confirmed_at)
      assert is_nil(user.password)
    end

    test "não deixa escolher o papel no cadastro" do
      {:ok, user} = Accounts.register_user(valid_user_attributes(role: "admin"))
      assert user.role == :customer
    end
  end

  describe "deliver_user_confirmation_instructions/2" do
    test "envia o token por e-mail e guarda só o hash" do
      user = unconfirmed_user_fixture()

      token =
        extract_user_token(fn url ->
          Accounts.deliver_user_confirmation_instructions(user, url)
        end)

      {:ok, token} = Base.url_decode64(token, padding: false)
      assert user_token = Repo.get_by(UserToken, token: :crypto.hash(:sha256, token))
      assert user_token.user_id == user.id
      assert user_token.sent_to == user.email
      assert user_token.context == "confirm"
    end

    test "não envia se a conta já está confirmada" do
      user = user_fixture()

      assert {:error, :already_confirmed} =
               Accounts.deliver_user_confirmation_instructions(user, & &1)
    end
  end

  describe "confirm_user/1" do
    setup do
      user = unconfirmed_user_fixture()

      token =
        extract_user_token(fn url ->
          Accounts.deliver_user_confirmation_instructions(user, url)
        end)

      %{user: user, token: token}
    end

    test "confirma a conta e apaga os tokens", %{user: user, token: token} do
      assert {:ok, {confirmed, _expired}} = Accounts.confirm_user(token)
      assert confirmed.confirmed_at
      assert Repo.get!(User, user.id).confirmed_at
      refute Repo.get_by(UserToken, user_id: user.id)
    end

    test "não confirma com token inválido", %{user: user} do
      assert Accounts.confirm_user("invalido") == :error
      refute Repo.get!(User, user.id).confirmed_at
    end

    test "não confirma com token vencido", %{user: user, token: token} do
      age_tokens(user, "confirm", 8)
      assert Accounts.confirm_user(token) == :error
      refute Repo.get!(User, user.id).confirmed_at
    end
  end

  describe "recuperação de senha" do
    setup do
      user = user_fixture()

      token =
        extract_user_token(fn url ->
          Accounts.deliver_user_reset_password_instructions(user, url)
        end)

      %{user: user, token: token}
    end

    test "get_user_by_reset_password_token/1 acha o usuário pelo token", %{
      user: %{id: id},
      token: token
    } do
      assert %User{id: ^id} = Accounts.get_user_by_reset_password_token(token)
    end

    test "get_user_by_reset_password_token/1 recusa token inválido ou vencido", %{
      user: user,
      token: token
    } do
      refute Accounts.get_user_by_reset_password_token("invalido")
      age_tokens(user, "reset_password", 2)
      refute Accounts.get_user_by_reset_password_token(token)
    end

    test "reset_user_password/2 valida a senha nova", %{user: user} do
      {:error, changeset} =
        Accounts.reset_user_password(user, %{password: "curta", password_confirmation: "outra"})

      assert %{password: ["should be at least 8 character(s)"]} = errors_on(changeset)
      assert %{password_confirmation: ["as senhas não conferem"]} = errors_on(changeset)
    end

    test "reset_user_password/2 troca a senha e encerra as sessões", %{user: user} do
      _ = Accounts.generate_user_session_token(user)

      {:ok, {_user, _expired}} =
        Accounts.reset_user_password(user, %{password: "senha nova 123"})

      assert Accounts.get_user_by_email_and_password(user.email, "senha nova 123")
      refute Repo.get_by(UserToken, user_id: user.id)
    end

    test "reset_user_password/2 confirma a conta de quem não tinha confirmado" do
      user = unconfirmed_user_fixture()
      {:ok, {user, _expired}} = Accounts.reset_user_password(user, %{password: "senha nova 123"})
      assert user.confirmed_at
    end
  end

  describe "create_or_promote_admin/1" do
    test "promove conta existente e confirma o e-mail" do
      user = unconfirmed_user_fixture()

      assert {:ok, :promoted, admin} =
               Accounts.create_or_promote_admin(%{email: " #{user.email} ", name: "Outro"})

      assert admin.id == user.id
      assert admin.role == :admin
      assert admin.confirmed_at
      assert admin.name == user.name
    end

    test "cria admin confirmado, com a senha informada" do
      email = unique_user_email()

      assert {:ok, :created, admin, "senha do admin"} =
               Accounts.create_or_promote_admin(%{
                 email: email,
                 name: "Marília",
                 password: "senha do admin"
               })

      assert admin.role == :admin
      assert admin.confirmed_at
      assert Accounts.get_user_by_email_and_password(email, "senha do admin")
    end

    test "gera uma senha quando nenhuma é informada" do
      email = unique_user_email()

      assert {:ok, :created, _admin, password} =
               Accounts.create_or_promote_admin(%{email: email, name: "Marília"})

      assert String.length(password) >= 16
      assert Accounts.get_user_by_email_and_password(email, password)
    end

    test "valida os dados do admin novo" do
      assert {:error, changeset} =
               Accounts.create_or_promote_admin(%{email: "sem arroba", name: ""})

      assert "deve ser um e-mail válido" in errors_on(changeset).email
      assert "can't be blank" in errors_on(changeset).name
    end
  end

  describe "sudo_mode?/2" do
    test "considera o horário do último login" do
      now = DateTime.utc_now()

      assert Accounts.sudo_mode?(%User{authenticated_at: DateTime.utc_now()})
      assert Accounts.sudo_mode?(%User{authenticated_at: DateTime.add(now, -19, :minute)})
      refute Accounts.sudo_mode?(%User{authenticated_at: DateTime.add(now, -21, :minute)})
      refute Accounts.sudo_mode?(%User{authenticated_at: DateTime.add(now, -11, :minute)}, -10)
      refute Accounts.sudo_mode?(%User{})
    end
  end

  describe "troca de e-mail" do
    setup do
      user = user_fixture()
      email = unique_user_email()

      token =
        extract_user_token(fn url ->
          Accounts.deliver_user_update_email_instructions(%{user | email: email}, user.email, url)
        end)

      %{user: user, token: token, email: email}
    end

    test "change_user_email/3 exige um e-mail diferente", %{user: user} do
      changeset = Accounts.change_user_email(user, %{email: user.email})
      assert %{email: ["é o mesmo e-mail de agora"]} = errors_on(changeset)
    end

    test "update_user_email/2 troca o e-mail com token válido", %{
      user: user,
      token: token,
      email: email
    } do
      assert {:ok, %{email: ^email}} = Accounts.update_user_email(user, token)
      assert Repo.get!(User, user.id).email == email
      refute Repo.get_by(UserToken, user_id: user.id)
    end

    test "update_user_email/2 recusa token inválido", %{user: user} do
      assert Accounts.update_user_email(user, "invalido") == {:error, :transaction_aborted}
      assert Repo.get!(User, user.id).email == user.email
    end
  end

  describe "update_user_password/2" do
    test "troca a senha e apaga todos os tokens" do
      user = user_fixture()
      _ = Accounts.generate_user_session_token(user)

      {:ok, {user, expired}} = Accounts.update_user_password(user, %{password: "outra senha 1"})

      assert [_ | _] = expired
      assert is_nil(user.password)
      assert Accounts.get_user_by_email_and_password(user.email, "outra senha 1")
      refute Repo.get_by(UserToken, user_id: user.id)
    end
  end

  describe "sessão" do
    setup do
      user = user_fixture()
      %{user: user, token: Accounts.generate_user_session_token(user)}
    end

    test "get_user_by_session_token/1 retorna o usuário", %{user: user, token: token} do
      assert {session_user, _inserted_at} = Accounts.get_user_by_session_token(token)
      assert session_user.id == user.id
      assert session_user.authenticated_at
    end

    test "get_user_by_session_token/1 recusa token inválido ou vencido", %{token: token} do
      refute Accounts.get_user_by_session_token("invalido")
      offset_user_token(token, -15, :day)
      refute Accounts.get_user_by_session_token(token)
    end

    test "delete_user_session_token/1 apaga o token", %{token: token} do
      assert Accounts.delete_user_session_token(token) == :ok
      refute Accounts.get_user_by_session_token(token)
    end
  end

  test "inspect/2 não mostra a senha" do
    refute inspect(%User{password: "123456"}) =~ "password: \"123456\""
  end
end
