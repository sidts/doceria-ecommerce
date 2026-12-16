defmodule DoceriaWeb.HomeLive do
  @moduledoc """
  Página inicial: o cardápio em uma página só (boas-vindas, sabores, como
  funciona e sobre). É LiveView para o preço do cartão acompanhar o tamanho
  do pote escolhido.
  """
  use DoceriaWeb, :live_view

  alias Doceria.Catalog
  alias Doceria.Catalog.Product

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:selected, %{})
     |> stream_configure(:products, dom_id: &"produto-#{&1.slug}")
     |> stream(:products, Catalog.list_menu_products())}
  end

  @impl true
  def handle_event(
        "selecionar_tamanho",
        %{"produto" => product_id, "tamanho" => variant_id},
        socket
      ) do
    with {id, ""} <- Integer.parse(product_id),
         %Product{} = product <- Catalog.get_active_product(id) do
      variant = Product.selected_variant(product, variant_id)

      {:noreply,
       socket
       |> update(:selected, &Map.put(&1, product.id, variant && variant.id))
       |> stream_insert(:products, product)}
    else
      _ -> {:noreply, socket}
    end
  end
end
