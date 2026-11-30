defmodule DoceriaWeb.StoreInfo do
  @moduledoc """
  Dados públicos da loja (nome, contato, redes sociais), lidos de
  `config :doceria, :store`.
  """

  def get(key), do: Keyword.fetch!(Application.fetch_env!(:doceria, :store), key)

  def whatsapp_url do
    "https://wa.me/55" <> String.replace(get(:whatsapp), ~r/\D/, "")
  end

  def instagram_url, do: "https://instagram.com/" <> get(:instagram)
end
