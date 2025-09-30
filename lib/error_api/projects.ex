defmodule ErrorApi.Projects do
  @moduledoc """
  The Projects context.
  """

  import Ecto.Query, warn: false
  alias ErrorApi.Repo
  alias ErrorApi.Projects.Project
  alias ErrorApi.QueryBuilder

  @doc """
  Returns the list of projects with pagination and filtering.
  """
  def list_projects(params \\ %{}) do
    query = from(p in Project)

    # Apply custom filters
    query =
      query
      |> apply_is_active_filter(params)
      |> apply_name_filter(params)

    # Apply QueryBuilder filters and pagination
    filtered_query = QueryBuilder.query_params_to_query(params, query)

    # Get total count if requested (following company pattern)
    total = QueryBuilder.get_total_query(filtered_query, params)

    # Apply pagination (following company pattern)
    paginated_query = QueryBuilder.handle_page_pagination(filtered_query, params)

    data = Repo.all(paginated_query)

    %{
      data: data,
      total: total
    }
  end

  @doc """
  Gets a single project.
  """
  def get_project!(id), do: Repo.get!(Project, id)

  @doc """
  Creates a project.
  """
  def create_project(attrs \\ %{}) do
    %Project{}
    |> Project.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a project.
  """
  def update_project(%Project{} = project, attrs) do
    project
    |> Project.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a project (soft delete).
  """
  def delete_project(%Project{} = project) do
    update_project(project, %{is_active: false})
  end

  @doc """
  Hard deletes a project.
  """
#   def hard_delete_project(%Project{} = project) do
#     Repo.delete(project)
#   end
def hard_delete_project(%Project{} = project) do
  # Check if project has any error messages
  error_count = from(e in ErrorApi.Errors.ErrorMessage,
                    where: e.project_id == ^project.id,
                    select: count(e.id))
                |> Repo.one()

  if error_count > 0 do
    {:error, "Cannot delete project: this project is currently in use by #{error_count} error message(s)"}
  else
    Repo.delete(project)
  end
end
  @doc """
  Returns an `%Ecto.Changeset{}` for tracking project changes.
  """
  def change_project(%Project{} = project, attrs \\ %{}) do
    Project.changeset(project, attrs)
  end

  # Private functions for filtering
  defp apply_is_active_filter(query, %{"show_inactive" => "true"}), do: query

  defp apply_is_active_filter(query, %{"active_only" => "true"}) do
    query |> where([p], p.is_active == true)
  end

  defp apply_is_active_filter(query, %{"inactive_only" => "true"}) do
    query |> where([p], p.is_active == false)
  end

  defp apply_is_active_filter(query, _) do
    # Default: show all projects, but order by active status (active first)
    query |> order_by([p], desc: p.is_active, asc: p.name)
  end

  defp apply_name_filter(query, %{"name" => name}) when name != "" do
    where(query, [p], ilike(p.name, ^"%#{name}%"))
  end

  defp apply_name_filter(query, _), do: query

  def export_projects_to_csv do
    projects = Repo.all(Project)

    # Define CSV headers
    headers = ["Name", "Description", "Is Active"]

    # Map each project to a CSV row
    rows =
      Enum.map(projects, fn p ->
        [
          p.name || "",
          p.description || "",
          p.is_active ,
        ]
      end)

    # Prepend headers to rows and encode as CSV
    [headers | rows]
    |> NimbleCSV.RFC4180.dump_to_iodata()  # Specify the parser
  end

def import_projects_from_csv(csv_data) do
    # Parse CSV data with proper parser configuration
    parsed_csv =
      csv_data
      |> NimbleCSV.RFC4180.parse_string(skip_headers: false)

    case parsed_csv do
      [_headers | rows] ->
        results =
          Enum.map(rows, fn row ->
            case parse_csv_row(row) do
              {:ok, attrs} ->
                upsert_project(attrs)
              {:error, reason} ->
                {:error, reason}
            end
          end)

        # Return a summary of successful and failed operations
        successful = Enum.count(results, &match?({:ok, _}, &1))
        failed = Enum.count(results, &match?({:error, _}, &1))

        {:ok, successful, failed, extract_errors(results)}

      [] ->
        {:error, "Empty CSV data"}
    end
  end

  # Private helper functions for CSV import
  defp parse_csv_row(row) do
    case row do
      [name, description, is_active_str] ->
        with {:ok, is_active} <- parse_boolean(is_active_str) do
          attrs = %{
            name: String.trim(name),
            description: String.trim(description),
            is_active: is_active
          }

          {:ok, attrs}
        else
          {:error, reason} -> {:error, "Invalid row data: #{reason}"}
        end

      _ ->
        {:error, "Invalid number of columns, expected 3 columns: name, description, status"}
    end
  end

defp parse_boolean(str) do
  case String.downcase(String.trim(str)) do
    "true" -> {:ok, true}
    "false" -> {:ok, false}
    "1" -> {:ok, true}
    "0" -> {:ok, false}
    "active" -> {:ok, true}
    "inactive" -> {:ok, false}
    _ -> {:error, "Invalid boolean: #{str}"}
  end
end

  defp upsert_project(attrs) do
    # Try to find an existing project by name
    case Repo.get_by(Project, name: attrs.name) do
      %Project{} = existing_project ->
        # Update existing project
        existing_project
        |> Project.changeset(attrs)
        |> Repo.update()

      nil ->
        # Create new project
        %Project{}
        |> Project.changeset(attrs)
        |> Repo.insert()
    end
  end

  defp extract_errors(results) do
    results
    |> Enum.filter(&match?({:error, _}, &1))
    |> Enum.map(fn {:error, reason} -> reason end)
  end

end
