defmodule ErrorApi.Repo.Migrations.CreateErrorMessages do
  use Ecto.Migration

  def change do
    create table(:error_messages) do
      add :error_code, :string, null: false
      add :description, :map, null: false
      add :project_id, references(:projects, on_delete: :restrict), null: false
      add :is_active, :boolean, default: true, null: false

      timestamps(type: :utc_datetime)
    end

    create unique_index(:error_messages, [:error_code, :project_id])
    create index(:error_messages, [:project_id])
    create index(:error_messages, [:is_active])
  end
end
