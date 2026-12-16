defmodule DoceriaWeb.Admin.DashboardLive do
  @moduledoc """
  Página inicial do painel administrativo: um resumo rápido da loja.
  O dashboard completo, com pedidos e faturamento, vem na #13.
  """
  use DoceriaWeb, :live_view

  alias Doceria.Catalog
  alias Doceria.Catalog.Product
  alias DoceriaWeb.StoreInfo

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.admin flash={@flash} current_scope={@current_scope} active={:painel}>
      <header class="mb-8 space-y-2">
        <p class="rotulo text-tinta-suave">Painel</p>
        <h1 class="titulo-l">Oi, {first_name(@current_scope.user)}!</h1>
        <p class="corpo-l text-tinta-suave">Um resumo de como está a loja agora.</p>
      </header>

      <section id="resumo" class="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <.resumo id="resumo-encomendas" titulo="Encomendas" icon="hero-megaphone">
          <Layouts.status_etiqueta />
        </.resumo>
        <.resumo id="resumo-fornada" titulo="Próxima fornada" icon="hero-calendar-days">
          <span class="font-titulo titulo-s capitalize">{StoreInfo.get(:next_batch)}</span>
        </.resumo>
        <.resumo id="resumo-sabores" titulo="Sabores no cardápio" icon="hero-cake">
          <span class="font-titulo titulo-m">{@sabores}</span>
        </.resumo>
        <.resumo id="resumo-esgotados" titulo="Esgotados" icon="hero-archive-box-x-mark">
          <span class={["font-titulo titulo-m", @esgotados > 0 && "text-roxo"]}>{@esgotados}</span>
        </.resumo>
      </section>

      <section
        id="proximos-passos"
        class="mt-8 rounded-l border border-linha bg-nuvem-alto p-6 shadow-cartao sm:p-8"
      >
        <h2 class="titulo-s">O que vem por aí no painel</h2>
        <p class="mt-1 text-tinta-suave">
          As seções marcadas como "em breve" no menu chegam nas próximas sprints.
        </p>
        <ul class="mt-5 grid gap-3 sm:grid-cols-2">
          <li
            :for={
              {icon, titulo, texto} <- [
                {"hero-cake", "Produtos e categorias",
                 "Cadastrar sabores, tamanhos do pote, preços e estoque."},
                {"hero-shopping-bag", "Pedidos", "Acompanhar e atualizar as encomendas."},
                {"hero-users", "Usuários", "Ver clientes e dar acesso de administração."},
                {"hero-chart-bar", "Dashboard", "Pedidos e faturamento da semana."}
              ]
            }
            class="flex gap-3 rounded-m bg-nuvem p-4"
          >
            <span class="grid size-10 shrink-0 place-items-center rounded-full bg-azul-ceu text-azul-fundo">
              <.icon name={icon} class="size-5" />
            </span>
            <div>
              <p class="font-bold">{titulo}</p>
              <p class="text-sm text-tinta-suave">{texto}</p>
            </div>
          </li>
        </ul>
      </section>
    </Layouts.admin>
    """
  end

  attr :id, :string, required: true
  attr :titulo, :string, required: true
  attr :icon, :string, required: true
  slot :inner_block, required: true

  defp resumo(assigns) do
    ~H"""
    <div
      id={@id}
      class="flex flex-col gap-3 rounded-l border border-linha bg-nuvem-alto p-5 shadow-cartao transition-transform duration-200 motion-safe:hover:-translate-y-0.5"
    >
      <div class="flex items-center justify-between text-tinta-suave">
        <span class="legenda">{@titulo}</span>
        <.icon name={@icon} class="size-5" />
      </div>
      <div>{render_slot(@inner_block)}</div>
    </div>
    """
  end

  @impl true
  def mount(_params, _session, socket) do
    products = Catalog.list_menu_products()

    {:ok,
     socket
     |> assign(:page_title, "Painel")
     |> assign(:sabores, length(products))
     |> assign(:esgotados, Enum.count(products, &(not Product.in_stock?(&1))))}
  end

  defp first_name(%{name: name}) when is_binary(name) and name != "" do
    name |> String.split() |> List.first()
  end

  defp first_name(_user), do: "tudo bem"
end
