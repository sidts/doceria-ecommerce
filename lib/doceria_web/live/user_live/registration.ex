defmodule DoceriaWeb.UserLive.Registration do
  @moduledoc "Cadastro de cliente: nome, e-mail, telefone e senha."
  use DoceriaWeb, :live_view

  alias Doceria.Accounts
  alias Doceria.Accounts.User

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <.cartao_conta id="cadastro" title="Criar conta" icon="carinho">
        <:subtitle>Para encomendar e acompanhar seus pedidos.</:subtitle>

        <.form
          for={@form}
          id="registration_form"
          phx-submit="save"
          phx-change="validate"
          class="space-y-1"
        >
          <.input
            field={@form[:name]}
            type="text"
            label="Nome"
            autocomplete="name"
            required
            phx-mounted={JS.focus()}
          />
          <.input
            field={@form[:email]}
            type="email"
            label="E-mail"
            autocomplete="username"
            spellcheck="false"
            required
          />
          <.input
            field={@form[:phone]}
            type="tel"
            label="Telefone (WhatsApp)"
            autocomplete="tel"
            inputmode="tel"
            placeholder="(61) 99999-0000"
            required
          />
          <.input
            field={@form[:password]}
            type="password"
            label="Senha"
            autocomplete="new-password"
            minlength={User.password_min()}
            required
          />
          <p class="legenda -mt-1 mb-4 text-forno-suave">
            Pelo menos {User.password_min()} caracteres.
          </p>

          <.button id="registration-submit" phx-disable-with="Criando..." wide>
            Criar conta
          </.button>
        </.form>

        <:footer>
          Já tem conta?
          <.link navigate={~p"/users/log-in"} class={link_class()}>Entrar</.link>
        </:footer>
      </.cartao_conta>
    </Layouts.app>
    """
  end

  @impl true
  def mount(_params, _session, %{assigns: %{current_scope: %{user: user}}} = socket)
      when not is_nil(user) do
    {:ok, redirect(socket, to: DoceriaWeb.UserAuth.signed_in_path(socket))}
  end

  def mount(_params, _session, socket) do
    changeset = Accounts.change_user_registration(%User{}, %{}, live_opts())

    {:ok,
     socket
     |> assign(:page_title, "Criar conta")
     |> assign_form(changeset), temporary_assigns: [form: nil]}
  end

  @impl true
  def handle_event("save", %{"user" => user_params}, socket) do
    case Accounts.register_user(user_params) do
      {:ok, user} ->
        {:ok, _} =
          Accounts.deliver_user_confirmation_instructions(user, &url(~p"/users/confirm/#{&1}"))

        {:noreply,
         socket
         |> put_flash(
           :info,
           "Conta criada! Mandei um link para #{user.email}: abra para confirmar seu e-mail e depois é só entrar."
         )
         |> push_navigate(to: ~p"/users/log-in")}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign_form(socket, changeset)}
    end
  end

  def handle_event("validate", %{"user" => user_params}, socket) do
    changeset = Accounts.change_user_registration(%User{}, user_params, live_opts())
    {:noreply, assign_form(socket, Map.put(changeset, :action, :validate))}
  end

  # Na validação ao vivo não calcula hash nem consulta o banco
  defp live_opts, do: [hash_password: false, validate_unique: false]

  defp assign_form(socket, %Ecto.Changeset{} = changeset) do
    assign(socket, form: to_form(changeset, as: "user"))
  end
end
