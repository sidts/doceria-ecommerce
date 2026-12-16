defmodule DoceriaWeb.UserSessionController do
  @moduledoc """
  Login por e-mail e senha, troca de senha (que renova a sessão) e logout.

  Os formulários de login e de senha são LiveViews que, ao enviar, fazem um
  POST normal para cá, porque só uma requisição HTTP consegue gravar o
  cookie de sessão.
  """
  use DoceriaWeb, :controller

  alias Doceria.Accounts
  alias DoceriaWeb.UserAuth

  def create(conn, %{"user" => user_params}) do
    %{"email" => email, "password" => password} = user_params

    case Accounts.get_user_by_email_and_password(email, password) do
      nil ->
        # Mensagem genérica para não revelar se o e-mail está cadastrado
        conn
        |> put_flash(:error, "E-mail ou senha incorretos.")
        |> put_flash(:email, String.slice(email, 0, 160))
        |> redirect(to: ~p"/users/log-in")

      user ->
        if Accounts.confirmed?(user) do
          conn
          |> put_flash(:info, "Que bom te ver de novo!")
          |> UserAuth.log_in_user(user, user_params)
        else
          Accounts.deliver_user_confirmation_instructions(user, &url(~p"/users/confirm/#{&1}"))

          conn
          |> put_flash(
            :error,
            "Falta confirmar seu e-mail. Mandei um link novo para #{user.email}."
          )
          |> put_flash(:email, user.email)
          |> redirect(to: ~p"/users/log-in")
        end
    end
  end

  def update_password(conn, %{"user" => user_params}) do
    user = conn.assigns.current_scope.user
    true = Accounts.sudo_mode?(user)
    {:ok, {user, expired_tokens}} = Accounts.update_user_password(user, user_params)

    # Derruba os LiveViews abertos com as sessões antigas
    UserAuth.disconnect_sessions(expired_tokens)

    conn
    |> put_session(:user_return_to, ~p"/users/settings")
    |> put_flash(:info, "Senha trocada.")
    |> UserAuth.log_in_user(user, user_params)
  end

  def delete(conn, _params) do
    conn
    |> put_flash(:info, "Você saiu da sua conta.")
    |> UserAuth.log_out_user()
  end
end
