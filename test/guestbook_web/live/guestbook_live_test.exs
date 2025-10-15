defmodule GuestbookWeb.GuestbookLiveTest do
  use GuestbookWeb.ConnCase

  import Phoenix.LiveViewTest

  alias Guestbook

  describe "Index" do
    test "displays guestbook page with form", %{conn: conn} do
      {:ok, _index_live, html} = live(conn, ~p"/")

      assert html =~ "Guestbook"
      assert html =~ "Leave your mark!"
      assert html =~ "Sign the Guestbook"
      assert html =~ "Your Name"
      assert html =~ "Your Message"
    end

    test "displays empty state when no entries exist", %{conn: conn} do
      {:ok, _index_live, html} = live(conn, ~p"/")

      assert html =~ "No entries yet. Be the first to sign the guestbook!"
    end

    test "displays existing entries", %{conn: conn} do
      {:ok, _entry1} = Guestbook.create_entry(%{name: "Alice", message: "First entry!"})
      {:ok, _entry2} = Guestbook.create_entry(%{name: "Bob", message: "Second entry!"})

      {:ok, _index_live, html} = live(conn, ~p"/")

      assert html =~ "Alice"
      assert html =~ "First entry!"
      assert html =~ "Bob"
      assert html =~ "Second entry!"
      refute html =~ "No entries yet"
    end

    test "displays entries in reverse chronological order (newest first)", %{conn: conn} do
      {:ok, entry1} = Guestbook.create_entry(%{name: "Alice", message: "First"})
      Process.sleep(100)
      {:ok, entry2} = Guestbook.create_entry(%{name: "Bob", message: "Second"})

      {:ok, _index_live, html} = live(conn, ~p"/")

      # Verify the entries were created with different timestamps
      assert DateTime.compare(entry2.inserted_at, entry1.inserted_at) == :gt

      # Bob's entry should appear before Alice's in the HTML
      bob_pos = :binary.match(html, "Bob") |> elem(0)
      alice_pos = :binary.match(html, "Alice") |> elem(0)

      assert bob_pos < alice_pos
    end

    test "creates new entry when form is submitted with valid data", %{conn: conn} do
      {:ok, index_live, _html} = live(conn, ~p"/")

      assert index_live
             |> form("form", %{entry: %{name: "Charlie", message: "Hello from test!"}})
             |> render_submit()

      html = render(index_live)

      assert html =~ "Charlie"
      assert html =~ "Hello from test!"
    end

    test "clears form after successful submission", %{conn: conn} do
      {:ok, index_live, _html} = live(conn, ~p"/")

      assert index_live
             |> form("form", %{entry: %{name: "Dave", message: "Test message"}})
             |> render_submit()

      html = render(index_live)

      # Check that form fields are empty - the input may not have a value attribute or have an empty one
      assert html =~ ~r/<input[^>]*name="entry\[name\]"[^>]*(?:value=""|(?!value=)[^>])*\/>/
      assert html =~ ~r/<textarea[^>]*name="entry\[message\]"[^>]*>\s*<\/textarea>/
    end

    test "displays error message when form is submitted with empty name", %{conn: conn} do
      {:ok, index_live, _html} = live(conn, ~p"/")

      html =
        index_live
        |> form("form", %{entry: %{name: "", message: "Test message"}})
        |> render_submit()

      assert html =~ "can&#39;t be blank"
    end

    test "displays error message when form is submitted with empty message", %{conn: conn} do
      {:ok, index_live, _html} = live(conn, ~p"/")

      html =
        index_live
        |> form("form", %{entry: %{name: "Test Name", message: ""}})
        |> render_submit()

      assert html =~ "can&#39;t be blank"
    end

    test "displays error message when name is too long", %{conn: conn} do
      {:ok, index_live, _html} = live(conn, ~p"/")

      long_name = String.duplicate("a", 101)

      html =
        index_live
        |> form("form", %{entry: %{name: long_name, message: "Test"}})
        |> render_submit()

      assert html =~ "should be at most 100 character"
    end

    test "displays error message when message is too long", %{conn: conn} do
      {:ok, index_live, _html} = live(conn, ~p"/")

      long_message = String.duplicate("a", 1001)

      html =
        index_live
        |> form("form", %{entry: %{name: "Test", message: long_message}})
        |> render_submit()

      assert html =~ "should be at most 1000 character"
    end

    test "receives real-time updates when new entry is created", %{conn: conn} do
      {:ok, index_live, _html} = live(conn, ~p"/")

      # Create entry from outside the LiveView (simulating another user)
      {:ok, _entry} = Guestbook.create_entry(%{name: "Eve", message: "Real-time update!"})

      # Wait for PubSub message to be processed
      assert render(index_live) =~ "Eve"
      assert render(index_live) =~ "Real-time update!"
    end

    test "displays relative timestamps for entries", %{conn: conn} do
      {:ok, _entry} = Guestbook.create_entry(%{name: "Test", message: "Test message"})

      {:ok, _index_live, html} = live(conn, ~p"/")

      # Should have timestamp element with RelativeTime colocated hook
      assert html =~ "phx-hook=\"GuestbookWeb.GuestbookLive.RelativeTime\""
      assert html =~ "data-timestamp="
    end
  end
end
