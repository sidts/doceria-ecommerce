defmodule Doceria.CatalogTest do
  use Doceria.DataCase, async: true

  import Doceria.CatalogFixtures

  alias Doceria.Catalog
  alias Doceria.Catalog.{Category, Product, Slug}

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
    test "exige preço positivo e estoque não negativo" do
      changeset = Product.changeset(%Product{}, %{name: "X", price_cents: 0, stock: -1})

      assert %{price_cents: [_], stock: [_], category_id: ["can't be blank"]} =
               errors_on(changeset)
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

    test "in_stock?/1" do
      assert Product.in_stock?(%Product{stock: 1})
      refute Product.in_stock?(%Product{stock: 0})
    end
  end
end
