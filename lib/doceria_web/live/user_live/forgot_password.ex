defmodule DoceriaWeb.UserLive.ForgotPassword do
  @moduledoc "Pedido do link para criar uma senha nova."
  use DoceriaWeb, :live_view

  alias Doceria.Accounts

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <.cartao_conta id="esqueci-senha" title="Esqueci a senha" icon="carinho">
        <:subtitle>Me diga seu e-mail que eu mando um link para criar uma senha nova.</:subtitle>

        <.form for={@form} id="reset_password_form" phx-submit="send_email" class="space-y-1">
          <.input
            field={@form[:email]}
            type="email"
            label="E-mail"
            autocomplete="username"
            spellcheck="false"
            required
            phx-mounted={JS.focus()}
          />
          <.button id="reset-password-submit" phx-disable-with="Enviando..." wide>
            Enviar link
          </.button>
        </.form>

        <:footer>
          Lembrou?
          <.link navigate={~p"/users/log-in"} class={link_class()}>Entrar</.link>
        </:footer>
      </.cartao_conta>
    </Layouts.app>
    """
  end

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Esqueci a senha")
     |> assign(:form, to_form(%{}, as: "user"))}
  end

  @impl true
  def handle_event("send_email", %{"user" => %{"email" => email}}, socket) do
    if user = Accounts.get_user_by_email(String.trim(email)) do
      Accounts.deliver_user_reset_password_instructions(
        user,
        &url(~p"/users/reset-password/#{&1}")
      )
    end

    # Mesma resposta exista ou não a conta, para não revelar e-mails cadastrados
    {:noreply,
     socket
     |> put_flash(
       :info,
       "Se esse e-mail tiver conta aqui, o link chega em instantes. Confira também o spam."
     )
     |> push_navigate(to: ~p"/users/log-in")}
  end
end
