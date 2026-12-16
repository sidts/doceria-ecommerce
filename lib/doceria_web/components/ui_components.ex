defmodule DoceriaWeb.UIComponents do
  @moduledoc """
  Componentes do design system **Sequilhos da Marília**, complementando os
  `CoreComponents` gerados pelo Phoenix (botão, formulários e flash ficam lá).

  Regras do manual que valem para todos:

    * cores só pelos tokens (`bg-kraft`, `text-forno-suave`...), nunca hex;
    * caixa alta só no `rotulo` (etiquetas e sobretítulos);
    * tudo arredondado: cartões `rounded-l`, opções `rounded-m`, botões em pílula.
  """
  use Phoenix.Component

  import DoceriaWeb.CoreComponents, only: [button: 1]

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
      <p :if={@eyebrow} class="rotulo text-forno-suave">{@eyebrow}</p>
      <h2 class="titulo-l">{render_slot(@inner_block)}</h2>
      <p :if={@subtitle} class="corpo-l text-forno-suave">{@subtitle}</p>
    </div>
    """
  end

  @doc """
  Etiqueta: uma ou duas palavras sobre um sabor ou sobre a loja.
  A cor sempre tem significado; nunca use como botão.

    * `neutra` (kraft): informação, como peso;
    * `goiabada`: destaque ("Queridinho"), no máximo uma por cartão;
    * `erva`: disponibilidade ("Encomendas abertas"), com bolinha;
    * `esgotado`: "Essa fornada acabou".
  """
  attr :variant, :string, default: "neutra", values: ~w(neutra goiabada erva esgotado)
  attr :class, :any, default: nil
  slot :inner_block, required: true

  def etiqueta(assigns) do
    ~H"""
    <span class={[
      "rotulo inline-flex items-center gap-1.5 whitespace-nowrap rounded-full px-3 py-1 tracking-[0.06em]",
      etiqueta_class(@variant),
      @class
    ]}>
      <span :if={@variant == "erva"} class="size-[7px] rounded-full bg-erva" aria-hidden="true" />
      {render_slot(@inner_block)}
    </span>
    """
  end

  defp etiqueta_class("neutra"), do: "bg-kraft text-forno"
  defp etiqueta_class("goiabada"), do: "bg-goiabada-clara text-goiabada"
  defp etiqueta_class("erva"), do: "bg-erva-clara text-erva"

  defp etiqueta_class("esgotado"),
    do: "bg-polvilho-alto text-forno-suave shadow-[inset_0_0_0_1.5px_var(--linha-forte)]"

  @doc """
  Cartão do cardápio: foto (ou o motivo "sequilho" enquanto não há foto),
  nome do sabor, descrição, preço e uma única ação principal.

  O produto esgotado continua no cardápio, com etiqueta, foto dessaturada e
  botão "Avise-me". Espera o produto com a categoria pré-carregada.

  Enquanto o carrinho (#16) não existe, a ação abre o WhatsApp com o sabor
  já escrito na mensagem.
  """
  attr :product, :map, required: true

  def product_card(assigns) do
    assigns = assign(assigns, :esgotado?, assigns.product.stock == 0)

    ~H"""
    <article
      id={"produto-#{@product.slug}"}
      class="flex flex-col overflow-hidden rounded-l bg-polvilho-alto shadow-cartao"
    >
      <div class={[
        "relative grid aspect-[16/10] place-items-center sm:aspect-[4/3]",
        if(@product.featured && !@esgotado?, do: "bg-goiabada-clara", else: "bg-kraft"),
        @esgotado? && "opacity-80 grayscale-[60%]"
      ]}>
        <img
          :if={@product.image_url}
          src={@product.image_url}
          alt={@product.name}
          class="h-full w-full object-cover"
          loading="lazy"
        />
        <.motivo_sequilho
          :if={!@product.image_url}
          variant={if(@product.featured && !@esgotado?, do: "goiabada", else: "kraft")}
          class="w-3/5"
        />

        <.etiqueta :if={@esgotado?} variant="esgotado" class="absolute top-3 left-3">
          Essa fornada acabou
        </.etiqueta>
        <.etiqueta
          :if={!@esgotado? && @product.featured}
          variant="goiabada"
          class="absolute top-3 left-3 !bg-polvilho-alto"
        >
          Queridinho
        </.etiqueta>
      </div>

      <div class="flex flex-1 flex-col gap-3 p-4">
        <div class="flex-1 space-y-1">
          <h3 class="titulo-m">{@product.name}</h3>
          <p :if={@product.description} class="text-[0.9375rem] leading-[1.375rem] text-forno-suave">
            {@product.description}
          </p>
        </div>

        <div class="flex items-center justify-between gap-3">
          <span :if={!@esgotado?} class="preco">{format_brl(@product.price_cents)}</span>
          <span :if={@esgotado?} class="legenda text-forno-suave">
            Próxima fornada: {StoreInfo.get(:next_batch)}
          </span>

          <.button
            :if={!@esgotado?}
            href={StoreInfo.whatsapp_url("Oi, Marília! Quero encomendar #{@product.name}.")}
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
  Motivo gráfico da marca: sequilhos (círculo com as três marcas do garfo).
  Substitui a foto enquanto o produto não tem uma. A variante `goiabada` é
  a do sabor "Queridinho", sobre fundo `goiabada-clara`.
  """
  attr :variant, :string, default: "kraft", values: ~w(kraft goiabada)
  attr :class, :any, default: nil

  def motivo_sequilho(%{variant: "goiabada"} = assigns) do
    ~H"""
    <svg viewBox="0 0 200 110" class={@class} aria-hidden="true">
      <g stroke-width="3" stroke-linecap="round">
        <circle cx="70" cy="55" r="34" fill="var(--polvilho-alto)" />
        <path d="M58 41v28M70 37v36M82 41v28" stroke="var(--goiabada-clara)" />
        <circle cx="135" cy="62" r="22" fill="var(--goiabada)" />
        <path d="M127 52v20M135 49v26M143 52v20" stroke="var(--polvilho-alto)" />
      </g>
    </svg>
    """
  end

  def motivo_sequilho(assigns) do
    ~H"""
    <svg viewBox="0 0 200 110" class={@class} aria-hidden="true">
      <g stroke-width="3" stroke-linecap="round">
        <circle cx="60" cy="58" r="34" fill="var(--polvilho-alto)" />
        <path d="M48 44v28M60 40v36M72 44v28" stroke="var(--kraft)" />
        <circle cx="132" cy="50" r="28" fill="var(--polvilho-alto)" />
        <path d="M122 38v24M132 34v32M142 38v24" stroke="var(--kraft)" />
        <circle cx="160" cy="90" r="14" fill="var(--canela)" />
        <path d="M155 84v12M160 82v16M165 84v12" stroke="var(--polvilho-alto)" />
      </g>
    </svg>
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
    <figure class={["-rotate-[1.2deg] rounded-m bg-polvilho-alto p-6 shadow-cartao", @class]}>
      <blockquote class="recado font-medium text-forno">{render_slot(@inner_block)}</blockquote>
      <figcaption :if={@assinatura} class="recado mt-2 text-right text-[1.75rem] text-goiabada">
        {@assinatura}
      </figcaption>
    </figure>
    """
  end

  @doc """
  Assinatura da marca em texto: "Sequilhos" em Fraunces e "da Marília" em
  Caveat cor de canela. Usada quando a ilustração da logo não cabe.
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
        "-mt-[0.18em] ml-[0.9em] font-recado font-bold text-canela",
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
  Classes de link de texto da marca (negrito, goiabada, sublinha no hover).

      <.link navigate={~p"/users/log-in"} class={link_class()}>Entrar</.link>
  """
  def link_class, do: "font-bold text-goiabada underline-offset-4 hover:underline"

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
      <div class="rounded-l border border-linha bg-polvilho-alto p-6 shadow-cartao sm:p-8">
        <header class="mb-6 space-y-3 text-center">
          <span class="mx-auto flex size-14 items-center justify-center rounded-full bg-kraft text-goiabada">
            <.icone_marca name={@icon} class="size-7" />
          </span>
          <h1 class="titulo-m">{@title}</h1>
          <p :if={@subtitle != []} class="text-forno-suave">{render_slot(@subtitle)}</p>
        </header>

        {render_slot(@inner_block)}
      </div>

      <div :if={@footer != []} class="mt-6 text-center text-forno-suave">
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
