defmodule ErrorApi.Errors.ErrorMessage do
  use Ecto.Schema
  import Ecto.Changeset

  schema "error_messages" do
    field :error_code, :string
    field :description, :map
    field :is_active, :boolean, default: true

    belongs_to :project, ErrorApi.Projects.Project

    timestamps(type: :utc_datetime)
  end

  @supported_languages ["en", "kh", "cn"]

  @spec changeset(
          {map(),
           %{
             optional(atom()) =>
               atom()
               | {:array | :assoc | :embed | :in | :map | :parameterized | :supertype | :try,
                  any()}
           }}
          | %{
              :__struct__ => atom() | %{:__changeset__ => any(), optional(any()) => any()},
              optional(atom()) => any()
            },
          :invalid | %{optional(:__struct__) => none(), optional(atom() | binary()) => any()}
        ) :: Ecto.Changeset.t()
  @doc false
  def changeset(error_message, attrs) do
    error_message
    |> cast(attrs, [:error_code, :description, :project_id, :is_active])
    |> validate_required([:error_code, :description, :project_id])
    |> validate_length(:error_code, min: 1, max: 50)
    |> validate_description_languages()
    |> validate_project_exists()
    |> unique_constraint([:error_code, :project_id])
  end

  defp validate_description_languages(changeset) do
    case get_field(changeset, :description) do
      nil ->
        changeset

      description when is_map(description) ->

        missing_languages = @supported_languages -- Map.keys(description)

        case missing_languages do
          [] ->
            # Validate each language description is not empty
            empty_descriptions =
              Enum.filter(@supported_languages, fn lang ->
                desc = Map.get(description, lang, "")
                String.trim(desc) == ""
              end)

            case empty_descriptions do
              [] ->
                changeset
              langs ->
                add_error(changeset, :description, "cannot be empty for languages: #{Enum.join(langs, ", ")}")
            end

          langs ->
            add_error(changeset, :description, "missing languages: #{Enum.join(langs, ", ")}")
        end

      _ ->
        add_error(changeset, :description, "must be a map with language keys: #{Enum.join(@supported_languages, ", ")}")
    end
  end

  defp validate_project_exists(changeset) do
    case get_field(changeset, :project_id) do
      nil ->
        changeset
      project_id ->
        case ErrorApi.Repo.get(ErrorApi.Projects.Project, project_id) do
          %{is_active: true} ->
            changeset
          %{is_active: false} ->
            add_error(changeset, :project_id, "project is inactive")
          nil ->
            add_error(changeset, :project_id, "project does not exist")
        end
    end
  end

  def supported_languages, do: @supported_languages
end
