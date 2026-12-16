defmodule DoceriaWeb.CatalogLive do
  @moduledoc """
  Catálogo (`/sabores`): todos os sabores, com filtro por categoria, busca
  pelo nome e paginação. Os filtros ficam na URL
  (`/sabores?categoria=sequilhos&busca=goiaba&pagina=2`), para o link poder
  ser compartilhado.
  """
  use DoceriaWeb, :live_view

  alias Doceria.Catalog
  alias Doceria.Catalog.Product

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <section class="mx-auto max-w-6xl px-4 pt-8 pb-16 sm:px-6 sm:pt-12 lg:px-8">
        <.section_heading eyebrow="Cardápio" subtitle="Escolha o sabor e o tamanho do pote.">
          Sabores
        </.section_heading>

        <div class="mt-8 flex flex-col gap-4 sm:flex-row sm:items-center sm:justify-between">
          <nav
            :if={@categories != []}
            id="filtro-categorias"
            aria-label="Categorias"
            class="flex flex-wrap gap-2"
          >
            <.link
              :for={{label, slug} <- [{"Todos", nil} | Enum.map(@categories, &{&1.name, &1.slug})]}
              patch={catalog_path(%{@filters | categoria: slug, pagina: nil})}
              id={"categoria-#{slug || "todos"}"}
              aria-current={@filters.categoria == slug && "page"}
              class={[
                "rounded-full border-2 px-4 py-1.5 font-bold transition-colors",
                if(@filters.categoria == slug,
                  do: "border-roxo bg-lilas-clarinho text-roxo",
                  else:
                    "border-linha bg-nuvem-alto text-tinta-suave hover:border-roxo hover:text-tinta"
                )
              ]}
            >
              {label}
            </.link>
          </nav>

          <.form
            for={@search_form}
            id="busca-form"
            phx-change="buscar"
            phx-submit="buscar"
            class="relative w-full sm:max-w-xs"
          >
            <label for="busca" class="sr-only">Buscar sabor</label>
            <.icon
              name="hero-magnifying-glass"
              class="pointer-events-none absolute top-1/2 left-4 size-5 -translate-y-1/2 text-tinta-suave"
            />
            <input
              type="search"
              id="busca"
              name="busca"
              value={@search_form[:busca].value}
              placeholder="Buscar sabor"
              autocomplete="off"
              phx-debounce="300"
              class="w-full rounded-full border-2 border-linha-forte bg-nuvem-alto py-2.5 pr-4 pl-11 text-tinta placeholder:text-tinta-suave focus:border-roxo focus:outline-none"
            />
          </.form>
        </div>

        <p id="contagem" class="legenda mt-6 text-tinta-suave" aria-live="polite">
          {results_label(@total)}
        </p>

        <div
          id="catalogo"
          phx-update="stream"
          class="mt-4 grid gap-6 sm:grid-cols-2 lg:grid-cols-3"
        >
          <div
            id="catalogo-vazio"
            class="col-span-full hidden rounded-l bg-nuvem-alto p-10 text-center shadow-cartao only:block"
          >
            <.icone_marca name="sequilho" class="mx-auto size-10 text-roxo" />
            <p class="font-titulo titulo-s mt-3">Não achei nenhum sabor assim.</p>
            <p class="mt-1 text-tinta-suave">Tente outra palavra ou veja todos os sabores.</p>
            <div class="mt-5">
              <.button patch={~p"/sabores"} variant="contorno" id="limpar-filtros">
                Ver todos
              </.button>
            </div>
          </div>
          <.product_card
            :for={{dom_id, product} <- @streams.products}
            id={dom_id}
            product={product}
            selected={Product.selected_variant(product, @selected[product.id])}
            href={~p"/sabores/#{product.slug}"}
          />
        </div>

        <nav
          :if={@total_pages > 1}
          id="paginacao"
          aria-label="Páginas"
          class="mt-10 flex items-center justify-center gap-3"
        >
          <.button
            :if={@page > 1}
            patch={catalog_path(%{@filters | pagina: @page - 1})}
            variant="contorno"
            size="sm"
            id="pagina-anterior"
          >
            <.icon name="hero-arrow-left" class="size-4" /> Anterior
          </.button>
          <span class="legenda text-tinta-suave">Página {@page} de {@total_pages}</span>
          <.button
            :if={@page < @total_pages}
            patch={catalog_path(%{@filters | pagina: @page + 1})}
            variant="contorno"
            size="sm"
            id="pagina-proxima"
          >
            Próxima <.icon name="hero-arrow-right" class="size-4" />
          </.button>
        </nav>
      </section>
    </Layouts.app>
    """
  end

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Sabores")
     |> assign(:selected, %{})
     |> assign(:categories, Catalog.list_categories_with_products())
     |> stream_configure(:products, dom_id: &"produto-#{&1.slug}")}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    filters = %{
      categoria: blank_to_nil(params["categoria"]),
      busca: blank_to_nil(params["busca"]),
      pagina: parse_page(params["pagina"])
    }

    result =
      Catalog.list_catalog(
        categoria: filters.categoria,
        busca: filters.busca,
        pagina: filters.pagina || 1
      )

    {:noreply,
     socket
     |> assign(:filters, filters)
     |> assign(:search_form, to_form(%{"busca" => filters.busca || ""}))
     |> assign(:page, result.page)
     |> assign(:total_pages, result.total_pages)
     |> assign(:total, result.total)
     |> stream(:products, result.entries, reset: true)}
  end

  @impl true
  def handle_event("buscar", %{"busca" => busca}, socket) do
    filters = %{socket.assigns.filters | busca: blank_to_nil(busca), pagina: nil}
    {:noreply, push_patch(socket, to: catalog_path(filters), replace: true)}
  end

  def handle_event("selecionar_tamanho", params, socket) do
    case DoceriaWeb.Cardapio.parse_selection(params) do
      {:ok, product, variant_id} ->
        {:noreply,
         socket
         |> update(:selected, &Map.put(&1, product.id, variant_id))
         |> stream_insert(:products, product)}

      :error ->
        {:noreply, socket}
    end
  end

  defp catalog_path(filters) do
    query =
      filters
      |> Enum.reject(fn {_key, value} -> is_nil(value) or value == 1 end)
      |> Enum.sort()

    case query do
      [] -> ~p"/sabores"
      query -> ~p"/sabores?#{query}"
    end
  end

  defp results_label(0), do: "Nenhum sabor encontrado"
  defp results_label(1), do: "1 sabor"
  defp results_label(n), do: "#{n} sabores"

  defp blank_to_nil(value) when is_binary(value) do
    case String.trim(value) do
      "" -> nil
      value -> value
    end
  end

  defp blank_to_nil(_value), do: nil

  defp parse_page(value) when is_binary(value) do
    case Integer.parse(value) do
      {page, ""} when page > 1 -> page
      _ -> nil
    end
  end

  defp parse_page(_value), do: nil
end
