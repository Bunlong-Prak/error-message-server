defmodule ErrorApiWeb.ErrorMessageController do
  use ErrorApiWeb, :controller
  alias ErrorApi.Errors
  alias ErrorApi.Errors.ErrorMessage
  alias ErrorApi.Projects

  action_fallback ErrorApiWeb.FallbackController

  def index(conn, params) do
    result = Errors.list_error_messages(params)
    render(conn, :index, result)
  end

  def create(conn, %{"error_message" => error_message_params}) do
    with {:ok, %ErrorMessage{} = error_message} <- Errors.create_error_message(error_message_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/error_messages/#{error_message.id}")
      |> render(:show, error_message: error_message)
    end
  end

  def show(conn, %{"id" => id}) do
    error_message = Errors.get_error_message!(id)
    render(conn, :show, error_message: error_message)
  end

  def update(conn, %{"id" => id, "error_message" => error_message_params}) do
    error_message = Errors.get_error_message!(id)

    with {:ok, %ErrorMessage{} = error_message} <- Errors.update_error_message(error_message, error_message_params) do
      render(conn, :show, error_message: error_message)
    end
  end

  def delete(conn, %{"id" => id}) do
    error_message = Errors.get_error_message!(id)

    with {:ok, %ErrorMessage{}} <- Errors.delete_error_message(error_message) do
      send_resp(conn, :no_content, "")
    end
  end

  def hard_delete(conn, %{"id" => id}) do
    error_message = Errors.get_error_message!(id)

    with {:ok, %ErrorMessage{}} <- Errors.hard_delete_error_message(error_message) do
      send_resp(conn, :no_content, "")
    end
  end

  def metadata(conn, _params) do
    projects = Projects.list_projects(%{"active_only" => "true"})

    json(conn, %{
      supported_languages: ErrorMessage.supported_languages(),
      active_projects: Enum.map(projects.data, fn p -> %{id: p.id, name: p.name} end)
    })
  end

  def export_csv(conn, _params) do
    csv_data = Errors.export_error_messages_to_csv()

    conn
    |> put_resp_header("content-type", "text/csv; charset=utf-8")
    |> put_resp_header("content-disposition", ~s(attachment; filename="error_messages_#{Date.utc_today()}.csv"))
    |> send_resp(200, csv_data)
  end

  def import_csv(conn, _params) do
    case get_csv_content(conn) do
      {:ok, csv_content} ->
        case Errors.import_error_messages_from_csv(csv_content) do
          {:ok, success_count, failure_count, errors} ->
            response = %{
              message: "CSV import completed",
              success_count: success_count,
              failure_count: failure_count
            }

            response = if length(errors) > 0 do
              Map.put(response, :errors, errors)
            else
              response
            end

            status = if failure_count > 0, do: :accepted, else: :ok

            conn
            |> put_status(status)
            |> json(response)

          {:error, reason} ->
            conn
            |> put_status(:unprocessable_entity)
            |> json(%{
              message: "CSV import failed",
              error: reason
            })
        end

      {:error, reason} ->
        conn
        |> put_status(:bad_request)
        |> json(%{
          message: "Failed to read CSV content",
          error: reason
        })
    end
  end

  defp get_csv_content(conn) do
    case conn.params do
      %{"file" => %Plug.Upload{path: path}} ->
        case File.read(path) do
          {:ok, content} -> {:ok, content}
          {:error, reason} -> {:error, "Failed to read uploaded file: #{reason}"}
        end

      %{"csv_content" => csv_content} when is_binary(csv_content) ->
        {:ok, csv_content}

      _ ->
        case Plug.Conn.read_body(conn) do
          {:ok, body, _conn} when byte_size(body) > 0 ->
            {:ok, body}
          {:ok, "", _conn} ->
            {:error, "Empty request body"}
          {:error, reason} ->
            {:error, "Failed to read request body: #{inspect(reason)}"}
        end
    end
  end
end
