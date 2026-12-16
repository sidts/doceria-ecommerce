defmodule DoceriaWeb.Admin.DashboardLiveTest do
  use DoceriaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Doceria.AccountsFixtures
  import Doceria.CatalogFixtures

  describe "acesso" do
    test "quem não entrou vai para o login", %{conn: conn} do
      assert {:error, {:redirect, %{to: "/users/log-in"}}} = live(conn, ~p"/admin")
    end

    test "cliente volta para a página inicial", %{conn: conn} do
      conn = log_in_user(conn, user_fixture())

      assert {:error, {:redirect, %{to: "/", flash: flash}}} = live(conn, ~p"/admin")
      assert flash["error"] == "Essa área é só para a administração da loja."
    end

    test "cliente também é barrado na requisição normal", %{conn: conn} do
      conn = conn |> log_in_user(user_fixture()) |> get(~p"/admin")
      assert redirected_to(conn) == ~p"/"
    end
  end

  describe "painel" do
    setup :register_and_log_in_admin

    test "mostra o menu lateral e o resumo", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/admin")

      assert has_element?(lv, "#admin-menu")
      assert has_element?(lv, "#admin-nav-painel[aria-current=page]")
      assert has_element?(lv, "#admin-nav-produtos", "em breve")
      assert has_element?(lv, "#admin-ver-loja")
      assert has_element?(lv, "#admin-sair")
      assert has_element?(lv, "#resumo-encomendas")
    end

    test "conta sabores do cardápio e esgotados", %{conn: conn} do
      product_fixture(%{name: "Tradicional", stock: 10})
      product_fixture(%{name: "Goiabinha", stock: 0})
      # um tamanho com estoque basta para não contar como esgotado
      product_fixture(%{name: "Chocolate", variants: three_sizes({0, 0, 3})})

      {:ok, lv, _html} = live(conn, ~p"/admin")

      assert has_element?(lv, "#resumo-sabores", "3")
      assert has_element?(lv, "#resumo-esgotados", "1")
    end
  end

  describe "link do painel no topo da loja" do
    test "aparece para admin", %{conn: conn} do
      html = conn |> log_in_user(admin_fixture()) |> get(~p"/") |> html_response(200)
      assert html =~ ~s(id="link-painel")
    end

    test "não aparece para cliente", %{conn: conn} do
      html = conn |> log_in_user(user_fixture()) |> get(~p"/") |> html_response(200)
      refute html =~ ~s(id="link-painel")
    end
  end
end
