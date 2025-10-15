defmodule Guestbook do
  @moduledoc """
  The Guestbook context.
  """

  import Ecto.Query, warn: false
  alias Guestbook.Repo
  alias Guestbook.Entry

  @topic "entries"

  @doc """
  Returns the list of entries ordered by most recent first.

  ## Examples

      iex> list_entries()
      [%Entry{}, ...]

  """
  def list_entries do
    Entry
    |> order_by([e], desc: e.inserted_at)
    |> Repo.all()
  end

  @doc """
  Creates an entry.

  ## Examples

      iex> create_entry(%{name: "John", message: "Hello!"})
      {:ok, %Entry{}}

      iex> create_entry(%{name: nil})
      {:error, %Ecto.Changeset{}}

  """
  def create_entry(attrs \\ %{}) do
    %Entry{}
    |> Entry.changeset(attrs)
    |> Repo.insert()
    |> case do
      {:ok, entry} = result ->
        broadcast({:entry_created, entry})
        result

      error ->
        error
    end
  end

  @doc """
  Subscribes to entry updates.
  """
  def subscribe do
    Phoenix.PubSub.subscribe(Guestbook.PubSub, @topic)
  end

  defp broadcast(message) do
    Phoenix.PubSub.broadcast(Guestbook.PubSub, @topic, message)
  end
end
