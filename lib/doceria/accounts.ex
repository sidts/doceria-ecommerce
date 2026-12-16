defmodule Doceria.Accounts do
  @moduledoc """
  Contexto de usuários da loja: cadastro, login, confirmação de e-mail,
  recuperação de senha e dados de acesso.
  """

  import Ecto.Query, warn: false
  alias Doceria.Repo

  alias Doceria.Accounts.{User, UserNotifier, UserToken}

  ## Consultas

  def get_user!(id), do: Repo.get!(User, id)

  def get_user_by_email(email) when is_binary(email), do: Repo.get_by(User, email: email)

  @doc """
  Busca o usuário pelo e-mail e senha. Retorna `nil` se não bater.
  """
  def get_user_by_email_and_password(email, password)
      when is_binary(email) and is_binary(password) do
    user = Repo.get_by(User, email: String.trim(email))
    if User.valid_password?(user, password), do: user
  end

  def admin?(%User{role: role}), do: role == :admin

  @doc "Diz se a pessoa já confirmou o e-mail."
  def confirmed?(%User{confirmed_at: confirmed_at}), do: not is_nil(confirmed_at)

  ## Administradores

  @doc """
  Garante um administrador com o e-mail dado.

    * Se já existe conta com o e-mail, ela vira admin (e fica confirmada).
    * Se não existe, cria a conta de admin. Sem `:password`, gera uma senha
      aleatória, que volta no resultado para ser repassada à pessoa.

  Retorna `{:ok, :promoted, user}`, `{:ok, :created, user, senha}` ou
  `{:error, changeset}`.
  """
  def create_or_promote_admin(%{email: email} = attrs) when is_binary(email) do
    case get_user_by_email(String.trim(email)) do
      %User{} = user -> promote_to_admin(user)
      nil -> create_admin(attrs)
    end
  end

  defp promote_to_admin(user) do
    user
    |> User.role_changeset(%{role: :admin})
    |> confirm_if_needed()
    |> Repo.update()
    |> case do
      {:ok, user} -> {:ok, :promoted, user}
      error -> error
    end
  end

  defp create_admin(attrs) do
    password = Map.get(attrs, :password) || generate_password()

    %User{}
    |> User.admin_changeset(Map.put(attrs, :password, password))
    |> Repo.insert()
    |> case do
      {:ok, user} -> {:ok, :created, user, password}
      error -> error
    end
  end

  # 16 caracteres fáceis de digitar (sem padding nem símbolos ambíguos)
  defp generate_password do
    :crypto.strong_rand_bytes(12) |> Base.url_encode64(padding: false)
  end

  ## Cadastro

  @doc """
  Cadastra um cliente. A conta nasce sem confirmação: mande o link com
  `deliver_user_confirmation_instructions/2`.
  """
  def register_user(attrs) do
    %User{}
    |> User.registration_changeset(attrs)
    |> Repo.insert()
  end

  @doc "Changeset do cadastro, para o formulário."
  def change_user_registration(%User{} = user, attrs \\ %{}, opts \\ []) do
    User.registration_changeset(user, attrs, opts)
  end

  ## Confirmação de e-mail

  @doc """
  Envia o link de confirmação. Não faz nada se a conta já estiver
  confirmada.

      deliver_user_confirmation_instructions(user, &url(~p"/users/confirm/\#{&1}"))
  """
  def deliver_user_confirmation_instructions(%User{} = user, confirmation_url_fun)
      when is_function(confirmation_url_fun, 1) do
    if confirmed?(user) do
      {:error, :already_confirmed}
    else
      {encoded_token, user_token} = UserToken.build_email_token(user, "confirm")
      Repo.insert!(user_token)
      UserNotifier.deliver_confirmation_instructions(user, confirmation_url_fun.(encoded_token))
    end
  end

  @doc """
  Confirma a conta pelo token do link.

  Encerra as sessões que existirem e apaga os links de confirmação
  pendentes. Retorna `{:ok, {user, tokens_expirados}}` ou `:error`.
  """
  def confirm_user(token) do
    with {:ok, query} <- UserToken.verify_email_token_query(token, "confirm"),
         %User{} = user <- Repo.one(query),
         {:ok, result} <- user |> User.confirm_changeset() |> update_user_and_delete_all_tokens() do
      {:ok, result}
    else
      _ -> :error
    end
  end

  ## Recuperação de senha

  @doc """
  Envia o link para criar uma senha nova.

      deliver_user_reset_password_instructions(user, &url(~p"/users/reset-password/\#{&1}"))
  """
  def deliver_user_reset_password_instructions(%User{} = user, reset_password_url_fun)
      when is_function(reset_password_url_fun, 1) do
    {encoded_token, user_token} = UserToken.build_email_token(user, "reset_password")
    Repo.insert!(user_token)
    UserNotifier.deliver_reset_password_instructions(user, reset_password_url_fun.(encoded_token))
  end

  @doc "Busca o usuário pelo token do link de recuperação. Retorna `nil` se não valer."
  def get_user_by_reset_password_token(token) do
    with {:ok, query} <- UserToken.verify_email_token_query(token, "reset_password"),
         %User{} = user <- Repo.one(query) do
      user
    else
      _ -> nil
    end
  end

  @doc """
  Grava a senha nova pedida pelo link de recuperação.

  Quem abriu o link provou que tem acesso ao e-mail, então a conta também
  fica confirmada. Todas as sessões e links pendentes são encerrados.
  """
  def reset_user_password(%User{} = user, attrs) do
    user
    |> User.password_changeset(attrs)
    |> confirm_if_needed()
    |> update_user_and_delete_all_tokens()
  end

  defp confirm_if_needed(%Ecto.Changeset{data: %User{confirmed_at: nil}} = changeset) do
    Ecto.Changeset.put_change(changeset, :confirmed_at, DateTime.utc_now(:second))
  end

  defp confirm_if_needed(changeset), do: changeset

  ## Dados de acesso

  @doc """
  Diz se a pessoa entrou há pouco tempo (modo "sudo"), condição para trocar
  e-mail e senha. O limite padrão é de 20 minutos.
  """
  def sudo_mode?(user, minutes \\ -20)

  def sudo_mode?(%User{authenticated_at: ts}, minutes) when is_struct(ts, DateTime) do
    DateTime.after?(ts, DateTime.utc_now() |> DateTime.add(minutes, :minute))
  end

  def sudo_mode?(_user, _minutes), do: false

  @doc "Changeset para trocar o e-mail."
  def change_user_email(user, attrs \\ %{}, opts \\ []) do
    User.email_changeset(user, attrs, opts)
  end

  @doc """
  Troca o e-mail usando o token do link enviado ao novo endereço.
  """
  def update_user_email(user, token) do
    context = "change:#{user.email}"

    Repo.transact(fn ->
      with {:ok, query} <- UserToken.verify_change_email_token_query(token, context),
           %UserToken{sent_to: email} <- Repo.one(query),
           {:ok, user} <- Repo.update(User.email_changeset(user, %{email: email})),
           {_count, _result} <-
             Repo.delete_all(from(UserToken, where: [user_id: ^user.id, context: ^context])) do
        {:ok, user}
      else
        _ -> {:error, :transaction_aborted}
      end
    end)
  end

  @doc """
  Envia o link de confirmação para o novo e-mail.

      deliver_user_update_email_instructions(user, current_email, &url(~p"/users/settings/confirm-email/\#{&1}"))
  """
  def deliver_user_update_email_instructions(%User{} = user, current_email, update_email_url_fun)
      when is_function(update_email_url_fun, 1) do
    {encoded_token, user_token} = UserToken.build_email_token(user, "change:#{current_email}")

    Repo.insert!(user_token)
    UserNotifier.deliver_update_email_instructions(user, update_email_url_fun.(encoded_token))
  end

  @doc "Changeset para trocar a senha."
  def change_user_password(user, attrs \\ %{}, opts \\ []) do
    User.password_changeset(user, attrs, opts)
  end

  @doc """
  Troca a senha e encerra todas as sessões.

  Retorna `{:ok, {user, tokens_expirados}}`.
  """
  def update_user_password(user, attrs) do
    user
    |> User.password_changeset(attrs)
    |> update_user_and_delete_all_tokens()
  end

  ## Sessão

  @doc "Gera um token de sessão."
  def generate_user_session_token(user) do
    {token, user_token} = UserToken.build_session_token(user)
    Repo.insert!(user_token)
    token
  end

  @doc """
  Busca o usuário pelo token de sessão assinado.

  Retorna `{user, token_inserted_at}` ou `nil`.
  """
  def get_user_by_session_token(token) do
    {:ok, query} = UserToken.verify_session_token_query(token)
    Repo.one(query)
  end

  @doc "Apaga o token de sessão (ao sair)."
  def delete_user_session_token(token) do
    Repo.delete_all(from(UserToken, where: [token: ^token, context: "session"]))
    :ok
  end

  ## Auxiliar de tokens

  defp update_user_and_delete_all_tokens(changeset) do
    Repo.transact(fn ->
      with {:ok, user} <- Repo.update(changeset) do
        tokens_to_expire = Repo.all_by(UserToken, user_id: user.id)

        Repo.delete_all(from(t in UserToken, where: t.id in ^Enum.map(tokens_to_expire, & &1.id)))

        {:ok, {user, tokens_to_expire}}
      end
    end)
  end
end
