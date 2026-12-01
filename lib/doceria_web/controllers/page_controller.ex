defmodule DoceriaWeb.PageController do
  use DoceriaWeb, :controller

  alias Doceria.Catalog

  def home(conn, _params) do
    render(conn, :home, products: Catalog.list_menu_products())
  end
end
