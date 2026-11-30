defmodule Doceria.Repo do
  use Ecto.Repo,
    otp_app: :doceria,
    adapter: Ecto.Adapters.Postgres
end
