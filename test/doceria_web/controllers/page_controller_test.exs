defmodule DoceriaWeb.PageControllerTest do
  use DoceriaWeb.ConnCase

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
end
