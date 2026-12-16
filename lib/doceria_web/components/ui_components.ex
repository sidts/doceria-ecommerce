defmodule DoceriaWeb.UIComponents do
  @moduledoc """
  Componentes do design system **Sequilhos da Marília**, complementando os
  `CoreComponents` gerados pelo Phoenix (botão, formulários e flash ficam lá).

  Regras do manual que valem para todos:

    * cores só pelos tokens (`bg-lilas-clarinho`, `text-tinta-suave`...), nunca hex;
    * caixa alta só no `rotulo` (etiquetas e sobretítulos);
    * tudo arredondado: cartões `rounded-l`, opções `rounded-m`, botões em pílula.
  """
  use Phoenix.Component

  import DoceriaWeb.CoreComponents, only: [button: 1]

  alias Doceria.Catalog.{Product, ProductVariant}
  alias DoceriaWeb.StoreInfo

  @doc """
  Título de seção com sobretítulo opcional e texto de abertura.

      <.section_heading eyebrow="Cardápio" subtitle="Asso em fornadas pequenas.">
        Sabores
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
      <p :if={@eyebrow} class="rotulo text-tinta-suave">{@eyebrow}</p>
      <h2 class="titulo-l">{render_slot(@inner_block)}</h2>
      <p :if={@subtitle} class="corpo-l text-tinta-suave">{@subtitle}</p>
    </div>
    """
  end

  @doc """
  Etiqueta: uma ou duas palavras sobre um sabor ou sobre a loja.
  A cor sempre tem significado; nunca use como botão.

    * `neutra` (`nuvem-alto` com contorno `linha`): informação, como peso;
    * `destaque` (`roxo` sobre `lilas-clarinho`): "Queridinho", "Novo sabor",
      no máximo uma por cartão;
    * `aviso` (`azul-fundo` sobre `azul-ceu`, com bolinha): disponibilidade,
      como "Encomendas abertas";
    * `esgotado` (contorno `linha-forte`): "Essa fornada acabou".
  """
  attr :variant, :string, default: "neutra", values: ~w(neutra destaque aviso esgotado)
  attr :class, :any, default: nil
  slot :inner_block, required: true

  def etiqueta(assigns) do
    ~H"""
    <span class={[
      "rotulo inline-flex items-center gap-1.5 whitespace-nowrap rounded-full px-3 py-1 tracking-[0.06em]",
      etiqueta_class(@variant),
      @class
    ]}>
      <span
        :if={@variant == "aviso"}
        class="size-[7px] rounded-full bg-azul-fundo"
        aria-hidden="true"
      />
      {render_slot(@inner_block)}
    </span>
    """
  end

  defp etiqueta_class("neutra"),
    do: "bg-nuvem-alto text-tinta shadow-[inset_0_0_0_1.5px_var(--linha)]"

  defp etiqueta_class("destaque"), do: "bg-lilas-clarinho text-roxo"
  defp etiqueta_class("aviso"), do: "bg-azul-ceu text-azul-fundo"

  defp etiqueta_class("esgotado"),
    do: "bg-nuvem-alto text-tinta-suave shadow-[inset_0_0_0_1.5px_var(--linha-forte)]"

  # Personagem e cor de fundo da área de imagem de cada sabor, pelo slug.
  # Sabor novo ganha personagem novo no design system; até lá, aparece o
  # ícone "sequilho" sobre `lilas-clarinho`.
  @personagens %{
    "tradicional" => {"rolinho", "Rolinho, o sequilho Tradicional", "bg-azul-ceu"},
    "goiabinha" => {"goiabinha", "Goiabinha, o sequilho recheado", "bg-lilas-clarinho"},
    "chocolate-branco-com-avela" =>
      {"chocolate-branco-avela", "O sequilho de Chocolate Branco com Avelã", "bg-nuvem"}
  }

  @doc """
  Personagem do sabor: `{arquivo, texto alternativo, classe de fundo}`, ou
  `nil` se o sabor ainda não tem personagem.
  """
  def personagem(slug), do: Map.get(@personagens, slug)

  @doc """
  Cartão do cardápio: foto ou personagem do sabor, nome, descrição, seletor
  de tamanho, preço do tamanho escolhido e uma única ação principal.

  Espera o sabor com `:variants` pré-carregado. `selected` é o tamanho
  escolhido (sem ele, vale `Product.default_variant/1`, o pote médio). Ao
  clicar num tamanho, o cartão manda o evento `event` com `produto` e
  `tamanho`; quem usa o cartão trata o evento e passa o novo `selected`.

  O sabor esgotado (todos os tamanhos sem estoque) continua no cardápio, com
  etiqueta, imagem dessaturada, a data da próxima fornada e "Avise-me".

  Enquanto o carrinho (#16) não existe, a ação abre o WhatsApp com o sabor e
  o tamanho já escritos na mensagem.
  """
  attr :id, :string, default: nil, doc: "id do cartão (padrão: produto-<slug>)"
  attr :product, :map, required: true
  attr :selected, :map, default: nil, doc: "tamanho escolhido (ProductVariant)"
  attr :event, :string, default: "selecionar_tamanho"
  attr :href, :string, default: nil, doc: "página do sabor; o nome e a imagem viram link"

  def product_card(assigns) do
    personagem = personagem(assigns.product.slug)
    variant = assigns.selected || Product.default_variant(assigns.product)

    assigns =
      assigns
      |> assign(:esgotado?, is_nil(variant) or not Product.in_stock?(assigns.product))
      |> assign(:variant, variant)
      |> assign(:card_id, assigns.id || "produto-#{assigns.product.slug}")
      |> assign(:personagem, personagem)
      |> assign(:fundo, if(personagem, do: elem(personagem, 2), else: "bg-lilas-clarinho"))

    ~H"""
    <article
      id={@card_id}
      class="group flex flex-col overflow-hidden rounded-l bg-nuvem-alto shadow-cartao"
    >
      <div class={["relative grid h-40 place-items-center sm:h-52", @fundo]}>
        <img
          :if={@product.image_url}
          src={@product.image_url}
          alt={@product.name}
          class={["h-full w-full object-cover", @esgotado? && "opacity-80 grayscale-[60%]"]}
          loading="lazy"
        />
        <img
          :if={!@product.image_url && @personagem}
          src={"/images/marca/personagens/#{elem(@personagem, 0)}.svg"}
          alt={elem(@personagem, 1)}
          class={[
            "h-24 w-auto transition-transform sm:h-28 duration-300 motion-safe:group-hover:-translate-y-1",
            @esgotado? && "opacity-60 grayscale"
          ]}
          loading="lazy"
        />
        <.icone_marca
          :if={!@product.image_url && !@personagem}
          name="sequilho"
          class={["size-16 text-roxo", @esgotado? && "opacity-60"]}
        />

        <.etiqueta :if={@esgotado?} variant="esgotado" class="absolute top-3 left-3">
          Essa fornada acabou
        </.etiqueta>
        <.etiqueta
          :if={!@esgotado? && @product.featured}
          variant="destaque"
          class="absolute top-3 left-3 !bg-nuvem-alto"
        >
          Queridinho
        </.etiqueta>
      </div>

      <div class="flex flex-1 flex-col gap-3 p-4">
        <div class="flex-1 space-y-1">
          <h3 class="titulo-m">
            <.link
              :if={@href}
              navigate={@href}
              class="underline-offset-4 decoration-2 hover:text-roxo hover:underline"
            >
              {@product.name}
            </.link>
            <span :if={!@href}>{@product.name}</span>
          </h3>
          <p :if={@product.description} class="text-tinta-suave">
            {@product.description}
          </p>
        </div>

        <.seletor_tamanho
          :if={!@esgotado?}
          product={@product}
          selected={@variant}
          event={@event}
        />

        <div class="flex items-center justify-between gap-3">
          <div :if={!@esgotado?} class="flex flex-col">
            <span class="preco" id={"#{@card_id}-preco"}>{format_brl(@variant.price_cents)}</span>
            <span class="legenda text-tinta-suave">
              pote de {ProductVariant.weight_label(@variant)}
            </span>
          </div>
          <span :if={@esgotado?} class="preco">
            Próxima fornada: {StoreInfo.get(:next_batch)}
          </span>

          <.button
            :if={!@esgotado?}
            href={
              StoreInfo.whatsapp_url(
                "Oi, Marília! Quero encomendar #{@product.name} (pote de #{ProductVariant.weight_label(@variant)})."
              )
            }
            target="_blank"
            rel="noopener"
            size="sm"
          >
            Encomendar
          </.button>
          <.button
            :if={@esgotado?}
            href={
              StoreInfo.whatsapp_url("Oi, Marília! Me avisa quando tiver #{@product.name} de novo?")
            }
            target="_blank"
            rel="noopener"
            variant="contorno"
            size="sm"
          >
            Avise-me
          </.button>
        </div>
      </div>
    </article>
    """
  end

  @doc """
  Seletor de tamanho do pote (design system: SeletorTamanho): os tamanhos
  ativos do sabor lado a lado, o escolhido com contorno `roxo` e fundo
  `lilas-clarinho`. Tamanho sem estoque fica desativado, com "acabou".

      <.seletor_tamanho product={@product} selected={@variant} />
  """
  attr :product, :map, required: true
  attr :selected, :map, required: true
  attr :event, :string, default: "selecionar_tamanho"

  def seletor_tamanho(assigns) do
    assigns = assign(assigns, :variants, Product.active_variants(assigns.product))

    ~H"""
    <div
      role="group"
      aria-label={"Tamanho do pote de #{@product.name}"}
      id={"tamanhos-#{@product.slug}"}
      class="flex gap-2"
    >
      <button
        :for={variant <- @variants}
        type="button"
        id={"tamanho-#{@product.slug}-#{variant.weight_grams}"}
        aria-pressed={to_string(variant.id == @selected.id)}
        disabled={!ProductVariant.in_stock?(variant)}
        phx-click={@event}
        phx-value-produto={@product.id}
        phx-value-tamanho={variant.id}
        class={[
          "flex min-h-12 min-w-16 flex-1 flex-col items-center justify-center rounded-m border-2 px-3 py-1.5 transition-colors",
          "focus-visible:outline-3 focus-visible:outline-offset-2 focus-visible:outline-tinta",
          cond do
            variant.id == @selected.id ->
              "border-roxo bg-lilas-clarinho"

            ProductVariant.in_stock?(variant) ->
              "cursor-pointer border-linha-forte bg-nuvem-alto hover:border-roxo"

            true ->
              "cursor-not-allowed border-linha bg-nuvem-alto text-tinta-suave"
          end
        ]}
      >
        <b class="text-[0.9375rem] leading-5 font-extrabold">
          {ProductVariant.weight_label(variant)}
        </b>
        <small :if={!ProductVariant.in_stock?(variant)} class="text-xs leading-4 font-semibold">
          acabou
        </small>
      </button>
    </div>
    """
  end

  @doc """
  Bilhetinho escrito à mão pela Marília (fonte Caveat). Um por página.

      <.recado assinatura="— Marília">Asso tudo na minha cozinha.</.recado>
  """
  attr :assinatura, :string, default: nil
  attr :class, :any, default: nil
  slot :inner_block, required: true

  def recado(assigns) do
    ~H"""
    <figure class={["-rotate-[1.2deg] rounded-m bg-nuvem-alto p-6 shadow-cartao", @class]}>
      <blockquote class="recado font-medium text-tinta">{render_slot(@inner_block)}</blockquote>
      <figcaption :if={@assinatura} class="recado mt-2 text-right text-[1.75rem] text-roxo">
        {@assinatura}
      </figcaption>
    </figure>
    """
  end

  @doc """
  Assinatura da marca em texto: "Sequilhos" em Fraunces e "da Marília" em
  Caveat cor `roxo`. Usada quando a ilustração da logo não cabe.
  """
  attr :size, :string, default: "m", values: ~w(p m)
  attr :class, :any, default: nil

  def assinatura(assigns) do
    ~H"""
    <span class={["inline-flex flex-col leading-none", @class]} aria-label="Sequilhos da Marília">
      <span class={[
        "font-titulo font-semibold tracking-[-0.02em] [font-variation-settings:'SOFT'_100]",
        @size == "m" && "text-[2rem]",
        @size == "p" && "text-xl"
      ]}>
        Sequilhos
      </span>
      <span class={[
        "-mt-[0.18em] ml-[0.9em] font-recado font-bold text-roxo",
        @size == "m" && "text-[1.625rem]",
        @size == "p" && "text-[1.375rem]"
      ]}>
        da Marília
      </span>
    </span>
    """
  end

  @doc """
  Ícone de traço da marca (`priv/static/images/marca/icones/<nome>.svg`),
  pintado com a cor do texto.

      <.icone_marca name="sacola" class="size-6" />
  """
  attr :name, :string, required: true, values: ~w(sequilho sacola pote carinho entrega)
  attr :class, :any, default: "size-6"

  def icone_marca(assigns) do
    ~H"""
    <span
      class={["icone-marca", @class]}
      style={"--icone: url('/images/marca/icones/#{@name}.svg')"}
      aria-hidden="true"
    />
    """
  end

  @doc """
  Classes de link de texto da marca (negrito, `azul-fundo`, sublinha no hover).

      <.link navigate={~p"/users/log-in"} class={link_class()}>Entrar</.link>
  """
  def link_class, do: "font-bold text-azul-fundo underline-offset-4 hover:underline"

  @doc """
  Cartão das telas de conta (cadastro, login, senha): coluna estreita e
  centralizada, com ícone da marca, título e texto de apoio.

      <.cartao_conta id="login" title="Entrar" icon="carinho">
        <:subtitle>Que bom te ver de novo.</:subtitle>
        <.form ...>...</.form>
        <:footer>Ainda não tem conta? ...</:footer>
      </.cartao_conta>
  """
  attr :id, :string, required: true
  attr :title, :string, required: true
  attr :icon, :string, default: "sequilho", values: ~w(sequilho sacola pote carinho entrega)
  slot :subtitle
  slot :inner_block, required: true
  slot :footer

  def cartao_conta(assigns) do
    ~H"""
    <section id={@id} class="mx-auto w-full max-w-md px-4 py-10 sm:py-16">
      <div class="rounded-l border border-linha bg-nuvem-alto p-6 shadow-cartao sm:p-8">
        <header class="mb-6 space-y-3 text-center">
          <span class="mx-auto flex size-14 items-center justify-center rounded-full bg-lilas-clarinho text-roxo">
            <.icone_marca name={@icon} class="size-7" />
          </span>
          <h1 class="titulo-m">{@title}</h1>
          <p :if={@subtitle != []} class="text-tinta-suave">{render_slot(@subtitle)}</p>
        </header>

        {render_slot(@inner_block)}
      </div>

      <div :if={@footer != []} class="mt-6 text-center text-tinta-suave">
        {render_slot(@footer)}
      </div>
    </section>
    """
  end

  @doc """
  Formata um valor em centavos como moeda brasileira.

      <.price cents={1800} />  <!-- R$ 18,00 -->
  """
  attr :cents, :integer, required: true
  attr :class, :any, default: nil

  def price(assigns) do
    ~H"""
    <span class={["preco", @class]}>{format_brl(@cents)}</span>
    """
  end

  @doc "Formata centavos como `R$ 1.234,56` (espaço depois do R$, vírgula decimal)."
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
