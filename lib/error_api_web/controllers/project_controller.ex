defmodule ErrorApiWeb.ProjectController do
  use ErrorApiWeb, :controller
  alias ErrorApi.Projects
  alias ErrorApi.Projects.Project
  action_fallback ErrorApiWeb.FallbackController

  def index(conn, params) do
    result = Projects.list_projects(params)
    render(conn, :index, result)
  end

  def create(conn, %{"project" => project_params}) do
    with {:ok, %Project{} = project} <- Projects.create_project(project_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/projects/#{project.id}")
      |> render(:show, project: project)
    end
  end

  def show(conn, %{"id" => id}) do
    project = Projects.get_project!(id)
    render(conn, :show, project: project)
  end
  def update(conn, %{"id" => id, "project" => project_params}) do
    project = Projects.get_project!(id)
    with {:ok, %Project{} = project} <- Projects.update_project(project, project_params) do
      render(conn, :show, project: project)
    end
  end

  def delete(conn, %{"id" => id}) do
    project = Projects.get_project!(id)
    with {:ok, %Project{}} <- Projects.delete_project(project) do
      send_resp(conn, :no_content, "")
    end
  end

  def hard_delete(conn, %{"id" => id}) do
  project = Projects.get_project!(id)

  case Projects.hard_delete_project(project) do
    {:ok, %Project{}} ->
      send_resp(conn, :no_content, "")
    {:error, reason} ->
      conn
      |> put_status(:unprocessable_entity)
      |> json(%{
        message: "Cannot delete project: this project is currently in use by error messages",
        error: inspect(reason)
      })
  end
end

def export_csv(conn, _params) do
    csv_data = Projects.export_projects_to_csv()

    conn
    |> put_resp_header("content-type", "text/csv; charset=utf-8")
    |> put_resp_header("content-disposition", ~s(attachment; filename="projects_#{Date.utc_today()}.csv"))
    |> send_resp(200, csv_data)
  end

  def import_csv(conn, _params) do
    case get_csv_content(conn) do
      {:ok, csv_content} ->
        case Projects.import_projects_from_csv(csv_content) do
          {:ok, success_count, failure_count, errors} ->
            response = %{
              message: "CSV import completed",
              success_count: success_count,
              failure_count: failure_count,
              total_processed: success_count + failure_count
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

  # Private helper function to extract CSV content
  defp get_csv_content(conn) do
    case conn.params do
      %{"file" => %Plug.Upload{path: path}} ->
        # Handle file upload
        case File.read(path) do
          {:ok, content} -> {:ok, content}
          {:error, reason} -> {:error, "Failed to read uploaded file: #{reason}"}
        end

      %{"csv_content" => csv_content} when is_binary(csv_content) ->
        # Handle direct CSV content in params
        {:ok, csv_content}

      _ ->
        # Try to read raw body as CSV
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
