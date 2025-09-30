defmodule ErrorApiWeb.ProjectJSON do
  alias ErrorApi.Projects.Project

  @doc """
  Renders a list of projects with pagination info.
  """
  def index(%{data: projects, total: total}) do
    %{
      data: for(project <- projects, do: data(project)),
      total: total
    }
  end

  def index(%{data: projects}) do
    %{data: for(project <- projects, do: data(project))}
  end

  @doc """
  Renders a single project.
  """
  def show(%{project: project}) do
    %{data: data(project)}
  end

  defp data(%Project{} = project) do
    %{
      id: project.id,
      name: project.name,
      description: project.description,
      is_active: project.is_active,
      inserted_at: project.inserted_at,
      updated_at: project.updated_at
    }
  end
end
