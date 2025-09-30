defmodule ErrorApi.Repo.Migrations.CreateProjects do
  use Ecto.Migration

  def change do
    create table(:projects) do
      add :name, :string, null: false
      add :description, :text
      add :is_active, :boolean, default: true, null: false

      timestamps(type: :utc_datetime)
    end
    create index(:projects, [:is_active])
    # create unique_index(:projects, [:name])
  end
end
