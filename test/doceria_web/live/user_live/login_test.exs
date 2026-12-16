defmodule DoceriaWeb.UserLive.LoginTest do
  use DoceriaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Doceria.AccountsFixtures

  test "mostra o formulário e os links de cadastro e de senha", %{conn: conn} do
    {:ok, lv, _html} = live(conn, ~p"/users/log-in")

    assert has_element?(lv, "#login_form")
    assert has_element?(lv, "#link-cadastro")
    assert has_element?(lv, "#link-esqueci-senha")
  end

  test "envia o formulário para o controller de sessão", %{conn: conn} do
    user = user_fixture()
    {:ok, lv, _html} = live(conn, ~p"/users/log-in")

    form =
      form(lv, "#login_form",
        user: %{email: user.email, password: valid_user_password(), remember_me: true}
      )

    conn = submit_form(form, conn)
    assert redirected_to(conn) == ~p"/"
  end

  test "quem já entrou vê o pedido de senha para confirmar que é a pessoa", %{conn: conn} do
    user = user_fixture()
    {:ok, lv, html} = conn |> log_in_user(user) |> live(~p"/users/log-in")

    assert html =~ "Confirme que é você"
    refute has_element?(lv, "#link-cadastro")
    assert has_element?(lv, "#login_form input[name='user[email]'][readonly]")
  end
end
