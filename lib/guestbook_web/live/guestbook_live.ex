defmodule GuestbookWeb.GuestbookLive do
  use GuestbookWeb, :live_view

  alias Guestbook

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket) do
      Guestbook.subscribe()
    end

    changeset = Guestbook.Entry.changeset(%Guestbook.Entry{}, %{})

    {:ok,
     socket
     |> assign(:entries, Guestbook.list_entries())
     |> assign(:form, to_form(changeset))}
  end

  @impl true
  def handle_event("save", %{"entry" => entry_params}, socket) do
    case Guestbook.create_entry(entry_params) do
      {:ok, _entry} ->
        changeset = Guestbook.Entry.changeset(%Guestbook.Entry{}, %{})

        {:noreply,
         socket
         |> assign(:form, to_form(changeset))
         |> put_flash(:info, "Entry added successfully!")}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign(socket, :form, to_form(changeset))}
    end
  end

  @impl true
  def handle_info({:entry_created, entry}, socket) do
    {:noreply, assign(socket, :entries, [entry | socket.assigns.entries])}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <div class="min-h-screen bg-base-200 py-8 px-4">
      <div class="max-w-3xl mx-auto">
        <div class="mb-8">
          <.header>
            Guestbook
            <:subtitle>Leave your mark! Share a message with the world.</:subtitle>
          </.header>
        </div>

        <div class="card bg-base-100 shadow-xl mb-8">
          <div class="card-body">
            <h2 class="card-title mb-4">Sign the Guestbook</h2>
            <.form for={@form} phx-submit="save" class="space-y-4">
              <.input
                field={@form[:name]}
                type="text"
                label="Your Name"
                placeholder="Enter your name"
                required
              />
              <.input
                field={@form[:message]}
                type="textarea"
                label="Your Message"
                placeholder="Share your thoughts..."
                rows="4"
                required
              />
              <div class="card-actions justify-end">
                <.button type="submit" variant="primary">
                  Sign Guestbook
                </.button>
              </div>
            </.form>
          </div>
        </div>

        <div class="space-y-4">
          <h2 class="text-2xl font-bold mb-4">Recent Entries</h2>
          <%= if Enum.empty?(@entries) do %>
            <div class="card bg-base-100 shadow">
              <div class="card-body text-center">
                <p class="text-base-content/70">
                  No entries yet. Be the first to sign the guestbook!
                </p>
              </div>
            </div>
          <% else %>
            <div :for={entry <- @entries} class="card bg-base-100 shadow">
              <div class="card-body">
                <div class="flex items-start justify-between gap-4">
                  <div class="flex-1 min-w-0">
                    <h3 class="card-title text-lg mb-2">{entry.name}</h3>
                    <p class="text-base-content/90 whitespace-pre-wrap break-words" phx-no-format>{entry.message}</p>
                  </div>
                </div>
                <div class="text-sm text-base-content/60 mt-3">
                  <span
                    phx-hook=".RelativeTime"
                    id={"timestamp-#{entry.id}"}
                    data-timestamp={DateTime.to_iso8601(entry.inserted_at)}
                  >
                    {relative_time(entry.inserted_at)}
                  </span>
                </div>
              </div>
            </div>
          <% end %>
        </div>
      </div>
    </div>

    <script :type={Phoenix.LiveView.ColocatedHook} name=".RelativeTime">
      function seconds(n) {
        return n * 1000;
      }

      function minutes(n) {
        return seconds(n) * 60;
      }

      function hours(n) {
        return minutes(n) * 60;
      }

      export default {
        mounted() {
          this.updateTime();
        },
        updated() {
          if (this.timer) clearTimeout(this.timer);
          this.updateTime();
        },
        destroyed() {
          if (this.timer) clearTimeout(this.timer);
        },
        updateTime() {
          const timestamp = this.el.dataset.timestamp;
          if (!timestamp) return;

          const date = new Date(timestamp);
          const now = new Date();
          const diffInMs = now - date;
          const diffInSeconds = Math.floor(diffInMs / 1000);

          let timeString;

          if (diffInSeconds < 10) {
            timeString = "just now";
          } else if (diffInMs < minutes(1)) {
            timeString = `${diffInSeconds} ${diffInSeconds === 1 ? "second" : "seconds"} ago`;
          } else if (diffInMs < hours(1)) {
            const mins = Math.floor(diffInMs / minutes(1));
            timeString = `${mins} ${mins === 1 ? "minute" : "minutes"} ago`;
          } else if (diffInMs < hours(24)) {
            const hrs = Math.floor(diffInMs / hours(1));
            timeString = `${hrs} ${hrs === 1 ? "hour" : "hours"} ago`;
          } else {
            // Format as locale date after 24 hours
            timeString = date.toLocaleString(undefined, {
              year: "numeric",
              month: "long",
              day: "numeric",
              hour: "numeric",
              minute: "2-digit",
              hour12: true,
            });
          }

          this.el.textContent = timeString;

          // Calculate next update delay based on current age
          let nextDelay;
          if (diffInSeconds < 10) {
            nextDelay = seconds(1);
          } else if (diffInMs < minutes(1)) {
            nextDelay = seconds(1);
          } else if (diffInMs < hours(1)) {
            nextDelay = seconds(15);
          } else if (diffInMs < hours(24)) {
            nextDelay = minutes(2.5);
          } else {
            return; // Stop updating for old dates
          }

          // Schedule next update
          this.timer = setTimeout(() => this.updateTime(), nextDelay);
        },
      }
    </script>
    """
  end

  defp relative_time(datetime) do
    # Fallback for server-side rendering
    diff = DateTime.diff(DateTime.utc_now(), datetime, :second)

    cond do
      diff < 60 ->
        unit = if diff == 1, do: "second", else: "seconds"
        "#{diff} #{unit} ago"

      diff < 3600 ->
        minutes = div(diff, 60)
        unit = if minutes == 1, do: "minute", else: "minutes"
        "#{minutes} #{unit} ago"

      diff < 86400 ->
        hours = div(diff, 3600)
        unit = if hours == 1, do: "hour", else: "hours"
        "#{hours} #{unit} ago"

      true ->
        Calendar.strftime(datetime, "%B %-d, %Y at %-I:%M %p")
    end
  end
end
