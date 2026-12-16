# This file is responsible for configuring your application
# and its dependencies with the aid of the Config module.
#
# This configuration file is loaded before any dependency and
# is restricted to this project.

# General application configuration
import Config

config :doceria, :scopes,
  user: [
    default: true,
    module: Doceria.Accounts.Scope,
    assign_key: :current_scope,
    access_path: [:user, :id],
    schema_key: :user_id,
    schema_type: :id,
    schema_table: :users,
    test_data_fixture: Doceria.AccountsFixtures,
    test_setup_helper: :register_and_log_in_user
  ]

config :doceria,
  ecto_repos: [Doceria.Repo],
  generators: [timestamp_type: :utc_datetime]

# Dados públicos da loja exibidos no site.
# ATENÇÃO: contato, Instagram, fornada e prazo são placeholders até termos os reais.
config :doceria, :store,
  name: "Sequilhos da Marília",
  tagline: "Biscoitinhos de polvilho feitos à mão em Brasília",
  whatsapp: "(61) 99603-7363",
  email: "sequilhosdamarilia@gmail.com",
  instagram: "sequilhosdamarilia",
  cnpj: "36.799.836/0001-45",
  city: "Brasília, DF",
  # Status do topo: true mostra "Encomendas abertas"; false mostra a próxima fornada
  orders_open: true,
  next_batch: "segunda",
  order_deadline: "Fornadas para entregas às segundas-feiras",
  # Formas de pagamento exibidas no site, em texto (sem bandeiras), na ordem
  payment_methods: ["Pix", "cartão de crédito", "cartão de débito"]

# O site é em português: mensagens de erro dos formulários vêm de
# priv/gettext/pt_BR/LC_MESSAGES/errors.po
config :doceria, DoceriaWeb.Gettext, default_locale: "pt_BR"

# Configure the endpoint
config :doceria, DoceriaWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [html: DoceriaWeb.ErrorHTML, json: DoceriaWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: Doceria.PubSub,
  live_view: [signing_salt: "B+XWjAa4"]

# Configure LiveView
config :phoenix_live_view,
  # the attribute set on all root tags. Used for Phoenix.LiveView.ColocatedCSS.
  root_tag_attribute: "phx-r"

# Configure the mailer
#
# By default it uses the "Local" adapter which stores the emails
# locally. You can see the emails in your browser, at "/dev/mailbox".
#
# For production it's recommended to configure a different adapter
# at the `config/runtime.exs`.
config :doceria, Doceria.Mailer, adapter: Swoosh.Adapters.Local

# Configure esbuild (the version is required)
config :esbuild,
  version: "0.25.4",
  doceria: [
    args:
      ~w(js/app.js --bundle --target=es2022 --outdir=../priv/static/assets/js --external:/fonts/* --external:/images/* --alias:@=.),
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => [Path.expand("../deps", __DIR__), Mix.Project.build_path()]}
  ]

# Configure tailwind (the version is required)
config :tailwind,
  version: "4.3.3",
  doceria: [
    args: ~w(
      --input=assets/css/app.css
      --output=priv/static/assets/css/app.css
    ),
    cd: Path.expand("..", __DIR__),
    env: %{"NODE_PATH" => [Path.expand("../deps", __DIR__), Mix.Project.build_path()]}
  ]

# Configure Elixir's Logger
config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
