defmodule DoceriaWeb.Layouts do
  @moduledoc """
  Layouts da aplicação: o `root.html.heex` (esqueleto HTML) e o layout
  `app/1` com topo e rodapé da loja, no visual Sequilhos da Marília.
  """
  use DoceriaWeb, :html

  alias DoceriaWeb.StoreInfo

  # Embed all files in layouts/* within this module.
  # The default root.html.heex file contains the HTML
  # skeleton of your application, namely HTML headers
  # and other static content.
  embed_templates "layouts/*"

  @doc """
  Layout padrão das páginas da loja: header, conteúdo e footer.

      <Layouts.app flash={@flash}>
        <h1>Conteúdo</h1>
      </Layouts.app>

  Por padrão o conteúdo ocupa a largura toda, para seções como o hero da
  página inicial. Use `contained` para centralizar em uma coluna.
  """
  attr :flash, :map, required: true, doc: "the map of flash messages"

  attr :current_scope, :map,
    default: nil,
    doc: "the current [scope](https://phoenix.hexdocs.pm/scopes.html)"

  attr :contained, :boolean, default: false, doc: "centraliza o conteúdo com largura máxima"

  slot :inner_block, required: true

  def app(assigns) do
    ~H"""
    <div class="flex min-h-screen flex-col">
      <.site_header current_scope={@current_scope} />

      <main class={["flex-1", @contained && "mx-auto w-full max-w-6xl px-4 py-12 sm:px-6 lg:px-8"]}>
        {render_slot(@inner_block)}
      </main>

      <.site_footer
        account_href={account_href(@current_scope)}
        account_label={account_label(@current_scope)}
        logged_in={logged_in?(@current_scope)}
      />
    </div>

    <.flash_group flash={@flash} />
    """
  end

  @nav_links [
    {"Sabores", "/#sabores"},
    {"Como funciona", "/#como-funciona"},
    {"Sobre", "/#sobre"}
  ]

  attr :current_scope, :map, default: nil

  defp site_header(assigns) do
    assigns =
      assigns
      |> assign(:nav_links, @nav_links)
      |> assign(:account_href, account_href(assigns.current_scope))
      |> assign(:account_label, account_label(assigns.current_scope))

    ~H"""
    <header class="sticky top-0 z-40 border-b border-linha bg-nuvem/95 backdrop-blur">
      <div class="mx-auto flex h-18 max-w-6xl items-center justify-between gap-4 px-4 sm:h-20 sm:px-6 lg:px-8">
        <a href="/" class="shrink-0" aria-label="Sequilhos da Marília, início">
          <img
            src={~p"/images/marca/logo-principal.png"}
            alt="Sequilhos da Marília"
            width="1600"
            height="560"
            class="logo-claro h-auto w-[180px] sm:w-[220px]"
          />
          <span class="logo-escuro items-center gap-2.5">
            <img
              src={~p"/images/marca/favicon-192.png"}
              alt=""
              width="192"
              height="192"
              class="size-12 sm:size-14"
            />
            <span class="sm:hidden"><.assinatura size="p" /></span>
            <span class="hidden sm:block"><.assinatura /></span>
          </span>
        </a>

        <nav class="hidden lg:block" aria-label="Principal">
          <ul class="flex items-center gap-8">
            <li :for={{label, href} <- @nav_links}>
              <a href={href} class="font-bold text-tinta-suave transition hover:text-tinta">
                {label}
              </a>
            </li>
          </ul>
        </nav>

        <div class="flex items-center gap-4">
          <.status_etiqueta />
          <a
            href={@account_href}
            id="link-conta"
            class="hidden font-bold text-tinta-suave transition hover:text-tinta md:inline"
          >
            {@account_label}
          </a>
          <.link
            :if={logged_in?(@current_scope)}
            href={~p"/users/log-out"}
            method="delete"
            id="link-sair"
            class="hidden text-tinta-suave transition hover:text-tinta md:inline"
          >
            Sair
          </.link>
        </div>
      </div>
    </header>
    """
  end

  defp logged_in?(%{user: user}) when not is_nil(user), do: true
  defp logged_in?(_scope), do: false

  defp account_href(scope),
    do: if(logged_in?(scope), do: "/users/settings", else: "/users/log-in")

  defp account_label(scope), do: if(logged_in?(scope), do: "Minha conta", else: "Entrar")

  @doc "Etiqueta de disponibilidade, controlada por `config :doceria, :store`."
  attr :class, :any, default: nil

  def status_etiqueta(assigns) do
    ~H"""
    <.etiqueta :if={StoreInfo.get(:orders_open)} variant="aviso" class={@class}>
      <span class="sm:hidden">Abertas</span>
      <span class="hidden sm:inline">Encomendas abertas</span>
    </.etiqueta>
    <.etiqueta :if={!StoreInfo.get(:orders_open)} variant="aviso" class={@class}>
      Próxima fornada: {StoreInfo.get(:next_batch)}
    </.etiqueta>
    """
  end

  attr :account_href, :string, required: true
  attr :account_label, :string, required: true
  attr :logged_in, :boolean, default: false

  defp site_footer(assigns) do
    ~H"""
    <footer id="contato" class="bg-lilas-clarinho text-tinta">
      <div class="mx-auto grid max-w-6xl gap-10 px-4 py-12 sm:px-6 md:grid-cols-3 lg:px-8">
        <div class="space-y-3">
          <.assinatura />
          <p class="max-w-xs text-tinta-suave">{StoreInfo.get(:tagline)}.</p>
        </div>

        <div class="space-y-3">
          <h2 class="rotulo font-sans text-tinta-suave">Encomendas</h2>
          <ul class="space-y-2">
            <li>{StoreInfo.get(:order_deadline)}.</li>
            <li>
              Pagamento: {StoreInfo.payment_methods_text()}.
            </li>
            <li>Retirada ou entrega em {StoreInfo.get(:city)}.</li>
          </ul>
        </div>

        <div class="space-y-3">
          <h2 class="rotulo font-sans text-tinta-suave">Fale comigo</h2>
          <ul class="space-y-2">
            <li>
              <a href={StoreInfo.whatsapp_url()} class="font-bold underline-offset-4 hover:underline">
                WhatsApp {StoreInfo.get(:whatsapp)}
              </a>
            </li>
            <li>
              <a
                href={StoreInfo.instagram_url()}
                class="font-bold underline-offset-4 hover:underline"
              >
                Instagram @{StoreInfo.get(:instagram)}
              </a>
            </li>
            <li>
              <a
                href={"mailto:" <> StoreInfo.get(:email)}
                class="underline-offset-4 hover:underline"
              >
                {StoreInfo.get(:email)}
              </a>
            </li>
            <li class="md:hidden">
              <a href={@account_href} class="underline-offset-4 hover:underline">
                {@account_label}
              </a>
            </li>
            <li :if={@logged_in} class="md:hidden">
              <.link
                href={~p"/users/log-out"}
                method="delete"
                class="underline-offset-4 hover:underline"
              >
                Sair
              </.link>
            </li>
          </ul>
        </div>
      </div>

      <div class="border-t border-linha">
        <div class="legenda mx-auto flex max-w-6xl flex-col items-center justify-between gap-2 px-4 py-5 text-tinta-suave sm:flex-row sm:px-6 lg:px-8">
          <p>
            © {Date.utc_today().year} {StoreInfo.get(:name)}. Feito à mão em {StoreInfo.get(:city)}.
            <span class="block sm:inline">CNPJ {StoreInfo.get(:cnpj)}</span>
          </p>
          <a href="#" class="hover:text-tinta">Voltar ao topo ↑</a>
        </div>
      </div>
    </footer>
    """
  end

  @doc """
  Shows the flash group with standard titles and content.

  ## Examples

      <.flash_group flash={@flash} />
  """
  attr :flash, :map, required: true, doc: "the map of flash messages"
  attr :id, :string, default: "flash-group", doc: "the optional id of flash container"

  def flash_group(assigns) do
    ~H"""
    <div id={@id} aria-live="polite">
      <.flash kind={:info} flash={@flash} />
      <.flash kind={:error} flash={@flash} />

      <.flash
        id="client-error"
        kind={:error}
        title={gettext("Sem conexão com a internet")}
        phx-disconnected={
          show(".phx-client-error #client-error")
          |> JS.remove_attribute("hidden", to: ".phx-client-error #client-error")
        }
        phx-connected={hide("#client-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Tentando reconectar")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>

      <.flash
        id="server-error"
        kind={:error}
        title={gettext("Algo deu errado!")}
        phx-disconnected={
          show(".phx-server-error #server-error")
          |> JS.remove_attribute("hidden", to: ".phx-server-error #server-error")
        }
        phx-connected={hide("#server-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Tentando reconectar")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>
    </div>
    """
  end
end
