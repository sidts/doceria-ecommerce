defmodule DoceriaWeb.UIComponents do
  @moduledoc """
  Componentes visuais da loja, complementando os `CoreComponents` gerados
  pelo Phoenix (botão, formulários e flash ficam lá).
  """
  use Phoenix.Component

  @doc """
  Título de seção com rótulo pequeno opcional acima e subtítulo abaixo.

      <.section_heading eyebrow="Feitos hoje" subtitle="Os mais pedidos">
        Destaques
      </.section_heading>
  """
  attr :eyebrow, :string, default: nil
  attr :subtitle, :string, default: nil
  attr :align, :string, default: "center", values: ~w(center left)
  attr :class, :any, default: nil
  slot :inner_block, required: true

  def section_heading(assigns) do
    ~H"""
    <div class={[
      "space-y-3",
      @align == "center" && "text-center mx-auto max-w-2xl",
      @class
    ]}>
      <p :if={@eyebrow} class="eyebrow text-base-content/60">{@eyebrow}</p>
      <h2 class="text-3xl sm:text-4xl">{render_slot(@inner_block)}</h2>
      <p :if={@subtitle} class="text-base-content/70">{@subtitle}</p>
    </div>
    """
  end

  @doc """
  Card com imagem opcional, corpo e rodapé de ações.

      <.card image={~p"/images/bolo.svg"} image_alt="Bolo">
        <:title>Bolo de cenoura</:title>
        Massa fofinha com calda de chocolate.
        <:actions><.button>Comprar</.button></:actions>
      </.card>
  """
  attr :image, :string, default: nil
  attr :image_alt, :string, default: ""
  attr :class, :any, default: nil
  attr :rest, :global
  slot :title
  slot :inner_block
  slot :actions

  def card(assigns) do
    ~H"""
    <div
      class={[
        "card bg-base-100 border border-base-300 overflow-hidden transition hover:shadow-lg hover:-translate-y-0.5",
        @class
      ]}
      {@rest}
    >
      <figure :if={@image} class="aspect-square bg-base-200">
        <img src={@image} alt={@image_alt} class="h-full w-full object-cover" loading="lazy" />
      </figure>
      <div class="card-body gap-2 p-5">
        <h3 :if={@title != []} class="card-title text-lg">{render_slot(@title)}</h3>
        <div :if={@inner_block != []} class="text-sm text-base-content/70">
          {render_slot(@inner_block)}
        </div>
        <div :if={@actions != []} class="card-actions mt-2 items-center justify-between">
          {render_slot(@actions)}
        </div>
      </div>
    </div>
    """
  end

  @illustrations ~w(brigadeiros bolos tortas doces-finos presentes)

  @doc """
  Card de produto com imagem, categoria, nome, preço e aviso de esgotado.
  Espera o produto com a categoria pré-carregada.
  """
  attr :product, :map, required: true

  def product_card(assigns) do
    ~H"""
    <a href={"/produtos/" <> @product.slug} class="group block">
      <.card image={product_image(@product)} image_alt={@product.name} class="h-full">
        <:title>
          <span class="transition group-hover:text-base-content/70">{@product.name}</span>
        </:title>
        <p class="eyebrow text-[0.65rem] text-base-content/50">{@product.category.name}</p>
        <:actions>
          <.price cents={@product.price_cents} class="text-base" />
          <span :if={@product.stock == 0} class="badge badge-ghost badge-sm">Esgotado</span>
        </:actions>
      </.card>
    </a>
    """
  end

  @doc """
  Imagem do produto, ou a ilustração da categoria quando ele ainda não
  tem foto.
  """
  def product_image(%{image_url: url}) when is_binary(url) and url != "", do: url
  def product_image(%{category: category}), do: category_image(category)

  @doc "Ilustração da categoria, com uma genérica para categorias novas."
  def category_image(%{slug: slug}) when slug in @illustrations, do: "/images/doces/#{slug}.svg"
  def category_image(_category), do: "/images/doces/doce.svg"

  @doc """
  Formata um valor em centavos como moeda brasileira.

      <.price cents={450} />  <!-- R$ 4,50 -->
  """
  attr :cents, :integer, required: true
  attr :class, :any, default: nil

  def price(assigns) do
    ~H"""
    <span class={["font-semibold tabular-nums", @class]}>{format_brl(@cents)}</span>
    """
  end

  @doc "Formata centavos como `R$ 1.234,56`."
  def format_brl(cents) when is_integer(cents) do
    reais =
      div(cents, 100)
      |> Integer.to_string()
      |> String.reverse()
      |> String.graphemes()
      |> Enum.chunk_every(3)
      |> Enum.map_join(".", &Enum.join/1)
      |> String.reverse()

    centavos = cents |> rem(100) |> Integer.to_string() |> String.pad_leading(2, "0")
    "R$ #{reais},#{centavos}"
  end
end
