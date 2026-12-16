defmodule DoceriaWeb.UserLive.Confirmation do
  @moduledoc """
  Página do link de confirmação de e-mail. A confirmação só acontece no
  clique do botão, para que um antivírus que abra o link sozinho não
  confirme a conta no lugar da pessoa.
  """
  use DoceriaWeb, :live_view

  alias Doceria.Accounts

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <.cartao_conta id="confirmacao" title="Confirmar e-mail" icon="carinho">
        <:subtitle>Falta só um clique para ativar sua conta.</:subtitle>

        <.form for={@form} id="confirmation_form" phx-submit="confirm">
          <input type="hidden" name={@form[:token].name} value={@form[:token].value} />
          <.button id="confirmation-submit" phx-disable-with="Confirmando..." wide>
            Confirmar meu e-mail
          </.button>
        </.form>
      </.cartao_conta>
    </Layouts.app>
    """
  end

  @impl true
  def mount(%{"token" => token}, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Confirmar e-mail")
     |> assign(:form, to_form(%{"token" => token}, as: "user")),
     temporary_assigns: [form: nil]}
  end

  @impl true
  def handle_event("confirm", %{"user" => %{"token" => token}}, socket) do
    case Accounts.confirm_user(token) do
      {:ok, {_user, expired_tokens}} ->
        DoceriaWeb.UserAuth.disconnect_sessions(expired_tokens)

        {:noreply,
         socket
         |> put_flash(:info, "E-mail confirmado! Agora é só entrar.")
         |> redirect(to: ~p"/users/log-in")}

      :error ->
        {:noreply,
         socket
         |> put_flash(
           :error,
           "Esse link não vale mais. Tente entrar: se a conta não estiver confirmada, mando um link novo."
         )
         |> redirect(to: ~p"/users/log-in")}
    end
  end
end
