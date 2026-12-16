defmodule Doceria.Accounts.UserToken do
  @moduledoc """
  Tokens de sessão e dos links enviados por e-mail.

  Contextos:

    * `"session"` - sessão do navegador, válida por 14 dias.
    * `"confirm"` - link de confirmação de conta, válido por 7 dias.
    * `"reset_password"` - link de recuperação de senha, válido por 1 dia.
    * `"change:<e-mail atual>"` - link de troca de e-mail, válido por 7 dias.

  Os tokens enviados por e-mail ficam guardados só como hash: quem tiver
  acesso de leitura ao banco não consegue usá-los.
  """
  use Ecto.Schema
  import Ecto.Query
  alias Doceria.Accounts.UserToken

  @hash_algorithm :sha256
  @rand_size 32

  # O link de recuperação de senha dá acesso à conta: validade curta.
  @reset_password_validity_in_days 1
  @confirm_validity_in_days 7
  @change_email_validity_in_days 7
  @session_validity_in_days 14

  schema "users_tokens" do
    field :token, :binary
    field :context, :string
    field :sent_to, :string
    field :authenticated_at, :utc_datetime
    belongs_to :user, Doceria.Accounts.User

    timestamps(type: :utc_datetime, updated_at: false)
  end

  @doc """
  Gera um token de sessão, guardado assinado no cookie de sessão.

  Fica também no banco para que cada sessão possa ser encerrada (ao sair,
  trocar a senha ou confirmar a conta).
  """
  def build_session_token(user) do
    token = :crypto.strong_rand_bytes(@rand_size)
    dt = user.authenticated_at || DateTime.utc_now(:second)
    {token, %UserToken{token: token, context: "session", user_id: user.id, authenticated_at: dt}}
  end

  @doc """
  Consulta do usuário dono do token de sessão, se o token ainda vale.

  Retorna `{user, token_inserted_at}`.
  """
  def verify_session_token_query(token) do
    query =
      from token in by_token_and_context_query(token, "session"),
        join: user in assoc(token, :user),
        where: token.inserted_at > ago(@session_validity_in_days, "day"),
        select: {%{user | authenticated_at: token.authenticated_at}, token.inserted_at}

    {:ok, query}
  end

  @doc """
  Gera um token para mandar por e-mail. Vai para a pessoa o token puro;
  no banco fica só o hash, junto com o e-mail para onde foi enviado (se o
  e-mail da conta mudar, o link antigo deixa de valer).
  """
  def build_email_token(user, context) do
    token = :crypto.strong_rand_bytes(@rand_size)
    hashed_token = :crypto.hash(@hash_algorithm, token)

    {Base.url_encode64(token, padding: false),
     %UserToken{
       token: hashed_token,
       context: context,
       sent_to: user.email,
       user_id: user.id
     }}
  end

  @doc """
  Consulta do usuário dono de um token de e-mail (`"confirm"` ou
  `"reset_password"`), se o token ainda vale e foi enviado para o e-mail
  atual da conta.
  """
  def verify_email_token_query(token, context) when context in ["confirm", "reset_password"] do
    case Base.url_decode64(token, padding: false) do
      {:ok, decoded_token} ->
        hashed_token = :crypto.hash(@hash_algorithm, decoded_token)
        days = days_for_context(context)

        query =
          from token in by_token_and_context_query(hashed_token, context),
            join: user in assoc(token, :user),
            where: token.inserted_at > ago(^days, "day") and token.sent_to == user.email,
            select: user

        {:ok, query}

      :error ->
        :error
    end
  end

  defp days_for_context("confirm"), do: @confirm_validity_in_days
  defp days_for_context("reset_password"), do: @reset_password_validity_in_days

  @doc """
  Consulta do token de troca de e-mail. O contexto é sempre
  `"change:<e-mail atual>"`.
  """
  def verify_change_email_token_query(token, "change:" <> _ = context) do
    case Base.url_decode64(token, padding: false) do
      {:ok, decoded_token} ->
        hashed_token = :crypto.hash(@hash_algorithm, decoded_token)

        query =
          from token in by_token_and_context_query(hashed_token, context),
            where: token.inserted_at > ago(@change_email_validity_in_days, "day")

        {:ok, query}

      :error ->
        :error
    end
  end

  defp by_token_and_context_query(token, context) do
    from UserToken, where: [token: ^token, context: ^context]
  end
end
