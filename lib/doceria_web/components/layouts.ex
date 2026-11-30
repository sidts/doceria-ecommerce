defmodule DoceriaWeb.Layouts do
  @moduledoc """
  Layouts da aplicação: o `root.html.heex` (esqueleto HTML) e o layout
  `app/1` com header e footer da loja.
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

      <.site_footer />
    </div>

    <.flash_group flash={@flash} />
    """
  end

  @nav_links [
    {"Início", "/"},
    {"Doces", "/#destaques"},
    {"Sobre", "/#sobre"},
    {"Contato", "#contato"}
  ]

  attr :current_scope, :map, default: nil

  defp site_header(assigns) do
    logged_in? = logged_in?(assigns.current_scope)

    assigns =
      assigns
      |> assign(:nav_links, @nav_links)
      |> assign(:account_href, if(logged_in?, do: "/users/settings", else: "/users/log-in"))
      |> assign(:account_label, if(logged_in?, do: "Minha conta", else: "Entrar"))

    ~H"""
    <header class="sticky top-0 z-40 border-b border-base-300 bg-base-100/90 backdrop-blur">
      <div class="mx-auto flex h-16 max-w-6xl items-center justify-between px-4 sm:h-20 sm:px-6 lg:px-8">
        <div class="flex flex-1 items-center">
          <button
            type="button"
            class="btn btn-ghost btn-square md:hidden"
            aria-label="Abrir menu"
            aria-controls="mobile-menu"
            phx-click={JS.toggle(to: "#mobile-menu") |> JS.toggle_class("hidden", to: ".menu-icon")}
          >
            <.icon name="hero-bars-3" class="menu-icon size-6" />
            <.icon name="hero-x-mark" class="menu-icon hidden size-6" />
          </button>

          <nav class="hidden md:block" aria-label="Principal">
            <ul class="flex items-center gap-6">
              <li :for={{label, href} <- @nav_links}>
                <a href={href} class="eyebrow text-base-content/70 transition hover:text-base-content">
                  {label}
                </a>
              </li>
            </ul>
          </nav>
        </div>

        <a href="/" class="flex items-center gap-2" aria-label="Doceria, página inicial">
          <img src={~p"/images/logo.svg"} alt="" class="size-9 sm:size-10" />
          <span class="font-display text-2xl sm:text-3xl">{StoreInfo.get(:name)}</span>
        </a>

        <div class="flex flex-1 items-center justify-end gap-1 sm:gap-3">
          <a
            href={@account_href}
            class="eyebrow hidden text-base-content/70 transition hover:text-base-content sm:inline"
          >
            {@account_label}
          </a>
          <a href="/carrinho" class="btn btn-ghost btn-circle" aria-label="Carrinho, 0 itens">
            <div class="indicator">
              <.icon name="hero-shopping-bag" class="size-6" />
              <span class="badge badge-primary badge-xs indicator-item">0</span>
            </div>
          </a>
        </div>
      </div>

      <nav id="mobile-menu" class="hidden border-t border-base-300 md:hidden" aria-label="Menu">
        <ul class="flex flex-col px-4 py-2">
          <li :for={{label, href} <- @nav_links}>
            <a href={href} class="eyebrow block py-3">{label}</a>
          </li>
          <li>
            <a href={@account_href} class="eyebrow block py-3">{@account_label}</a>
          </li>
        </ul>
      </nav>
    </header>
    """
  end

  defp logged_in?(%{user: user}) when not is_nil(user), do: true
  defp logged_in?(_scope), do: false

  defp site_footer(assigns) do
    ~H"""
    <footer id="contato" class="bg-neutral text-neutral-content">
      <div class="mx-auto grid max-w-6xl gap-10 px-4 py-14 sm:px-6 md:grid-cols-4 lg:px-8">
        <div class="space-y-3 md:col-span-2">
          <div class="flex items-center gap-2">
            <img src={~p"/images/logo.svg"} alt="" class="size-9" />
            <span class="font-display text-2xl">{StoreInfo.get(:name)}</span>
          </div>
          <p class="max-w-xs text-sm text-neutral-content/70">{StoreInfo.get(:tagline)}.</p>
          <div class="flex gap-2 pt-2">
            <a
              href={StoreInfo.instagram_url()}
              class="btn btn-circle btn-sm btn-ghost border-neutral-content/30"
              aria-label="Instagram"
              target="_blank"
              rel="noopener"
            >
              <.icon name="hero-camera" class="size-4" />
            </a>
            <a
              href={StoreInfo.whatsapp_url()}
              class="btn btn-circle btn-sm btn-ghost border-neutral-content/30"
              aria-label="WhatsApp"
              target="_blank"
              rel="noopener"
            >
              <.icon name="hero-chat-bubble-left-right" class="size-4" />
            </a>
          </div>
        </div>

        <div class="space-y-3 text-sm">
          <h2 class="eyebrow font-sans text-neutral-content/60">Loja</h2>
          <ul class="space-y-2">
            <li><a href="/" class="hover:underline">Início</a></li>
            <li><a href="/#destaques" class="hover:underline">Doces</a></li>
            <li><a href="/#sobre" class="hover:underline">Nossa história</a></li>
          </ul>
        </div>

        <div class="space-y-3 text-sm">
          <h2 class="eyebrow font-sans text-neutral-content/60">Contato</h2>
          <ul class="space-y-2 text-neutral-content/90">
            <li>
              <a href={StoreInfo.whatsapp_url()} class="hover:underline">
                {StoreInfo.get(:whatsapp)}
              </a>
            </li>
            <li>
              <a href={"mailto:" <> StoreInfo.get(:email)} class="hover:underline">
                {StoreInfo.get(:email)}
              </a>
            </li>
            <li>{StoreInfo.get(:address)}</li>
            <li>{StoreInfo.get(:opening_hours)}</li>
          </ul>
        </div>
      </div>

      <div class="border-t border-neutral-content/15">
        <div class="mx-auto flex max-w-6xl flex-col items-center justify-between gap-2 px-4 py-5 text-xs text-neutral-content/60 sm:flex-row sm:px-6 lg:px-8">
          <p>© {Date.utc_today().year} {StoreInfo.get(:name)}. Todos os direitos reservados.</p>
          <a href="#" class="eyebrow hover:text-neutral-content">Voltar ao topo ↑</a>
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
