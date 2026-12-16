defmodule DoceriaWeb.UserLive.ResetPassword do
  @moduledoc "Página do link de recuperação: cria a senha nova."
  use DoceriaWeb, :live_view

  alias Doceria.Accounts
  alias Doceria.Accounts.User

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <.cartao_conta id="nova-senha" title="Criar senha nova" icon="carinho">
        <:subtitle>Escolha uma senha com pelo menos {User.password_min()} caracteres.</:subtitle>

        <.form
          for={@form}
          id="new_password_form"
          phx-submit="reset_password"
          phx-change="validate"
          class="space-y-1"
        >
          <.input
            field={@form[:password]}
            type="password"
            label="Senha nova"
            autocomplete="new-password"
            minlength={User.password_min()}
            required
            phx-mounted={JS.focus()}
          />
          <.input
            field={@form[:password_confirmation]}
            type="password"
            label="Repita a senha nova"
            autocomplete="new-password"
            required
          />
          <.button id="new-password-submit" phx-disable-with="Salvando..." wide>
            Salvar senha
          </.button>
        </.form>
      </.cartao_conta>
    </Layouts.app>
    """
  end

  @impl true
  def mount(%{"token" => token}, _session, socket) do
    case Accounts.get_user_by_reset_password_token(token) do
      %User{} = user ->
        {:ok,
         socket
         |> assign(page_title: "Criar senha nova", user: user)
         |> assign_form(Accounts.change_user_password(user, %{}, hash_password: false)),
         temporary_assigns: [form: nil]}

      nil ->
        {:ok,
         socket
         |> put_flash(:error, "Esse link não vale mais. Peça um novo por aqui.")
         |> push_navigate(to: ~p"/users/reset-password")}
    end
  end

  @impl true
  def handle_event("reset_password", %{"user" => user_params}, socket) do
    case Accounts.reset_user_password(socket.assigns.user, user_params) do
      {:ok, {_user, expired_tokens}} ->
        DoceriaWeb.UserAuth.disconnect_sessions(expired_tokens)

        {:noreply,
         socket
         |> put_flash(:info, "Senha nova salva! Agora é só entrar com ela.")
         |> push_navigate(to: ~p"/users/log-in")}

      {:error, changeset} ->
        {:noreply, assign_form(socket, Map.put(changeset, :action, :insert))}
    end
  end

  def handle_event("validate", %{"user" => user_params}, socket) do
    changeset =
      Accounts.change_user_password(socket.assigns.user, user_params, hash_password: false)

    {:noreply, assign_form(socket, Map.put(changeset, :action, :validate))}
  end

  defp assign_form(socket, changeset), do: assign(socket, form: to_form(changeset, as: "user"))
end
