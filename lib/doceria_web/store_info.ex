defmodule DoceriaWeb.StoreInfo do
  @moduledoc """
  Dados públicos da loja (nome, contato, redes sociais, fornada), lidos de
  `config :doceria, :store`.
  """

  def get(key), do: Keyword.fetch!(Application.fetch_env!(:doceria, :store), key)

  @doc "Link do WhatsApp da loja, opcionalmente com a mensagem já escrita."
  def whatsapp_url(message \\ nil) do
    base = "https://wa.me/55" <> String.replace(get(:whatsapp), ~r/\D/, "")

    case message do
      nil -> base
      text -> base <> "?" <> URI.encode_query(%{"text" => text})
    end
  end

  def instagram_url, do: "https://instagram.com/" <> get(:instagram)
end
