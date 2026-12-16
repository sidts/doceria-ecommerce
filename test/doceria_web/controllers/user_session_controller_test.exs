defmodule DoceriaWeb.UserSessionControllerTest do
  use DoceriaWeb.ConnCase, async: true

  import Doceria.AccountsFixtures

  alias Doceria.Accounts

  setup do
    %{user: user_fixture()}
  end

  describe "POST /users/log-in" do
    test "entra com e-mail e senha certos", %{conn: conn, user: user} do
      conn =
        post(conn, ~p"/users/log-in", %{
          "user" => %{"email" => user.email, "password" => valid_user_password()}
        })

      assert get_session(conn, :user_token)
      assert redirected_to(conn) == ~p"/"

      # O topo passa a mostrar "Minha conta" e "Sair"
      html = conn |> get(~p"/") |> html_response(200)
      assert html =~ ~p"/users/settings"
      assert html =~ ~p"/users/log-out"
    end

    test "grava o cookie de lembrar de mim", %{conn: conn, user: user} do
      conn =
        post(conn, ~p"/users/log-in", %{
          "user" => %{
            "email" => user.email,
            "password" => valid_user_password(),
            "remember_me" => "true"
          }
        })

      assert conn.resp_cookies["_doceria_web_user_remember_me"]
      assert redirected_to(conn) == ~p"/"
    end

    test "volta para a página que pediu login", %{conn: conn, user: user} do
      conn =
        conn
        |> init_test_session(user_return_to: "/destino")
        |> post(~p"/users/log-in", %{
          "user" => %{"email" => user.email, "password" => valid_user_password()}
        })

      assert redirected_to(conn) == "/destino"
    end

    test "recusa senha errada sem dizer se o e-mail existe", %{conn: conn, user: user} do
      conn =
        post(conn, ~p"/users/log-in", %{
          "user" => %{"email" => user.email, "password" => "senha-errada"}
        })

      assert Phoenix.Flash.get(conn.assigns.flash, :error) == "E-mail ou senha incorretos."
      assert redirected_to(conn) == ~p"/users/log-in"
      refute get_session(conn, :user_token)
    end

    test "não deixa entrar sem confirmar o e-mail e manda um link novo", %{conn: conn} do
      user = unconfirmed_user_fixture()

      conn =
        post(conn, ~p"/users/log-in", %{
          "user" => %{"email" => user.email, "password" => valid_user_password()}
        })

      refute get_session(conn, :user_token)
      assert redirected_to(conn) == ~p"/users/log-in"
      assert Phoenix.Flash.get(conn.assigns.flash, :error) =~ "Falta confirmar seu e-mail"
      assert Doceria.Repo.get_by(Accounts.UserToken, user_id: user.id, context: "confirm")
    end
  end

  describe "POST /users/update-password" do
    setup %{user: user, conn: conn} do
      %{conn: log_in_user(conn, user)}
    end

    test "troca a senha e renova a sessão", %{conn: conn, user: user} do
      conn =
        post(conn, ~p"/users/update-password", %{
          "user" => %{
            "email" => user.email,
            "password" => "senha nova 123",
            "password_confirmation" => "senha nova 123"
          }
        })

      assert redirected_to(conn) == ~p"/users/settings"
      assert get_session(conn, :user_token)
      assert Phoenix.Flash.get(conn.assigns.flash, :info) == "Senha trocada."
      assert Accounts.get_user_by_email_and_password(user.email, "senha nova 123")
    end
  end

  describe "DELETE /users/log-out" do
    test "sai da conta", %{conn: conn, user: user} do
      conn = conn |> log_in_user(user) |> delete(~p"/users/log-out")
      assert redirected_to(conn) == ~p"/"
      refute get_session(conn, :user_token)
      assert Phoenix.Flash.get(conn.assigns.flash, :info) == "Você saiu da sua conta."
    end

    test "funciona mesmo sem estar logado", %{conn: conn} do
      conn = delete(conn, ~p"/users/log-out")
      assert redirected_to(conn) == ~p"/"
      refute get_session(conn, :user_token)
    end
  end
end
