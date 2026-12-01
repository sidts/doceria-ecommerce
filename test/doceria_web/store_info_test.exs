defmodule DoceriaWeb.StoreInfoTest do
  use ExUnit.Case, async: false

  alias DoceriaWeb.StoreInfo

  setup do
    original = Application.fetch_env!(:doceria, :store)
    on_exit(fn -> Application.put_env(:doceria, :store, original) end)
    %{original: original}
  end

  defp with_methods(original, methods) do
    Application.put_env(:doceria, :store, Keyword.put(original, :payment_methods, methods))
  end

  test "payment_methods_text/0 lista em texto corrido", %{original: original} do
    with_methods(original, ["Pix"])
    assert StoreInfo.payment_methods_text() == "Pix"

    with_methods(original, ["Pix", "cartão de crédito"])
    assert StoreInfo.payment_methods_text() == "Pix ou cartão de crédito"

    with_methods(original, ["Pix", "cartão de crédito", "cartão de débito"])
    assert StoreInfo.payment_methods_text() == "Pix, cartão de crédito ou cartão de débito"
  end

  test "whatsapp_url/1 inclui a mensagem codificada" do
    assert StoreInfo.whatsapp_url("Oi!") =~ "?text=Oi%21"
  end
end
