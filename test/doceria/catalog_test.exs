defmodule Doceria.CatalogTest do
  use Doceria.DataCase, async: true

  import Doceria.CatalogFixtures

  alias Doceria.Catalog
  alias Doceria.Catalog.{Category, Product, ProductVariant, Slug}

  describe "slug" do
    test "remove acentos e caracteres especiais" do
      assert Slug.slugify("Pão de Mel & Café!") == "pao-de-mel-cafe"
    end

    test "é gerado a partir do nome quando não informado" do
      assert {:ok, %Category{slug: "bolos-caseiros"}} =
               Catalog.create_category(%{name: "Bolos Caseiros"})
    end

    test "precisa ser único" do
      category_fixture(%{name: "Tortas"})
      assert {:error, changeset} = Catalog.create_category(%{name: "Tortas"})
      assert "has already been taken" in errors_on(changeset).slug
    end
  end

  describe "produtos" do
    test "exige categoria e pelo menos um tamanho" do
      changeset = Product.changeset(%Product{}, %{name: "X"})

      assert %{category_id: ["can't be blank"], variants: ["cadastre pelo menos um tamanho"]} =
               errors_on(changeset)
    end

    test "create_product/1 cria o sabor com os tamanhos, na ordem do cardápio" do
      product = product_fixture(%{name: "Tradicional", variants: Enum.reverse(three_sizes())})

      assert Enum.map(product.variants, & &1.weight_grams) == [60, 200, 350]
      assert product.category
    end

    test "list_active_products/0 ignora produtos inativos" do
      ativo = product_fixture(%{name: "Brigadeiro"})
      product_fixture(%{name: "Fora de linha", active: false})

      assert [%Product{id: id}] = Catalog.list_active_products()
      assert id == ativo.id
    end

    test "list_featured_products/1 traz só ativos em destaque, respeitando o limite" do
      for n <- 1..3, do: product_fixture(%{name: "Destaque #{n}", featured: true})
      product_fixture(%{name: "Comum"})
      product_fixture(%{name: "Inativo", featured: true, active: false})

      assert length(Catalog.list_featured_products(10)) == 3
      assert length(Catalog.list_featured_products(2)) == 2
    end

    test "list_menu_products/0 mantém a ordem de cadastro e inclui esgotados" do
      primeiro = product_fixture(%{name: "Tradicional"})
      segundo = product_fixture(%{name: "Goiabinha", stock: 0})
      product_fixture(%{name: "Inativo", active: false})

      assert Enum.map(Catalog.list_menu_products(), & &1.id) == [primeiro.id, segundo.id]
    end

    test "get_active_product_by_slug!/1 não encontra produto inativo" do
      product_fixture(%{name: "Escondido", active: false})

      assert_raise Ecto.NoResultsError, fn ->
        Catalog.get_active_product_by_slug!("escondido")
      end
    end

    test "in_stock?/1 olha o estoque dos tamanhos ativos" do
      assert Product.in_stock?(product_fixture(%{variants: three_sizes({0, 0, 1})}))
      refute Product.in_stock?(product_fixture(%{variants: three_sizes({0, 0, 0})}))

      refute Product.in_stock?(
               product_fixture(%{variants: [variant_attrs(%{stock: 5, active: false})]})
             )
    end
  end

  describe "tamanhos do pote" do
    test "validam peso, preço e estoque" do
      changeset =
        ProductVariant.changeset(%ProductVariant{}, %{
          name: "Médio",
          weight_grams: 0,
          price_cents: 0,
          stock: -1
        })

      assert %{weight_grams: [_], price_cents: [_], stock: [_]} = errors_on(changeset)
    end

    test "não repetem o peso no mesmo sabor" do
      assert {:error, changeset} =
               Catalog.create_product(%{
                 name: "Repetido",
                 category_id: category_fixture().id,
                 variants: [variant_attrs(), variant_attrs(%{name: "Outro"})]
               })

      assert %{variants: [_, %{weight_grams: ["já existe um tamanho com esse peso"]}]} =
               errors_on(changeset)
    end

    test "weight_label/1 escreve o peso com espaço" do
      assert ProductVariant.weight_label(%ProductVariant{weight_grams: 200}) == "200 g"
    end

    test "default_variant/1 marca o pote do meio" do
      product = product_fixture(%{variants: three_sizes()})
      assert Product.default_variant(product).weight_grams == 200
    end

    test "default_variant/1 pula para o primeiro com estoque se o médio acabou" do
      product = product_fixture(%{variants: three_sizes({0, 0, 4})})
      assert Product.default_variant(product).weight_grams == 350
    end

    test "default_variant/1 fica no médio quando tudo acabou" do
      product = product_fixture(%{variants: three_sizes({0, 0, 0})})
      assert Product.default_variant(product).weight_grams == 200
    end

    test "default_variant/1 ignora tamanhos inativos" do
      [p, m, g] = three_sizes()
      product = product_fixture(%{variants: [p, Map.put(m, :active, false), g]})
      assert Product.default_variant(product).weight_grams == 60
    end

    test "selected_variant/2 aceita só tamanho ativo, com estoque e do próprio sabor" do
      product = product_fixture(%{variants: three_sizes({5, 5, 0})})
      [pequeno, _medio, grande] = product.variants
      outro = product_fixture()

      assert Product.selected_variant(product, pequeno.id).id == pequeno.id
      assert Product.selected_variant(product, "#{pequeno.id}").id == pequeno.id
      # esgotado, de outro sabor ou inválido: volta ao padrão (médio)
      assert Product.selected_variant(product, grande.id).weight_grams == 200
      assert Product.selected_variant(product, hd(outro.variants).id).weight_grams == 200
      assert Product.selected_variant(product, "abc").weight_grams == 200
    end

    test "get_active_product/1 traz o sabor com os tamanhos" do
      product = product_fixture(%{variants: three_sizes()})
      assert %Product{variants: [_, _, _]} = Catalog.get_active_product(product.id)
      refute Catalog.get_active_product(-1)
    end
  end

  describe "list_catalog/1" do
    setup do
      sequilhos = category_fixture(%{name: "Sequilhos"})
      kits = category_fixture(%{name: "Kits"})

      tradicional = product_fixture(%{name: "Tradicional", category_id: sequilhos.id})

      chocolate =
        product_fixture(%{name: "Chocolate Branco com Avelã", category_id: sequilhos.id})

      kit = product_fixture(%{name: "Kit Presente", category_id: kits.id})
      product_fixture(%{name: "Inativo", active: false, category_id: sequilhos.id})

      %{tradicional: tradicional, chocolate: chocolate, kit: kit}
    end

    defp names(result), do: Enum.map(result.entries, & &1.name)

    test "lista os ativos na ordem do cardápio, com os tamanhos" do
      result = Catalog.list_catalog()

      assert names(result) == ["Tradicional", "Chocolate Branco com Avelã", "Kit Presente"]
      assert result.total == 3
      assert %{page: 1, total_pages: 1} = result
      assert Enum.all?(result.entries, &is_list(&1.variants))
    end

    test "filtra por categoria" do
      assert names(Catalog.list_catalog(categoria: "kits")) == ["Kit Presente"]
      assert Catalog.list_catalog(categoria: "nao-existe").total == 0
      assert Catalog.list_catalog(categoria: "").total == 3
    end

    test "busca pelo nome sem diferenciar maiúsculas nem acentos" do
      assert names(Catalog.list_catalog(busca: "avela")) == ["Chocolate Branco com Avelã"]
      assert names(Catalog.list_catalog(busca: "  TRADI ")) == ["Tradicional"]
      assert Catalog.list_catalog(busca: "   ").total == 3
    end

    test "trata % e _ da busca como texto" do
      assert Catalog.list_catalog(busca: "%").total == 0
      assert Catalog.list_catalog(busca: "_").total == 0
    end

    test "combina categoria e busca" do
      assert Catalog.list_catalog(categoria: "kits", busca: "tradicional").total == 0
      assert names(Catalog.list_catalog(categoria: "sequilhos", busca: "tra")) == ["Tradicional"]
    end

    test "pagina e corrige página fora do intervalo" do
      page2 = Catalog.list_catalog(por_pagina: 2, pagina: 2)
      assert names(page2) == ["Kit Presente"]
      assert %{page: 2, total_pages: 2, total: 3} = page2

      assert Catalog.list_catalog(por_pagina: 2, pagina: 99).page == 2
      assert Catalog.list_catalog(por_pagina: 2, pagina: -1).page == 1
    end

    test "list_categories_with_products/0 traz só categorias com sabor ativo" do
      category_fixture(%{name: "Vazia"})
      assert Enum.map(Catalog.list_categories_with_products(), & &1.name) == ["Kits", "Sequilhos"]
    end
  end
end
