defmodule Guestbook.Repo.Migrations.CreateEntries do
  use Ecto.Migration

  def change do
    create table(:entries) do
      add :name, :string, null: false
      add :message, :text, null: false

      timestamps(type: :utc_datetime_usec)
    end

    create index(:entries, [:inserted_at])
  end
end
