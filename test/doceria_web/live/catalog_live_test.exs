defmodule DoceriaWeb.CatalogLiveTest do
  use DoceriaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Doceria.CatalogFixtures

  setup do
    sequilhos = category_fixture(%{name: "Sequilhos"})
    kits = category_fixture(%{name: "Kits"})

    product_fixture(%{name: "Tradicional", category_id: sequilhos.id, variants: three_sizes()})
    product_fixture(%{name: "Goiabinha", category_id: sequilhos.id, stock: 0})
    product_fixture(%{name: "Kit Presente", category_id: kits.id})

    :ok
  end

  test "lista os sabores com link para a página de cada um", %{conn: conn} do
    {:ok, lv, _html} = live(conn, ~p"/sabores")

    assert has_element?(lv, "#produto-tradicional")
    assert has_element?(lv, "#produto-goiabinha", "Essa fornada acabou")
    assert has_element?(lv, "#produto-kit-presente")
    assert has_element?(lv, ~s(#produto-tradicional a[href="/sabores/tradicional"]))
    assert has_element?(lv, "#contagem", "3 sabores")
  end

  test "filtra por categoria pela URL", %{conn: conn} do
    {:ok, lv, _html} = live(conn, ~p"/sabores")

    lv |> element("#categoria-kits") |> render_click()

    assert_patch(lv, ~p"/sabores?categoria=kits")
    assert has_element?(lv, "#categoria-kits[aria-current=page]")
    assert has_element?(lv, "#produto-kit-presente")
    refute has_element?(lv, "#produto-tradicional")

    lv |> element("#categoria-todos") |> render_click()
    assert_patch(lv, ~p"/sabores")
    assert has_element?(lv, "#produto-tradicional")
  end

  test "busca pelo nome, sem diferenciar maiúsculas", %{conn: conn} do
    {:ok, lv, _html} = live(conn, ~p"/sabores")

    lv |> form("#busca-form", %{busca: "GOIAB"}) |> render_change()

    assert_patch(lv, ~p"/sabores?busca=GOIAB")
    assert has_element?(lv, "#produto-goiabinha")
    refute has_element?(lv, "#produto-tradicional")
    assert has_element?(lv, "#contagem", "1 sabor")
  end

  test "busca sem resultado mostra o recado e o botão de ver todos", %{conn: conn} do
    {:ok, lv, _html} = live(conn, ~p"/sabores?busca=brigadeiro")

    assert has_element?(lv, "#catalogo-vazio")
    assert has_element?(lv, "#limpar-filtros")
    assert has_element?(lv, "#contagem", "Nenhum sabor encontrado")
  end

  test "pagina quando há mais de 12 sabores", %{conn: conn} do
    for n <- 1..11, do: product_fixture(%{name: "Sabor #{n}"})

    {:ok, lv, _html} = live(conn, ~p"/sabores")
    assert has_element?(lv, "#paginacao", "Página 1 de 2")
    refute has_element?(lv, "#pagina-anterior")

    lv |> element("#pagina-proxima") |> render_click()
    assert_patch(lv, ~p"/sabores?pagina=2")
    assert has_element?(lv, "#paginacao", "Página 2 de 2")
    assert has_element?(lv, "#produto-sabor-11")
    refute has_element?(lv, "#produto-tradicional")
  end

  test "página inválida na URL volta para a primeira", %{conn: conn} do
    {:ok, lv, _html} = live(conn, ~p"/sabores?pagina=abc")
    assert has_element?(lv, "#produto-tradicional")
  end

  test "o seletor de tamanho funciona no catálogo", %{conn: conn} do
    {:ok, lv, _html} = live(conn, ~p"/sabores")

    lv |> element("#tamanho-tradicional-350") |> render_click()

    assert has_element?(lv, "#tamanho-tradicional-350[aria-pressed=true]")
    assert has_element?(lv, "#produto-tradicional-preco", "R$ 31,50")
  end
end
