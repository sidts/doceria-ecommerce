defmodule DoceriaWeb.PageControllerTest do
  use DoceriaWeb.ConnCase

  import Doceria.CatalogFixtures

  test "GET / renderiza o layout da loja", %{conn: conn} do
    html = conn |> get(~p"/") |> html_response(200)

    assert html =~ ~s(lang="pt-BR")
    assert html =~ ~s(data-theme="doceria")
    # header
    assert html =~ "Entrar"
    assert html =~ ~s(aria-label="Carrinho, 0 itens")
    # footer com dados da loja
    assert html =~ "contato@doceria.com.br"
    assert html =~ "https://wa.me/5511999990000"
  end

  describe "página inicial" do
    test "mostra hero, seções e contato", %{conn: conn} do
      html = conn |> get(~p"/") |> html_response(200)

      assert html =~ "Uma pausa doce no"
      assert html =~ ~s(id="destaques")
      assert html =~ ~s(id="sobre")
      assert html =~ "Como encomendar"
      assert html =~ "Encomendas especiais e festas"
    end

    test "lista apenas produtos ativos em destaque", %{conn: conn} do
      category = category_fixture(%{name: "Brigadeiros"})

      product_fixture(%{
        name: "Brigadeiro de pistache",
        price_cents: 650,
        featured: true,
        category_id: category.id
      })

      product_fixture(%{name: "Beijinho", category_id: category.id})
      product_fixture(%{name: "Fora de linha", featured: true, active: false})

      html = conn |> get(~p"/") |> html_response(200)

      assert html =~ "Brigadeiro de pistache"
      assert html =~ "R$ 6,50"
      assert html =~ "/images/doces/brigadeiros.svg"
      refute html =~ "Beijinho"
      refute html =~ "Fora de linha"
    end

    test "marca produto em destaque sem estoque como esgotado", %{conn: conn} do
      product_fixture(%{name: "Trufa", featured: true, stock: 0})

      assert conn |> get(~p"/") |> html_response(200) =~ "Esgotado"
    end

    test "mostra atalhos para as categorias", %{conn: conn} do
      category_fixture(%{name: "Tortas"})

      html = conn |> get(~p"/") |> html_response(200)

      assert html =~ "Nossas categorias"
      assert html =~ "/produtos?categoria=tortas"
    end

    test "sem produtos em destaque mostra mensagem", %{conn: conn} do
      assert conn |> get(~p"/") |> html_response(200) =~ "Em breve, novidades por aqui."
    end
  end
end
