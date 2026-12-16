defmodule DoceriaWeb.UserLive.ConfirmationTest do
  use DoceriaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Doceria.AccountsFixtures

  alias Doceria.Accounts

  setup do
    user = unconfirmed_user_fixture()

    token =
      extract_user_token(fn url ->
        Accounts.deliver_user_confirmation_instructions(user, url)
      end)

    %{user: user, token: token}
  end

  test "abrir o link não confirma sozinho", %{conn: conn, user: user, token: token} do
    {:ok, lv, _html} = live(conn, ~p"/users/confirm/#{token}")

    assert has_element?(lv, "#confirmation_form")
    refute Accounts.get_user!(user.id).confirmed_at
  end

  test "confirma no clique e leva ao login", %{conn: conn, user: user, token: token} do
    {:ok, lv, _html} = live(conn, ~p"/users/confirm/#{token}")

    {:ok, conn} =
      lv
      |> form("#confirmation_form")
      |> render_submit()
      |> follow_redirect(conn, ~p"/users/log-in")

    assert Phoenix.Flash.get(conn.assigns.flash, :info) =~ "E-mail confirmado"
    assert Accounts.get_user!(user.id).confirmed_at
  end

  test "avisa quando o link não vale mais", %{conn: conn, user: user} do
    {:ok, lv, _html} = live(conn, ~p"/users/confirm/invalido")

    {:ok, conn} =
      lv
      |> form("#confirmation_form")
      |> render_submit()
      |> follow_redirect(conn, ~p"/users/log-in")

    assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Esse link não vale mais"
    refute Accounts.get_user!(user.id).confirmed_at
  end
end
