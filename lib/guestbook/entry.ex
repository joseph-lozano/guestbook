defmodule Guestbook.Entry do
  use Ecto.Schema
  import Ecto.Changeset

  schema "entries" do
    field :name, :string
    field :message, :string

    timestamps(type: :utc_datetime_usec)
  end

  @doc false
  def changeset(entry, attrs) do
    entry
    |> cast(attrs, [:name, :message])
    |> validate_required([:name, :message])
    |> validate_length(:name, min: 1, max: 100)
    |> validate_length(:message, min: 1, max: 1000)
  end
end
