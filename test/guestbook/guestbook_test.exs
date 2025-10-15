defmodule GuestbookTest do
  use Guestbook.DataCase

  alias Guestbook

  describe "entries" do
    alias Guestbook.Entry

    @valid_attrs %{name: "John Doe", message: "Hello, world!"}
    @invalid_attrs %{name: nil, message: nil}

    test "list_entries/0 returns all entries in descending order" do
      {:ok, entry1} = Guestbook.create_entry(%{name: "First", message: "First message"})
      Process.sleep(100)
      {:ok, entry2} = Guestbook.create_entry(%{name: "Second", message: "Second message"})

      entries = Guestbook.list_entries()

      assert length(entries) == 2
      # Most recent first
      assert hd(entries).id == entry2.id
      assert List.last(entries).id == entry1.id
    end

    test "list_entries/0 returns empty list when no entries exist" do
      assert Guestbook.list_entries() == []
    end

    test "create_entry/1 with valid data creates an entry" do
      assert {:ok, %Entry{} = entry} = Guestbook.create_entry(@valid_attrs)
      assert entry.name == "John Doe"
      assert entry.message == "Hello, world!"
      assert %DateTime{} = entry.inserted_at
    end

    test "create_entry/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Guestbook.create_entry(@invalid_attrs)
    end

    test "create_entry/1 with empty name returns error changeset" do
      assert {:error, %Ecto.Changeset{} = changeset} =
               Guestbook.create_entry(%{name: "", message: "Test"})

      assert "can't be blank" in errors_on(changeset).name
    end

    test "create_entry/1 with empty message returns error changeset" do
      assert {:error, %Ecto.Changeset{} = changeset} =
               Guestbook.create_entry(%{name: "Test", message: ""})

      assert "can't be blank" in errors_on(changeset).message
    end

    test "create_entry/1 with name too long returns error changeset" do
      long_name = String.duplicate("a", 101)

      assert {:error, %Ecto.Changeset{} = changeset} =
               Guestbook.create_entry(%{name: long_name, message: "Test"})

      assert "should be at most 100 character(s)" in errors_on(changeset).name
    end

    test "create_entry/1 with message too long returns error changeset" do
      long_message = String.duplicate("a", 1001)

      assert {:error, %Ecto.Changeset{} = changeset} =
               Guestbook.create_entry(%{name: "Test", message: long_message})

      assert "should be at most 1000 character(s)" in errors_on(changeset).message
    end

    test "create_entry/1 broadcasts entry_created message" do
      Guestbook.subscribe()

      assert {:ok, entry} = Guestbook.create_entry(@valid_attrs)

      assert_receive {:entry_created, ^entry}
    end

    test "subscribe/0 subscribes to entry updates" do
      Guestbook.subscribe()

      assert {:ok, entry} = Guestbook.create_entry(@valid_attrs)

      assert_receive {:entry_created, received_entry}
      assert received_entry.id == entry.id
    end
  end
end
