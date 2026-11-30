defmodule Doceria.Catalog.Slug do
  @moduledoc """
  Gera slugs a partir do nome quando o slug não é informado.
  """
  import Ecto.Changeset

  @format ~r/^[a-z0-9]+(?:-[a-z0-9]+)*$/

  def put_and_validate(changeset) do
    changeset
    |> maybe_generate()
    |> validate_required([:slug])
    |> validate_format(:slug, @format, message: "use apenas letras minúsculas, números e hífens")
  end

  def slugify(text) do
    text
    |> String.normalize(:nfd)
    |> String.replace(~r/\p{Mn}/u, "")
    |> String.downcase()
    |> String.replace(~r/[^a-z0-9]+/, "-")
    |> String.trim("-")
  end

  defp maybe_generate(changeset) do
    case {get_field(changeset, :slug), get_change(changeset, :name)} do
      {nil, name} when is_binary(name) -> put_change(changeset, :slug, slugify(name))
      _ -> changeset
    end
  end
end
