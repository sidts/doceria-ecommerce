defmodule DoceriaWeb.PageController do
  use DoceriaWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
