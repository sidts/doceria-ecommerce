defmodule Doceria.Repo.Migrations.EnableUnaccent do
  use Ecto.Migration

  # Busca do catálogo sem diferenciar acentos: "avela" encontra "Avelã".
  def change do
    execute "CREATE EXTENSION IF NOT EXISTS unaccent", "DROP EXTENSION IF EXISTS unaccent"
  end
end
