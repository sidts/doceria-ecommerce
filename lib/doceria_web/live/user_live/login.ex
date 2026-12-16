defmodule DoceriaWeb.UserLive.Login do
  @moduledoc """
  Login por e-mail e senha. Também serve para entrar de novo antes de mexer
  nos dados de acesso (modo "sudo").
  """
  use DoceriaWeb, :live_view

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <.cartao_conta id="login" title={if @current_scope, do: "Confirme que é você", else: "Entrar"}>
        <:subtitle>
          <%= if @current_scope do %>
            Por segurança, digite sua senha de novo para mexer nos dados de acesso.
          <% else %>
            Que bom te ver por aqui.
          <% end %>
        </:subtitle>

        <div
          :if={local_mail_adapter?()}
          id="aviso-caixa-local"
          class="legenda mb-5 rounded-m bg-azul-ceu p-3 text-tinta-suave"
        >
          Ambiente de desenvolvimento: os e-mails ficam em <.link
            href="/dev/mailbox"
            class="underline"
          >/dev/mailbox</.link>.
        </div>

        <.form
          for={@form}
          id="login_form"
          action={~p"/users/log-in"}
          phx-submit="submit"
          phx-trigger-action={@trigger_submit}
          class="space-y-1"
        >
          <.input
            readonly={!!@current_scope}
            field={@form[:email]}
            type="email"
            label="E-mail"
            autocomplete="username"
            spellcheck="false"
            required
            phx-mounted={!@current_scope && JS.focus()}
          />
          <.input
            field={@form[:password]}
            type="password"
            label="Senha"
            autocomplete="current-password"
            required
            phx-mounted={@current_scope && JS.focus()}
          />

          <div class="mb-4 flex flex-wrap items-center justify-between gap-3">
            <label class="flex cursor-pointer items-center gap-2">
              <input
                type="checkbox"
                name={@form[:remember_me].name}
                value="true"
                id="lembrar-de-mim"
                class="checkbox checkbox-sm"
              />
              <span>Lembrar de mim</span>
            </label>
            <.link navigate={~p"/users/reset-password"} id="link-esqueci-senha" class={link_class()}>
              Esqueci a senha
            </.link>
          </div>

          <.button id="login-submit" phx-disable-with="Entrando..." wide>
            Entrar
          </.button>
        </.form>

        <:footer :if={!@current_scope}>
          Ainda não tem conta?
          <.link navigate={~p"/users/register"} id="link-cadastro" class={link_class()}>
            Criar conta
          </.link>
        </:footer>
      </.cartao_conta>
    </Layouts.app>
    """
  end

  @impl true
  def mount(_params, _session, socket) do
    email =
      Phoenix.Flash.get(socket.assigns.flash, :email) ||
        get_in(socket.assigns, [:current_scope, Access.key(:user), Access.key(:email)])

    {:ok,
     socket
     |> assign(:page_title, "Entrar")
     |> assign(:form, to_form(%{"email" => email}, as: "user"))
     |> assign(:trigger_submit, false)}
  end

  @impl true
  def handle_event("submit", _params, socket) do
    {:noreply, assign(socket, :trigger_submit, true)}
  end

  defp local_mail_adapter? do
    Application.get_env(:doceria, Doceria.Mailer)[:adapter] == Swoosh.Adapters.Local
  end
end
