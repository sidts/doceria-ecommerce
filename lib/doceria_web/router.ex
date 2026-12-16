defmodule DoceriaWeb.Router do
  use DoceriaWeb, :router

  import DoceriaWeb.UserAuth

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {DoceriaWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug :fetch_current_scope_for_user
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  # Other scopes may use custom stacks.
  # scope "/api", DoceriaWeb do
  #   pipe_through :api
  # end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  if Application.compile_env(:doceria, :dev_routes) do
    # If you want to use the LiveDashboard in production, you should put
    # it behind authentication and allow only admins to access it.
    # If your application does not have an admins-only section yet,
    # you can use Plug.BasicAuth to set up some basic authentication
    # as long as you are also using SSL (which you should anyway).
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: DoceriaWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end

  ## Área administrativa

  # Exige login (`require_authenticated_user`) e papel admin
  # (`require_admin_user`). Tem um live_session próprio para que navegar
  # entre o painel e a loja refaça as checagens de acesso.
  scope "/admin", DoceriaWeb.Admin do
    pipe_through [:browser, :require_authenticated_user, :require_admin_user]

    live_session :require_admin,
      on_mount: [
        {DoceriaWeb.UserAuth, :require_authenticated},
        {DoceriaWeb.UserAuth, :require_admin}
      ] do
      live "/", DashboardLive, :index
    end
  end

  ## Conta do cliente

  # Rotas que exigem login: o plug e o on_mount mandam quem não entrou para
  # a tela de login, guardando a página para voltar depois.
  scope "/", DoceriaWeb do
    pipe_through [:browser, :require_authenticated_user]

    live_session :require_authenticated_user,
      on_mount: [{DoceriaWeb.UserAuth, :require_authenticated}] do
      live "/users/settings", UserLive.Settings, :edit
      live "/users/settings/confirm-email/:token", UserLive.Settings, :confirm_email
    end

    post "/users/update-password", UserSessionController, :update_password
  end

  # Rotas abertas a todos (cardápio, cadastro, login, links do e-mail). Ficam num
  # live_session com o usuário atual, se houver, para o topo mostrar
  # "Minha conta" a quem já entrou.
  scope "/", DoceriaWeb do
    pipe_through [:browser]

    live_session :current_user,
      on_mount: [{DoceriaWeb.UserAuth, :mount_current_scope}] do
      live "/", HomeLive, :index
      live "/sabores", CatalogLive, :index
      live "/sabores/:slug", ProductLive, :show
      live "/users/register", UserLive.Registration, :new
      live "/users/log-in", UserLive.Login, :new
      live "/users/confirm/:token", UserLive.Confirmation, :new
      live "/users/reset-password", UserLive.ForgotPassword, :new
      live "/users/reset-password/:token", UserLive.ResetPassword, :edit
    end

    post "/users/log-in", UserSessionController, :create
    delete "/users/log-out", UserSessionController, :delete
  end
end
