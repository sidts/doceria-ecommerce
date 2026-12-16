defmodule Doceria.Release do
  @moduledoc """
  Tarefas para rodar em produção, onde não há Mix (release):

      bin/doceria eval 'Doceria.Release.migrate()'
      bin/doceria eval 'Doceria.Release.create_admin("marilia@exemplo.com", "Marília")'
  """
  @app :doceria

  @doc "Roda as migrations pendentes."
  def migrate do
    load_app()

    for repo <- repos() do
      {:ok, _, _} = Ecto.Migrator.with_repo(repo, &Ecto.Migrator.run(&1, :up, all: true))
    end
  end

  @doc """
  Cria o administrador (ou promove a conta que já existe com o e-mail) e
  imprime o resultado. Sem senha, gera uma e mostra uma única vez.
  """
  def create_admin(email, name, password \\ nil) do
    load_app()
    {:ok, _} = Application.ensure_all_started(@app)

    %{email: email, name: name}
    |> maybe_put_password(password)
    |> Doceria.Accounts.create_or_promote_admin()
    |> report()
  end

  @doc false
  def report({:ok, :promoted, user}) do
    IO.puts("#{user.email} agora é administrador.")
    {:ok, user}
  end

  def report({:ok, :created, user, password}) do
    IO.puts("""
    Administrador criado: #{user.email}
    Senha: #{password}

    Guarde a senha e troque-a em "Dados de acesso" no primeiro login.
    """)

    {:ok, user}
  end

  def report({:error, changeset}) do
    errors =
      Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
        Regex.replace(~r"%{(\w+)}", msg, fn _, key ->
          opts |> Keyword.get(String.to_existing_atom(key), key) |> to_string()
        end)
      end)

    IO.puts(:stderr, "Não foi possível criar o administrador: #{inspect(errors)}")
    {:error, changeset}
  end

  defp maybe_put_password(attrs, nil), do: attrs
  defp maybe_put_password(attrs, password), do: Map.put(attrs, :password, password)

  defp repos, do: Application.fetch_env!(@app, :ecto_repos)

  defp load_app, do: Application.load(@app)
end
