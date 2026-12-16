defmodule DoceriaWeb.UserLive.RegistrationTest do
  use DoceriaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Doceria.AccountsFixtures

  alias Doceria.Accounts

  test "mostra o formulário de cadastro", %{conn: conn} do
    {:ok, lv, _html} = live(conn, ~p"/users/register")

    assert has_element?(lv, "#registration_form")
    assert has_element?(lv, "#registration_form input[name='user[name]']")
    assert has_element?(lv, "#registration_form input[name='user[phone]']")
    assert has_element?(lv, "#registration_form input[name='user[password]']")
  end

  test "quem já entrou vai para a página inicial", %{conn: conn} do
    assert {:error, {:redirect, %{to: "/"}}} =
             conn |> log_in_user(user_fixture()) |> live(~p"/users/register")
  end

  test "valida ao digitar, com mensagens em português", %{conn: conn} do
    {:ok, lv, _html} = live(conn, ~p"/users/register")

    html =
      lv
      |> element("#registration_form")
      |> render_change(user: %{"email" => "sem arroba", "password" => "curta"})

    assert html =~ "deve ser um e-mail válido"
    assert html =~ "deve ter pelo menos 8 caracteres"
  end

  test "cadastra, manda o link de confirmação e leva ao login", %{conn: conn} do
    {:ok, lv, _html} = live(conn, ~p"/users/register")
    email = unique_user_email()

    {:ok, _lv, html} =
      lv
      |> form("#registration_form", user: valid_user_attributes(email: email))
      |> render_submit()
      |> follow_redirect(conn, ~p"/users/log-in")

    assert html =~ "Conta criada!"

    user = Accounts.get_user_by_email(email)
    refute user.confirmed_at
    assert Doceria.Repo.get_by(Accounts.UserToken, user_id: user.id, context: "confirm")
  end

  test "avisa quando o e-mail já tem conta", %{conn: conn} do
    user = user_fixture()
    {:ok, lv, _html} = live(conn, ~p"/users/register")

    html =
      lv
      |> form("#registration_form", user: valid_user_attributes(email: user.email))
      |> render_submit()

    assert html =~ "já está em uso"
  end
end
