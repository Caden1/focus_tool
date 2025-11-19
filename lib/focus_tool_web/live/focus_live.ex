defmodule FocusToolWeb.FocusLive do
  use FocusToolWeb, :live_view

  @max_tasks 3

  def mount(_params, _session, socket) do
    tasks = [
      %{id: 1, title: "Example task 1", done: false},
      %{id: 2, title: "Example task 2", done: false}
    ]

    {:ok,
     socket
     |> assign(:brain_dump, "")
     |> assign(:tasks, tasks)
     |> assign(:max_tasks, @max_tasks)
     |> assign(:focus_task_id, nil)
     |> assign(:timer_minutes, 25)
     |> assign(:timer_running, false)
     |> assign(:remaining_seconds, 0)
     |> assign(:timer_done, false)}
  end

  ## Events

  # Brain dump changes
  def handle_event("update_brain_dump", %{"brain_dump" => text}, socket) do
    socket =
      socket
      |> assign(:brain_dump, text)
      |> push_state()

    {:noreply, socket}
  end

  # Task title changes
  def handle_event("update_task", %{"id" => id_str, "title" => title}, socket) do
    id = String.to_integer(id_str)

    tasks =
      Enum.map(socket.assigns.tasks, fn t ->
        if t.id == id, do: %{t | title: title}, else: t
      end)

    socket =
      socket
      |> assign(:tasks, tasks)
      |> push_state()

    {:noreply, socket}
  end

  # Toggle done
  def handle_event("toggle_done", %{"id" => id_str}, socket) do
    id = String.to_integer(id_str)

    tasks =
      Enum.map(socket.assigns.tasks, fn t ->
        if t.id == id, do: %{t | done: !t.done}, else: t
      end)

    socket =
      socket
      |> assign(:tasks, tasks)
      |> push_state()

    {:noreply, socket}
  end

  # Add new task (up to max)
  def handle_event("add_task", _params, socket) do
    tasks = socket.assigns.tasks

    socket =
      if length(tasks) >= socket.assigns.max_tasks do
        socket
      else
        new_id =
          tasks
          |> Enum.map(& &1.id)
          |> Enum.max(fn -> 0 end)
          |> Kernel.+(1)

        new_task = %{id: new_id, title: "", done: false}

        socket
        |> assign(:tasks, tasks ++ [new_task])
        |> push_state()
      end

    {:noreply, socket}
  end

  # Enter one-thing mode
  def handle_event("focus_task", %{"id" => id_str}, socket) do
    id = String.to_integer(id_str)

    {:noreply,
     socket
     |> assign(:focus_task_id, id)
     |> assign(:remaining_seconds, socket.assigns.timer_minutes * 60)
     |> assign(:timer_running, false)
     |> assign(:timer_done, false)}
  end

  # Exit one-thing mode
  def handle_event("exit_focus", _params, socket) do
    {:noreply,
     socket
     |> assign(:focus_task_id, nil)
     |> assign(:timer_running, false)
     |> assign(:remaining_seconds, 0)
     |> assign(:timer_done, false)}
  end

  # Timer length (in minutes)
  def handle_event("set_timer", %{"minutes" => minutes_str}, socket) do
    minutes =
      minutes_str
      |> String.trim()
      |> case do
        "" -> socket.assigns.timer_minutes
        s -> max(String.to_integer(s), 1)
      end

    socket =
      socket
      |> assign(:timer_minutes, minutes)
      |> maybe_reset_remaining_seconds()
      |> push_state()

    {:noreply, socket}
  end

  # Start countdown
  def handle_event("start_timer", _params, socket) do
    if socket.assigns.focus_task_id do
      remaining =
        case socket.assigns.remaining_seconds do
          0 -> socket.assigns.timer_minutes * 60
          sec -> sec
        end

      Process.send_after(self(), :tick, 1_000)

      {:noreply,
       socket
       |> assign(:timer_running, true)
       |> assign(:remaining_seconds, remaining)
       |> assign(:timer_done, false)}
    else
      {:noreply, socket}
    end
  end

  # Stop countdown
  def handle_event("stop_timer", _params, socket) do
    {:noreply,
     socket
     |> assign(:timer_running, false)
     |> assign(:timer_done, false)}
  end

  # Called from JS hook when it loads localStorage
  def handle_event("local_state_loaded", data, socket) do
    tasks =
      (data["tasks"] || data[:tasks] || [])
      |> Enum.map(fn t ->
        %{
          id: t["id"] || t[:id],
          title: t["title"] || t[:title] || "",
          done: t["done"] || t[:done] || false
        }
      end)

    brain_dump = data["brain_dump"] || data[:brain_dump] || ""
    timer_minutes = data["timer_minutes"] || data[:timer_minutes] || socket.assigns.timer_minutes

    socket =
      socket
      |> assign(:brain_dump, brain_dump)
      |> assign(:tasks, if(tasks == [], do: socket.assigns.tasks, else: tasks))
      |> assign(:timer_minutes, timer_minutes)
      |> maybe_reset_remaining_seconds()

    {:noreply, socket}
  end

  ## Tick handler

  @impl true
  def handle_info(:tick, socket) do
    cond do
      !socket.assigns.timer_running or is_nil(socket.assigns.focus_task_id) ->
        {:noreply, socket}

      socket.assigns.remaining_seconds <= 1 ->
        {:noreply,
         socket
         |> assign(:timer_running, false)
         |> assign(:remaining_seconds, 0)
         |> assign(:timer_done, true)}

      true ->
        new_seconds = socket.assigns.remaining_seconds - 1
        Process.send_after(self(), :tick, 1_000)
        {:noreply, assign(socket, :remaining_seconds, new_seconds)}
    end
  end

  ## Helpers

  defp maybe_reset_remaining_seconds(%{assigns: %{timer_running: true}} = socket), do: socket

  defp maybe_reset_remaining_seconds(socket) do
    assign(socket, :remaining_seconds, socket.assigns.timer_minutes * 60)
  end

  defp serialize_state(assigns) do
    %{
      brain_dump: assigns.brain_dump,
      timer_minutes: assigns.timer_minutes,
      tasks:
        Enum.map(assigns.tasks, fn t ->
          %{id: t.id, title: t.title, done: t.done}
        end)
    }
  end

  defp push_state(socket) do
    push_event(socket, "save_state", serialize_state(socket.assigns))
  end

  # Public helper used by the template
  def format_time(seconds) when is_integer(seconds) and seconds > 0 do
    minutes = div(seconds, 60)
    secs = rem(seconds, 60)

    minutes_str =
      minutes
      |> Integer.to_string()
      |> String.pad_leading(2, "0")

    secs_str =
      secs
      |> Integer.to_string()
      |> String.pad_leading(2, "0")

    "#{minutes_str}:#{secs_str}"
  end

  def format_time(_), do: "00:00"
end
