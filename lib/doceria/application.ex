defmodule Doceria.Application do
  # See https://elixir.hexdocs.pm/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      DoceriaWeb.Telemetry,
      Doceria.Repo,
      {DNSCluster, query: Application.get_env(:doceria, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Doceria.PubSub},
      # Start a worker by calling: Doceria.Worker.start_link(arg)
      # {Doceria.Worker, arg},
      # Start to serve requests, typically the last entry
      DoceriaWeb.Endpoint
    ]

    # See https://elixir.hexdocs.pm/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: Doceria.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    DoceriaWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
