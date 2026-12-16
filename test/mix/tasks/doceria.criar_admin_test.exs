defmodule Mix.Tasks.Doceria.CriarAdminTest do
  use Doceria.DataCase, async: true

  import ExUnit.CaptureIO
  import Doceria.AccountsFixtures

  alias Doceria.Accounts
  alias Mix.Tasks.Doceria.CriarAdmin

  test "cria o admin e mostra a senha gerada" do
    email = unique_user_email()

    output = capture_io(fn -> CriarAdmin.run([email, "--nome", "Marília"]) end)

    assert output =~ "Administrador criado: #{email}"
    [_, password] = Regex.run(~r/Senha: (\S+)/, output)
    assert %{role: :admin} = Accounts.get_user_by_email_and_password(email, password)
  end

  test "usa a senha informada" do
    email = unique_user_email()

    capture_io(fn ->
      CriarAdmin.run([email, "--nome", "Marília", "--senha", "senha do admin"])
    end)

    assert Accounts.get_user_by_email_and_password(email, "senha do admin")
  end

  test "promove uma conta existente" do
    user = user_fixture()

    output = capture_io(fn -> CriarAdmin.run([user.email]) end)

    assert output =~ "agora é administrador"
    assert Accounts.get_user!(user.id).role == :admin
  end

  test "sai com erro quando os dados são inválidos" do
    capture_io(:stderr, fn ->
      assert catch_exit(CriarAdmin.run(["sem-arroba", "--nome", "X"])) == {:shutdown, 1}
    end)
  end

  test "explica o uso quando falta o e-mail" do
    assert_raise Mix.Error, ~r/Uso: mix doceria.criar_admin/, fn -> CriarAdmin.run([]) end
  end
end
