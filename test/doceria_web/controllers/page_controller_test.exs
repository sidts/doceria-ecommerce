defmodule DoceriaWeb.PageControllerTest do
  use DoceriaWeb.ConnCase

  import Doceria.CatalogFixtures

  test "GET / renderiza o layout da marca", %{conn: conn} do
    html = conn |> get(~p"/") |> html_response(200)

    assert html =~ ~s(lang="pt-BR")
    assert html =~ "/images/marca/logo-principal.png"
    assert html =~ "Encomendas abertas"
    assert html =~ "Entrar"
    # rodapé com dados da loja
    assert html =~ "https://wa.me/5561996037363"
    assert html =~ "sequilhosdamarilia@gmail.com"
    assert html =~ "CNPJ 36.799.836/0001-45"
    assert html =~ "Pagamento: Pix, cartão de crédito ou cartão de débito."
  end

  describe "cardápio na página inicial" do
    test "mostra boas-vindas e seções", %{conn: conn} do
      html = conn |> get(~p"/") |> html_response(200)

      assert html =~ "Biscoitinhos de polvilho, feitos à mão."
      assert html =~ ~s(id="sabores")
      assert html =~ ~s(id="como-funciona")
      assert html =~ ~s(id="sobre")
    end

    test "lista os sabores ativos na ordem de cadastro", %{conn: conn} do
      category = category_fixture(%{name: "Sequilhos"})

      product_fixture(%{
        name: "Tradicional",
        price_cents: 1800,
        featured: true,
        category_id: category.id
      })

      product_fixture(%{name: "Goiabinha", category_id: category.id})
      product_fixture(%{name: "Fora de linha", active: false, category_id: category.id})

      html = conn |> get(~p"/") |> html_response(200)

      assert html =~ "R$ 18,00"
      assert html =~ "Queridinho"
      refute html =~ "Fora de linha"

      # cada sabor com o seu personagem
      assert html =~ "/images/marca/personagens/rolinho.svg"
      assert html =~ "/images/marca/personagens/goiabinha.svg"

      {tradicional, _} = :binary.match(html, "produto-tradicional")
      {goiabinha, _} = :binary.match(html, "produto-goiabinha")
      assert tradicional < goiabinha
    end

    test "sabor esgotado continua no cardápio com Avise-me", %{conn: conn} do
      product_fixture(%{name: "Goiabinha", stock: 0})

      html = conn |> get(~p"/") |> html_response(200)

      assert html =~ "Essa fornada acabou"
      assert html =~ "Próxima fornada: segunda"
      assert html =~ "Avise-me"
    end

    test "botão de encomendar abre o WhatsApp com o sabor", %{conn: conn} do
      product_fixture(%{name: "Tradicional"})

      html = conn |> get(~p"/") |> html_response(200)

      assert html =~ "Encomendar"
      assert html =~ "text=Oi%2C+Mar%C3%ADlia%21+Quero+encomendar+Tradicional."
    end

    test "sem sabores mostra recado", %{conn: conn} do
      assert conn |> get(~p"/") |> html_response(200) =~ "Estou preparando a próxima fornada."
    end
  end
end
