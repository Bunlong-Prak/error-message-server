defmodule ErrorApi.Errors do
  import Ecto.Query, warn: false
  alias ErrorApi.Repo
  alias ErrorApi.Errors.ErrorMessage
  alias ErrorApi.QueryBuilder
  # alias ErrorApi.Projects.Project

  def list_error_messages(params \\ %{}) do
    query = from(e in ErrorMessage)

    query =
      query
      |> apply_project_filter(params)
      |> apply_is_active_filter(params)
      |> apply_error_code_filter(params)

    # Apply any additional query building from QueryBuilder
    filtered_query = QueryBuilder.query_params_to_query(params, query)

    # Get total count before pagination (following company pattern)
    total = QueryBuilder.get_total_query(filtered_query, params)

    # Apply pagination (following company pattern)
    paginated_query = QueryBuilder.handle_page_pagination(filtered_query, params)

    # Execute query
    data = Repo.all(paginated_query)

    %{
      data: data,
      total: total
    }
  end

  def get_error_message!(id), do: Repo.get!(ErrorMessage, id)

  def get_error_message_by_code(error_code, project) do
    Repo.get_by(ErrorMessage, error_code: error_code, project: project, is_active: true)
  end

  def create_error_message(attrs \\ %{}) do
    %ErrorMessage{}
    |> ErrorMessage.changeset(attrs)
    |> Repo.insert()
  end

  def update_error_message(%ErrorMessage{} = error_message, attrs) do
    error_message
    |> ErrorMessage.changeset(attrs)
    |> Repo.update()
  end

  def delete_error_message(%ErrorMessage{} = error_message) do
    update_error_message(error_message, %{is_active: false})
  end

  def hard_delete_error_message(%ErrorMessage{} = error_message) do
    Repo.delete(error_message)
  end

  def change_error_message(%ErrorMessage{} = error_message, attrs \\ %{}) do
    ErrorMessage.changeset(error_message, attrs)
  end

  # Private helper functions
  defp apply_project_filter(query, %{"project" => project}) when project != "" do
    where(query, [e], e.project == ^project)
  end
  defp apply_project_filter(query, _), do: query

  defp apply_is_active_filter(query, %{"show_inactive" => "true"}), do: query
  defp apply_is_active_filter(query, _), do: where(query, [e], e.is_active == true)

  defp apply_error_code_filter(query, %{"error_code" => error_code}) when error_code != "" do
    where(query, [e], ilike(e.error_code, ^"%#{error_code}%"))
  end
  defp apply_error_code_filter(query, _), do: query

  # def export_error_messages_to_csv do
  #   error_messages =
  #     from(e in ErrorMessage,
  #       left_join: p in assoc(e, :project),
  #       select: %{
  #         id: e.id,
  #         error_code: e.error_code,
  #         description: e.description,
  #         project_id: e.project_id,
  #         project_name: p.name,
  #         is_active: e.is_active,
  #         inserted_at: e.inserted_at,
  #         updated_at: e.updated_at
  #       }
  #     )
  #     |> Repo.all()

  #   # Define CSV headers
  #   headers = [
  #     "ID",
  #     "Error Code",
  #     "Description (EN)",
  #     "Description (KH)",
  #     "Description (CN)",
  #     "Project ID",
  #     "Project Name",
  #     "Is Active",
  #     "Inserted At",
  #     "Updated At"
  #   ]

  #   # Map each error message to a CSV row
  #   rows =
  #     Enum.map(error_messages, fn em ->
  #       description = em.description || %{}
  #       [
  #         em.id,
  #         em.error_code,
  #         Map.get(description, "en", ""), # Safer access
  #         Map.get(description, "kh", ""),
  #         Map.get(description, "cn", ""),
  #         em.project_id,
  #         em.project_name || "N/A",
  #         em.is_active,
  #         em.inserted_at,
  #         em.updated_at
  #       ]
  #     end)

  #   [headers | rows]
  #   |> NimbleCSV.RFC4180.dump_to_iodata()
  # end

def export_error_messages_to_csv do
  error_messages =
    from(e in ErrorMessage,
      left_join: p in assoc(e, :project),
      select: %{
        error_code: e.error_code,
        description: e.description,
        project_name: p.name
      }
    )
    |> Repo.all()

  headers = ["Error Code", "Description CN", "Description EN", "Description KH", "Project Name"]

  rows =
    Enum.map(error_messages, fn em ->
      description = em.description || %{}
      [
        em.error_code,
        Map.get(description, "cn", ""),
        Map.get(description, "en", ""),
        Map.get(description, "kh", ""),
        em.project_name || "N/A"
      ]
    end)

  [headers | rows]
  |> NimbleCSV.RFC4180.dump_to_iodata()
end

def import_error_messages_from_csv(csv_data) do
  parsed_csv =
    csv_data
    |> NimbleCSV.RFC4180.parse_string(skip_headers: false)

  case parsed_csv do
    [_headers | rows] ->
      results =
        Enum.map(rows, fn row ->
          case row do
            [error_code, desc_cn, desc_en, desc_kh, project_name] ->
              case find_project_by_name(String.trim(project_name)) do
                {:ok, project_id} ->
                  description = build_description(desc_en, desc_kh, desc_cn)

                  attrs = %{
                    error_code: String.trim(error_code),
                    description: description,
                    project_id: project_id,
                    is_active: true  # Always set as active
                  }

                  upsert_error_message(attrs)

                {:error, reason} -> {:error, reason}
              end

            _ ->
              {:error, "Invalid CSV format. Expected columns: Error Code, Description CN, Description EN, Description KH, Project Name"}
          end
        end)

      successful = Enum.count(results, &match?({:ok, _}, &1))
      failed = Enum.count(results, &match?({:error, _}, &1))

      {:ok, successful, failed, extract_errors(results)}

    [] ->
      {:error, "Empty CSV data"}
  end
end



# Keep this helper function:
defp find_project_by_name(project_name) do
  case Repo.get_by(ErrorApi.Projects.Project, name: project_name, is_active: true) do
    %{id: id} -> {:ok, id}
    nil -> {:error, "Project '#{project_name}' does not exist or is inactive"}
  end
end


  defp build_description(desc_en, desc_kh, desc_cn) do
    %{}
    |> maybe_add_description("en", desc_en)
    |> maybe_add_description("kh", desc_kh)
    |> maybe_add_description("cn", desc_cn)
  end

  defp maybe_add_description(map, key, value) do
    case String.trim(value) do
      "" -> map
      trimmed_value -> Map.put(map, key, trimmed_value)
    end
  end

  defp upsert_error_message(attrs) do
    # Try to find an existing error message by error_code and project_id
    case Repo.get_by(ErrorMessage, error_code: attrs.error_code, project_id: attrs.project_id) do
      %ErrorMessage{} = existing_em ->
        # Update existing error message
        existing_em
        |> ErrorMessage.changeset(attrs)
        |> Repo.update()

      nil ->
        # Create new error message
        %ErrorMessage{}
        |> ErrorMessage.changeset(attrs)
        |> Repo.insert()
    end
  end

 defp extract_errors(results) do
  results
  |> Enum.with_index(1)
  |> Enum.filter(fn {{result, _}, _} -> match?({:error, _}, result) end)
  |> Enum.map(fn {{:error, reason}, index} -> %{row_number: index, error: reason} end)
end

end
