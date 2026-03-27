defmodule AgentMud.Tick do
  @moduledoc false

  use GenServer

  @default_interval_ms 3000

  def start_link(_arg) do
    GenServer.start_link(__MODULE__, nil, name: __MODULE__)
  end

  def get_tick_count do
    GenServer.call(__MODULE__, :get_tick_count)
  end

  @impl true
  def init(_) do
    interval = Application.get_env(:agent_mud, :tick_interval_ms, @default_interval_ms)
    schedule_tick(interval)
    {:ok, %{count: 0, interval: interval}}
  end

  @impl true
  def handle_call(:get_tick_count, _from, state) do
    {:reply, state.count, state}
  end

  @impl true
  def handle_info(:tick, state) do
    Phoenix.PubSub.broadcast(AgentMud.PubSub, "tick", {:tick, state.count})
    schedule_tick(state.interval)
    {:noreply, %{state | count: state.count + 1}}
  end

  defp schedule_tick(interval) do
    Process.send_after(self(), :tick, interval)
  end
end
