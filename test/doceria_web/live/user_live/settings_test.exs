defmodule DoceriaWeb.UserLive.SettingsTest do
  use DoceriaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Doceria.AccountsFixtures

  alias Doceria.Accounts

  describe "acesso" do
    test "mostra a página para quem entrou há pouco", %{conn: conn} do
      {:ok, lv, _html} = conn |> log_in_user(user_fixture()) |> live(~p"/users/settings")

      assert has_element?(lv, "#email_form")
      assert has_element?(lv, "#password_form")
      assert has_element?(lv, "#logout")
    end

    test "manda para o login quem não entrou", %{conn: conn} do
      assert {:error, {:redirect, %{to: "/users/log-in", flash: flash}}} =
               live(conn, ~p"/users/settings")

      assert flash["error"] == "Entre na sua conta para ver esta página."
    end

    test "pede a senha de novo se o login foi há muito tempo", %{conn: conn} do
      conn =
        log_in_user(conn, user_fixture(),
          token_authenticated_at: DateTime.add(DateTime.utc_now(:second), -11, :minute)
        )

      assert {:error, {:redirect, %{to: "/users/log-in", flash: flash}}} =
               live(conn, ~p"/users/settings")

      assert flash["error"] =~ "entre de novo"
    end
  end

  describe "troca de e-mail" do
    setup %{conn: conn} do
      user = user_fixture()
      %{conn: log_in_user(conn, user), user: user}
    end

    test "manda o link para o novo e-mail", %{conn: conn, user: user} do
      {:ok, lv, _html} = live(conn, ~p"/users/settings")
      new_email = unique_user_email()

      html =
        lv
        |> form("#email_form", user: %{email: new_email})
        |> render_submit()

      assert html =~ "Mandei um link para o novo e-mail"
      assert Accounts.get_user_by_email(user.email)
    end

    test "o link troca o e-mail", %{conn: conn, user: user} do
      new_email = unique_user_email()

      token =
        extract_user_token(fn url ->
          Accounts.deliver_user_update_email_instructions(
            %{user | email: new_email},
            user.email,
            url
          )
        end)

      {:error, redirect} = live(conn, ~p"/users/settings/confirm-email/#{token}")

      assert {:live_redirect, %{to: "/users/settings", flash: %{"info" => "E-mail trocado."}}} =
               redirect

      assert Accounts.get_user_by_email(new_email)
    end
  end

  describe "troca de senha" do
    setup %{conn: conn} do
      user = user_fixture()
      %{conn: log_in_user(conn, user), user: user}
    end

    test "valida e envia para o controller", %{conn: conn, user: user} do
      {:ok, lv, _html} = live(conn, ~p"/users/settings")

      html =
        lv
        |> element("#password_form")
        |> render_change(user: %{"password" => "curta"})

      assert html =~ "deve ter pelo menos 8 caracteres"

      form =
        form(lv, "#password_form", %{
          "user" => %{
            "email" => user.email,
            "password" => "senha nova 123",
            "password_confirmation" => "senha nova 123"
          }
        })

      render_submit(form)
      new_conn = follow_trigger_action(form, conn)

      assert redirected_to(new_conn) == ~p"/users/settings"
      assert Accounts.get_user_by_email_and_password(user.email, "senha nova 123")
    end
  end
end
