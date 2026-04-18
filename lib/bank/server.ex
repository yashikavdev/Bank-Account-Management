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

  @impl true
  def handle_call({:deposit, account_id, amount}, _from, state) do
    with {:ok, balance} <- fetch_balance(state, account_id),
         :ok <- validate_positive(amount) do
      new_balance = balance + amount
      new_accounts = Map.put(state.accounts, account_id, new_balance)
      {:reply, {:ok, new_balance}, %{state | accounts: new_accounts}}
    else
      {:error, reason} -> {:reply, {:error, reason}, state}
    end
  end

  @impl true
  def handle_call({:withdraw, account_id, amount}, _from, state) do
    with {:ok, balance} <- fetch_balance(state, account_id),
         :ok <- validate_positive(amount),
         :ok <- ensure_sufficient_funds(balance, amount) do
      new_balance = balance - amount
      new_accounts = Map.put(state.accounts, account_id, new_balance)
      {:reply, {:ok, new_balance}, %{state | accounts: new_accounts}}
    else
      {:error, reason} -> {:reply, {:error, reason}, state}
    end
  end

  defp fetch_balance(state, account_id) do
    case Map.fetch(state.accounts, account_id) do
      {:ok, balance} -> {:ok, balance}
      :error -> {:error, :not_found}
    end
  end

  defp validate_positive(amount) when is_integer(amount) and amount > 0, do: :ok
  defp validate_positive(_), do: {:error, :invalid_amount}

  defp ensure_sufficient_funds(balance, amount) when balance >= amount, do: :ok
  defp ensure_sufficient_funds(_balance, _amount), do: {:error, :insufficient_funds}
end
