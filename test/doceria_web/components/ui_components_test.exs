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

  test "etiqueta de disponibilidade tem bolinha e texto" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <UIComponents.etiqueta variant="erva">Encomendas abertas</UIComponents.etiqueta>
      """)

    assert html =~ "Encomendas abertas"
    assert html =~ "bg-erva-clara"
    assert html =~ ~s(aria-hidden="true")
  end

  test "recado mostra texto e assinatura" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <UIComponents.recado assinatura="— Marília">feito com carinho</UIComponents.recado>
      """)

    assert html =~ "feito com carinho"
    assert html =~ "— Marília"
  end

  test "icone_marca aponta para o SVG da marca" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <UIComponents.icone_marca name="sacola" />
      """)

    assert html =~ "/images/marca/icones/sacola.svg"
  end

  test "section_heading mostra rótulo e subtítulo opcionais" do
    assigns = %{}

    html =
      rendered_to_string(~H"""
      <UIComponents.section_heading eyebrow="Cardápio" subtitle="Fornada de sexta">
        Sabores
      </UIComponents.section_heading>
      """)

    assert html =~ "Cardápio"
    assert html =~ "Sabores"
    assert html =~ "Fornada de sexta"
  end
end
