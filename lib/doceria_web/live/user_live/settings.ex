defmodule DoceriaWeb.UserLive.Settings do
  @moduledoc """
  Dados de acesso: troca de e-mail e de senha, e saída da conta.

  Exige ter entrado há pouco (modo "sudo"). A página Minha Conta completa,
  com dados de entrega e pedidos, vem na #9.
  """
  use DoceriaWeb, :live_view

  on_mount {DoceriaWeb.UserAuth, :require_sudo_mode}

  alias Doceria.Accounts
  alias Doceria.Accounts.User

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <section id="dados-de-acesso" class="mx-auto w-full max-w-xl space-y-6 px-4 py-10 sm:py-16">
        <header class="space-y-2 text-center">
          <p class="rotulo text-forno-suave">Minha conta</p>
          <h1 class="titulo-l">Oi, {first_name(@current_scope.user)}!</h1>
          <p class="text-forno-suave">Aqui você troca o e-mail e a senha da sua conta.</p>
        </header>

        <div class="rounded-l border border-linha bg-polvilho-alto p-6 shadow-cartao sm:p-8">
          <h2 class="titulo-s mb-4">E-mail</h2>
          <.form
            for={@email_form}
            id="email_form"
            phx-submit="update_email"
            phx-change="validate_email"
            class="space-y-1"
          >
            <.input
              field={@email_form[:email]}
              type="email"
              label="E-mail"
              autocomplete="username"
              spellcheck="false"
              required
            />
            <.button id="email-submit" variant="contorno" phx-disable-with="Enviando...">
              Trocar e-mail
            </.button>
          </.form>
        </div>

        <div class="rounded-l border border-linha bg-polvilho-alto p-6 shadow-cartao sm:p-8">
          <h2 class="titulo-s mb-4">Senha</h2>
          <.form
            for={@password_form}
            id="password_form"
            action={~p"/users/update-password"}
            method="post"
            phx-change="validate_password"
            phx-submit="update_password"
            phx-trigger-action={@trigger_submit}
            class="space-y-1"
          >
            <input
              name={@password_form[:email].name}
              type="hidden"
              id="hidden_user_email"
              autocomplete="username"
              value={@current_email}
            />
            <.input
              field={@password_form[:password]}
              type="password"
              label="Senha nova"
              autocomplete="new-password"
              minlength={User.password_min()}
              required
            />
            <.input
              field={@password_form[:password_confirmation]}
              type="password"
              label="Repita a senha nova"
              autocomplete="new-password"
            />
            <.button id="password-submit" variant="contorno" phx-disable-with="Salvando...">
              Salvar senha
            </.button>
          </.form>
        </div>

        <div class="text-center">
          <.button id="logout" href={~p"/users/log-out"} method="delete" variant="leve">
            Sair da conta
          </.button>
        </div>
      </section>
    </Layouts.app>
    """
  end

  @impl true
  def mount(%{"token" => token}, _session, socket) do
    socket =
      case Accounts.update_user_email(socket.assigns.current_scope.user, token) do
        {:ok, _user} ->
          put_flash(socket, :info, "E-mail trocado.")

        {:error, _} ->
          put_flash(socket, :error, "Esse link de troca de e-mail não vale mais.")
      end

    {:ok, push_navigate(socket, to: ~p"/users/settings")}
  end

  def mount(_params, _session, socket) do
    user = socket.assigns.current_scope.user
    email_changeset = Accounts.change_user_email(user, %{}, validate_unique: false)
    password_changeset = Accounts.change_user_password(user, %{}, hash_password: false)

    {:ok,
     socket
     |> assign(:page_title, "Dados de acesso")
     |> assign(:current_email, user.email)
     |> assign(:email_form, to_form(email_changeset))
     |> assign(:password_form, to_form(password_changeset))
     |> assign(:trigger_submit, false)}
  end

  @impl true
  def handle_event("validate_email", %{"user" => user_params}, socket) do
    email_form =
      socket.assigns.current_scope.user
      |> Accounts.change_user_email(user_params, validate_unique: false)
      |> Map.put(:action, :validate)
      |> to_form()

    {:noreply, assign(socket, email_form: email_form)}
  end

  def handle_event("update_email", %{"user" => user_params}, socket) do
    user = socket.assigns.current_scope.user
    true = Accounts.sudo_mode?(user)

    case Accounts.change_user_email(user, user_params) do
      %{valid?: true} = changeset ->
        Accounts.deliver_user_update_email_instructions(
          Ecto.Changeset.apply_action!(changeset, :insert),
          user.email,
          &url(~p"/users/settings/confirm-email/#{&1}")
        )

        {:noreply,
         put_flash(
           socket,
           :info,
           "Mandei um link para o novo e-mail. Abra para confirmar a troca."
         )}

      changeset ->
        {:noreply, assign(socket, :email_form, to_form(changeset, action: :insert))}
    end
  end

  def handle_event("validate_password", %{"user" => user_params}, socket) do
    password_form =
      socket.assigns.current_scope.user
      |> Accounts.change_user_password(user_params, hash_password: false)
      |> Map.put(:action, :validate)
      |> to_form()

    {:noreply, assign(socket, password_form: password_form)}
  end

  def handle_event("update_password", %{"user" => user_params}, socket) do
    user = socket.assigns.current_scope.user
    true = Accounts.sudo_mode?(user)

    case Accounts.change_user_password(user, user_params) do
      %{valid?: true} = changeset ->
        {:noreply, assign(socket, trigger_submit: true, password_form: to_form(changeset))}

      changeset ->
        {:noreply, assign(socket, password_form: to_form(changeset, action: :insert))}
    end
  end

  defp first_name(%User{name: name}) when is_binary(name) and name != "" do
    name |> String.split() |> List.first()
  end

  defp first_name(_user), do: "tudo bem"
end
