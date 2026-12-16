defmodule DoceriaWeb.ProductLive do
  @moduledoc """
  Página do sabor (`/sabores/:slug`): personagem (ou foto) em destaque,
  descrição, seletor de tamanho, preço do tamanho escolhido e a encomenda.
  Sabor inativo ou inexistente responde 404.
  """
  use DoceriaWeb, :live_view

  alias Doceria.Catalog
  alias Doceria.Catalog.{Product, ProductVariant}
  alias DoceriaWeb.StoreInfo

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <article
        id={"sabor-#{@product.slug}"}
        class="mx-auto max-w-6xl px-4 pt-6 pb-16 sm:px-6 sm:pt-10 lg:px-8"
      >
        <.link
          navigate={~p"/sabores"}
          id="voltar-sabores"
          class="inline-flex items-center gap-1.5 font-bold text-tinta-suave transition hover:text-tinta"
        >
          <.icon name="hero-arrow-left" class="size-4" /> Todos os sabores
        </.link>

        <div class="mt-6 grid gap-8 md:grid-cols-2 md:gap-12">
          <div class={[
            "relative grid aspect-square place-items-center overflow-hidden rounded-l shadow-cartao",
            @fundo
          ]}>
            <img
              :if={@product.image_url}
              src={@product.image_url}
              alt={@product.name}
              class={["h-full w-full object-cover", @esgotado? && "opacity-80 grayscale-[60%]"]}
            />
            <img
              :if={!@product.image_url && @personagem}
              src={"/images/marca/personagens/#{elem(@personagem, 0)}.svg"}
              alt={elem(@personagem, 1)}
              class={["w-3/5 max-w-80", @esgotado? && "opacity-60 grayscale"]}
            />
            <.icone_marca
              :if={!@product.image_url && !@personagem}
              name="sequilho"
              class="size-24 text-roxo"
            />
            <.etiqueta :if={@esgotado?} variant="esgotado" class="absolute top-4 left-4">
              Essa fornada acabou
            </.etiqueta>
            <.etiqueta
              :if={!@esgotado? && @product.featured}
              variant="destaque"
              class="absolute top-4 left-4 !bg-nuvem-alto"
            >
              Queridinho
            </.etiqueta>
          </div>

          <div class="flex flex-col gap-5 md:py-4">
            <div class="space-y-3">
              <p :if={@product.category} class="rotulo text-tinta-suave">{@product.category.name}</p>
              <h1 class="titulo-l">{@product.name}</h1>
              <p :if={@product.description} class="corpo-l text-tinta-suave">
                {@product.description}
              </p>
            </div>

            <%= if @esgotado? do %>
              <div id="sabor-esgotado" class="space-y-4 rounded-l bg-nuvem-alto p-5 shadow-cartao">
                <p class="preco">Próxima fornada: {StoreInfo.get(:next_batch)}</p>
                <p class="text-tinta-suave">
                  Essa fornada acabou. Me chama que eu aviso quando sair a próxima.
                </p>
                <.button
                  href={
                    StoreInfo.whatsapp_url(
                      "Oi, Marília! Me avisa quando tiver #{@product.name} de novo?"
                    )
                  }
                  target="_blank"
                  rel="noopener"
                  variant="contorno"
                  id="avise-me"
                >
                  Avise-me
                </.button>
              </div>
            <% else %>
              <div class="space-y-5 rounded-l bg-nuvem-alto p-5 shadow-cartao sm:p-6">
                <div class="space-y-2">
                  <p class="legenda text-tinta-suave">Tamanho do pote</p>
                  <.seletor_tamanho product={@product} selected={@variant} />
                </div>

                <div class="flex flex-wrap items-end justify-between gap-4">
                  <div class="flex flex-col">
                    <span id="sabor-preco" class="preco text-2xl leading-8">
                      {format_brl(@variant.price_cents)}
                    </span>
                    <span class="legenda text-tinta-suave">
                      pote de {ProductVariant.weight_label(@variant)}
                    </span>
                  </div>
                  <.button
                    href={
                      StoreInfo.whatsapp_url(
                        "Oi, Marília! Quero encomendar #{@product.name} (pote de #{ProductVariant.weight_label(@variant)})."
                      )
                    }
                    target="_blank"
                    rel="noopener"
                    id="encomendar"
                  >
                    Encomendar
                  </.button>
                </div>
              </div>
            <% end %>

            <ul class="space-y-2 text-tinta-suave">
              <li class="flex items-start gap-2">
                <.icone_marca name="pote" class="mt-0.5 size-5 shrink-0" />
                Feito à mão, em fornadas pequenas, no pote bem fechado.
              </li>
              <li class="flex items-start gap-2">
                <.icone_marca name="entrega" class="mt-0.5 size-5 shrink-0" />
                {StoreInfo.get(:order_deadline)}.
              </li>
              <li class="flex items-start gap-2">
                <.icone_marca name="sacola" class="mt-0.5 size-5 shrink-0" />
                Pagamento: {StoreInfo.payment_methods_text()}.
              </li>
            </ul>
          </div>
        </div>
      </article>
    </Layouts.app>
    """
  end

  @impl true
  def mount(%{"slug" => slug}, _session, socket) do
    product = Catalog.get_active_product_by_slug!(slug)
    {:ok, socket |> assign(:page_title, product.name) |> assign_product(product, nil)}
  end

  @impl true
  def handle_event("selecionar_tamanho", params, socket) do
    case DoceriaWeb.Cardapio.parse_selection(params) do
      {:ok, %Product{id: id} = product, variant_id} when id == socket.assigns.product.id ->
        {:noreply, assign_product(socket, product, variant_id)}

      _ ->
        {:noreply, socket}
    end
  end

  defp assign_product(socket, product, variant_id) do
    variant = Product.selected_variant(product, variant_id)
    personagem = DoceriaWeb.UIComponents.personagem(product.slug)

    socket
    |> assign(:product, product)
    |> assign(:variant, variant)
    |> assign(:esgotado?, is_nil(variant) or not Product.in_stock?(product))
    |> assign(:personagem, personagem)
    |> assign(:fundo, if(personagem, do: elem(personagem, 2), else: "bg-lilas-clarinho"))
  end
end
