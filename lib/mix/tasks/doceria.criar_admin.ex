defmodule Mix.Tasks.Doceria.CriarAdmin do
  @shortdoc "Cria o administrador da loja (ou promove uma conta existente)"

  @moduledoc """
  Cria o administrador da loja ou promove a admin a conta que já existe com
  o e-mail dado.

      mix doceria.criar_admin marilia@exemplo.com --nome "Marília"
      mix doceria.criar_admin marilia@exemplo.com --nome "Marília" --senha "uma senha forte"

  Sem `--senha`, gera uma senha aleatória e a mostra uma única vez. O nome é
  obrigatório para contas novas; ao promover, o nome da conta é mantido.

  Em produção (release, sem Mix), use `Doceria.Release.create_admin/3`.
  """
  use Mix.Task

  @requirements ["app.start"]

  @switches [nome: :string, senha: :string]

  @impl Mix.Task
  def run(args) do
    case OptionParser.parse(args, strict: @switches) do
      {opts, [email], []} ->
        %{email: email, name: opts[:nome]}
        |> put_password(opts[:senha])
        |> Doceria.Accounts.create_or_promote_admin()
        |> Doceria.Release.report()
        |> case do
          {:ok, _user} -> :ok
          {:error, _changeset} -> exit({:shutdown, 1})
        end

      _ ->
        Mix.raise(~s(Uso: mix doceria.criar_admin EMAIL --nome "Nome" [--senha SENHA]))
    end
  end

  defp put_password(attrs, nil), do: attrs
  defp put_password(attrs, password), do: Map.put(attrs, :password, password)
end
