defmodule Bank.Server do
  @moduledoc false

  use GenServer

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, :ok, Keyword.put_new(opts, :name, __MODULE__))
  end

  @impl true
  def init(:ok) do
    {:ok, %{next_id: 1, accounts: %{}}}
  end

  @impl true
  def handle_call(:open, _from, state) do
    id = state.next_id

    new_state = %{
      state
      | next_id: id + 1,
        accounts: Map.put(state.accounts, id, 0)
    }

    {:reply, {:ok, id}, new_state}
  end

  @impl true
  def handle_call({:balance, account_id}, _from, state) do
    reply =
      case Map.fetch(state.accounts, account_id) do
        {:ok, balance} -> {:ok, balance}
        :error -> {:error, :not_found}
      end

    {:reply, reply, state}
  end
end
