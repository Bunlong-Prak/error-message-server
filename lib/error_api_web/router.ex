defmodule ErrorApiWeb.Router do
  use ErrorApiWeb, :router

  pipeline :api do
    plug :accepts, ["json", "csv"]
  end

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_flash
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  scope "/api", ErrorApiWeb do
    pipe_through :api

     get "/projects/export_csv", ProjectController, :export_csv
    post "/projects/import_csv", ProjectController, :import_csv
    delete "/projects/:id/hard", ProjectController, :hard_delete

    resources "/projects", ProjectController, except: [:new, :edit]

    post "/error_messages/import_csv", ErrorMessageController, :import_csv
    get "/error_messages/export_csv", ErrorMessageController, :export_csv
    get "/error_messages/metadata", ErrorMessageController, :metadata

    delete "/error_messages/:id/hard", ErrorMessageController, :hard_delete

    resources "/error_messages", ErrorMessageController, except: [:new, :edit]
  end

  if Application.compile_env(:error_api, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through [:browser]

      live_dashboard "/dashboard", metrics: ErrorApiWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end
