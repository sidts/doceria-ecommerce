defmodule DoceriaWeb.UserLive.ResetPasswordTest do
  use DoceriaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Doceria.AccountsFixtures

  alias Doceria.Accounts

  describe "esqueci a senha" do
    test "manda o link para quem tem conta", %{conn: conn} do
      user = user_fixture()
      {:ok, lv, _html} = live(conn, ~p"/users/reset-password")

      {:ok, _lv, html} =
        lv
        |> form("#reset_password_form", user: %{email: user.email})
        |> render_submit()
        |> follow_redirect(conn, ~p"/users/log-in")

      assert html =~ "Se esse e-mail tiver conta"
      assert Doceria.Repo.get_by(Accounts.UserToken, user_id: user.id, context: "reset_password")
    end

    test "responde igual para e-mail sem conta", %{conn: conn} do
      {:ok, lv, _html} = live(conn, ~p"/users/reset-password")

      {:ok, _lv, html} =
        lv
        |> form("#reset_password_form", user: %{email: "ninguem@example.com"})
        |> render_submit()
        |> follow_redirect(conn, ~p"/users/log-in")

      assert html =~ "Se esse e-mail tiver conta"
      assert Doceria.Repo.all(Accounts.UserToken) == []
    end
  end

  describe "senha nova" do
    setup do
      user = user_fixture()

      token =
        extract_user_token(fn url ->
          Accounts.deliver_user_reset_password_instructions(user, url)
        end)

      %{user: user, token: token}
    end

    test "link inválido volta para o pedido de link", %{conn: conn} do
      assert {:error, {:live_redirect, %{to: "/users/reset-password", flash: flash}}} =
               live(conn, ~p"/users/reset-password/invalido")

      assert flash["error"] =~ "Esse link não vale mais"
    end

    test "valida a senha ao digitar", %{conn: conn, token: token} do
      {:ok, lv, _html} = live(conn, ~p"/users/reset-password/#{token}")

      html =
        lv
        |> element("#new_password_form")
        |> render_change(user: %{"password" => "curta", "password_confirmation" => "outra"})

      assert html =~ "deve ter pelo menos 8 caracteres"
      assert html =~ "as senhas não conferem"
    end

    test "salva a senha nova e leva ao login", %{conn: conn, user: user, token: token} do
      {:ok, lv, _html} = live(conn, ~p"/users/reset-password/#{token}")

      {:ok, _lv, html} =
        lv
        |> form("#new_password_form",
          user: %{password: "senha nova 123", password_confirmation: "senha nova 123"}
        )
        |> render_submit()
        |> follow_redirect(conn, ~p"/users/log-in")

      assert html =~ "Senha nova salva"
      assert Accounts.get_user_by_email_and_password(user.email, "senha nova 123")
    end
  end
end
