defmodule DoceriaWeb.ProductLiveTest do
  use DoceriaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Doceria.CatalogFixtures

  test "mostra o sabor com o pote médio marcado", %{conn: conn} do
    product_fixture(%{
      name: "Tradicional",
      description: "O sequilho que começou tudo.",
      featured: true,
      variants: three_sizes()
    })

    {:ok, lv, html} = live(conn, ~p"/sabores/tradicional")

    assert html =~ "<title"
    assert has_element?(lv, "#sabor-tradicional h1", "Tradicional")
    assert has_element?(lv, "#sabor-tradicional", "Queridinho")
    assert has_element?(lv, ~s(img[src="/images/marca/personagens/rolinho.svg"]))
    assert has_element?(lv, "#tamanho-tradicional-200[aria-pressed=true]")
    assert has_element?(lv, "#sabor-preco", "R$ 18,00")
    assert has_element?(lv, "#voltar-sabores")
  end

  test "trocar o tamanho muda o preço e a encomenda", %{conn: conn} do
    product_fixture(%{name: "Tradicional", variants: three_sizes()})
    {:ok, lv, _html} = live(conn, ~p"/sabores/tradicional")

    lv |> element("#tamanho-tradicional-350") |> render_click()

    assert has_element?(lv, "#sabor-preco", "R$ 31,50")
    assert has_element?(lv, "#sabor-tradicional", "pote de 350 g")
    assert has_element?(lv, ~s(#encomendar[href*="pote+de+350+g"]))
  end

  test "ignora escolha de tamanho de outro sabor", %{conn: conn} do
    product_fixture(%{name: "Tradicional", variants: three_sizes()})
    outro = product_fixture(%{name: "Outro"})
    {:ok, lv, _html} = live(conn, ~p"/sabores/tradicional")

    render_hook(lv, "selecionar_tamanho", %{
      "produto" => "#{outro.id}",
      "tamanho" => "#{hd(outro.variants).id}"
    })

    assert has_element?(lv, "#sabor-preco", "R$ 18,00")
  end

  test "sabor esgotado mostra a próxima fornada e o Avise-me", %{conn: conn} do
    product_fixture(%{name: "Goiabinha", variants: three_sizes({0, 0, 0})})
    {:ok, lv, _html} = live(conn, ~p"/sabores/goiabinha")

    assert has_element?(lv, "#sabor-esgotado", "Próxima fornada")
    assert has_element?(lv, "#avise-me")
    refute has_element?(lv, "#tamanhos-goiabinha")
    refute has_element?(lv, "#encomendar")
  end

  test "sabor inativo ou inexistente responde 404", %{conn: conn} do
    product_fixture(%{name: "Escondido", active: false})

    assert_error_sent 404, fn -> get(conn, ~p"/sabores/escondido") end
    assert_error_sent 404, fn -> get(conn, ~p"/sabores/nao-existe") end
  end
end
