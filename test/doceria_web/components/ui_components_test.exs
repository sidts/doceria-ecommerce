defmodule DoceriaWeb.UIComponentsTest do
  use ExUnit.Case, async: true

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias DoceriaWeb.UIComponents

  describe "format_brl/1" do
    test "formata centavos como real" do
      assert UIComponents.format_brl(450) == "R$ 4,50"
      assert UIComponents.format_brl(5) == "R$ 0,05"
      assert UIComponents.format_brl(123_456_789) == "R$ 1.234.567,89"
    end
  end

  test "card renderiza título, conteúdo e ações" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <UIComponents.card image="/images/x.svg" image_alt="Bolo">
        <:title>Bolo de cenoura</:title>
        Massa fofinha
        <:actions>Comprar</:actions>
      </UIComponents.card>
      """)

    assert html =~ "Bolo de cenoura"
    assert html =~ "Massa fofinha"
    assert html =~ ~s(alt="Bolo")
    assert html =~ "Comprar"
  end

  test "section_heading mostra rótulo e subtítulo opcionais" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <UIComponents.section_heading eyebrow="Novidades" subtitle="Feitos hoje">
        Destaques
      </UIComponents.section_heading>
      """)

    assert html =~ "Novidades"
    assert html =~ "Destaques"
    assert html =~ "Feitos hoje"
  end
end
