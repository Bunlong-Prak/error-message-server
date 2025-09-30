defmodule ErrorApi.Repo do
  use Ecto.Repo,
    otp_app: :error_api,
    adapter: Ecto.Adapters.Postgres
end
