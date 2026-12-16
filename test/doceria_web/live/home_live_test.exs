defmodule DoceriaWeb.HomeLiveTest do
  use DoceriaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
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

    test "botão de encomendar abre o WhatsApp com o sabor e o tamanho", %{conn: conn} do
      product_fixture(%{name: "Tradicional"})

      html = conn |> get(~p"/") |> html_response(200)

      assert html =~ "Encomendar"

      assert html =~
               "text=Oi%2C+Mar%C3%ADlia%21+Quero+encomendar+Tradicional+%28pote+de+200+g%29."
    end

    test "sem sabores mostra recado", %{conn: conn} do
      assert conn |> get(~p"/") |> html_response(200) =~ "Estou preparando a próxima fornada."
    end
  end

  describe "tamanhos do pote" do
    setup do
      product = product_fixture(%{name: "Tradicional", variants: three_sizes({5, 5, 0})})
      %{product: product}
    end

    test "o pote médio vem marcado e o preço é o dele", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/")

      assert has_element?(lv, "#tamanhos-tradicional[role=group]")
      assert has_element?(lv, "#tamanho-tradicional-200[aria-pressed=true]")
      assert has_element?(lv, "#tamanho-tradicional-60[aria-pressed=false]")
      assert has_element?(lv, "#produto-tradicional-preco", "R$ 18,00")
      assert has_element?(lv, "#produto-tradicional", "pote de 200 g")
    end

    test "escolher outro tamanho troca o preço e a mensagem do WhatsApp", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/")

      lv |> element("#tamanho-tradicional-60") |> render_click()

      assert has_element?(lv, "#tamanho-tradicional-60[aria-pressed=true]")
      assert has_element?(lv, "#tamanho-tradicional-200[aria-pressed=false]")
      assert has_element?(lv, "#produto-tradicional-preco", "R$ 5,40")
      assert has_element?(lv, "#produto-tradicional", "pote de 60 g")
      assert has_element?(lv, ~s(#produto-tradicional a[href*="pote+de+60+g"]))
    end

    test "tamanho sem estoque fica desativado", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/")

      assert has_element?(lv, "#tamanho-tradicional-350[disabled]", "acabou")
    end

    test "evento com tamanho esgotado ou inválido mantém o padrão", %{
      conn: conn,
      product: product
    } do
      {:ok, lv, _html} = live(conn, ~p"/")
      grande = Enum.find(product.variants, &(&1.weight_grams == 350))

      render_hook(lv, "selecionar_tamanho", %{
        "produto" => "#{product.id}",
        "tamanho" => "#{grande.id}"
      })

      assert has_element?(lv, "#tamanho-tradicional-200[aria-pressed=true]")

      render_hook(lv, "selecionar_tamanho", %{"produto" => "abc", "tamanho" => "1"})
      assert has_element?(lv, "#produto-tradicional-preco", "R$ 18,00")
    end

    test "sabor com todos os tamanhos esgotados não mostra o seletor", %{conn: conn} do
      product_fixture(%{name: "Goiabinha", variants: three_sizes({0, 0, 0})})
      {:ok, lv, _html} = live(conn, ~p"/")

      refute has_element?(lv, "#tamanhos-goiabinha")
      assert has_element?(lv, "#produto-goiabinha", "Essa fornada acabou")
    end
  end

  test "cardápio vazio mostra o recado", %{conn: conn} do
    {:ok, lv, _html} = live(conn, ~p"/")
    assert has_element?(lv, "#sabores-vazio")
  end
end
