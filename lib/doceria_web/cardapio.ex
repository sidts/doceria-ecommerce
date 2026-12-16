defmodule DoceriaWeb.Cardapio do
  @moduledoc """
  Escolha do tamanho do pote, compartilhada pelas telas que mostram sabores
  (página inicial, catálogo e detalhe do sabor).

  O cartão e o seletor mandam o evento `"selecionar_tamanho"` com `produto` e
  `tamanho`. Cada tela lê o evento com `parse_selection/1` e atualiza o seu
  estado.
  """
  alias Doceria.Catalog
  alias Doceria.Catalog.Product

  @doc """
  Lê o evento de escolha de tamanho. Retorna `{:ok, sabor, id_do_tamanho}`,
  já validado (tamanho ativo, com estoque e do próprio sabor; senão, o
  padrão), ou `:error` se o sabor não existe ou não está ativo.
  """
  def parse_selection(%{"produto" => product_id, "tamanho" => variant_id}) do
    with {id, ""} <- Integer.parse(to_string(product_id)),
         %Product{} = product <- Catalog.get_active_product(id) do
      variant = Product.selected_variant(product, variant_id)
      {:ok, product, variant && variant.id}
    else
      _ -> :error
    end
  end

  def parse_selection(_params), do: :error
end
