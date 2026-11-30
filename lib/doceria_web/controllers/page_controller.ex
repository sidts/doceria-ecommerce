defmodule DoceriaWeb.PageController do
  use DoceriaWeb, :controller

  alias Doceria.Catalog

  def home(conn, _params) do
    render(conn, :home,
      featured_products: Catalog.list_featured_products(4),
      categories: Catalog.list_categories()
    )
  end
end
