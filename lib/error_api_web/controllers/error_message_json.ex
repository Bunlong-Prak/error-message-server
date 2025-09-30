defmodule ErrorApiWeb.ErrorMessageJSON do
  alias ErrorApi.Errors.ErrorMessage


  def index(%{data: error_messages, total: total}) do
    %{
      data: for(error_message <- error_messages, do: data(error_message)),
      total: total
    }
  end

  def index(%{data: error_messages}) do
    %{data: for(error_message <- error_messages, do: data(error_message))}
  end


  def show(%{error_message: error_message}) do
    %{data: data(error_message)}
  end

  defp data(%ErrorMessage{} = error_message) do
    base_data = %{
      id: error_message.id,
      error_code: error_message.error_code,
      description: error_message.description,
      project_id: error_message.project_id,
      is_active: error_message.is_active,
      inserted_at: error_message.inserted_at,
      updated_at: error_message.updated_at
    }

    case error_message.project do
      %Ecto.Association.NotLoaded{} ->
        base_data

      nil ->
        base_data

      project ->
        Map.put(base_data, :project, %{
          id: project.id,
          name: project.name,
          code: project.code
        })
    end
  end
end
