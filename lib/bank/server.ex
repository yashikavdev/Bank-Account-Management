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

    account = %{balance: 0, status: :open}

    new_state = %{
      state
      | next_id: id + 1,
        accounts: Map.put(state.accounts, id, account)
    }

    {:reply, {:ok, id}, new_state}
  end

  @impl true
  def handle_call({:balance, account_id}, _from, state) do
    {:reply, fetch_open_balance(state, account_id), state}
  end

  @impl true
  def handle_call({:close, account_id}, _from, state) do
    case Map.fetch(state.accounts, account_id) do
      :error ->
        {:reply, {:error, :not_found}, state}

      {:ok, %{status: :closed}} ->
        {:reply, {:error, :closed}, state}

      {:ok, %{balance: balance, status: :open}} ->
        closed = %{balance: balance, status: :closed}
        new_accounts = Map.put(state.accounts, account_id, closed)
        {:reply, :ok, %{state | accounts: new_accounts}}
    end
  end

  @impl true
  def handle_call({:deposit, account_id, amount}, _from, state) do
    with {:ok, balance} <- fetch_open_balance(state, account_id),
         :ok <- validate_positive(amount) do
      new_balance = balance + amount
      new_state = put_open_balance(state, account_id, new_balance)
      {:reply, {:ok, new_balance}, new_state}
    else
      {:error, reason} -> {:reply, {:error, reason}, state}
    end
  end

  @impl true
  def handle_call(:reset_state_for_tests, _from, state) do
    if Application.get_env(:bank, :enable_test_reset) == true do
      {:reply, :ok, %{next_id: 1, accounts: %{}}}
    else
      {:reply, {:error, :forbidden}, state}
    end
  end

  @impl true
  def handle_call({:withdraw, account_id, amount}, _from, state) do
    with {:ok, balance} <- fetch_open_balance(state, account_id),
         :ok <- validate_positive(amount),
         :ok <- ensure_sufficient_funds(balance, amount) do
      new_balance = balance - amount
      new_state = put_open_balance(state, account_id, new_balance)
      {:reply, {:ok, new_balance}, new_state}
    else
      {:error, reason} -> {:reply, {:error, reason}, state}
    end
  end

  defp fetch_open_balance(state, account_id) do
    case Map.fetch(state.accounts, account_id) do
      :error ->
        {:error, :not_found}

      {:ok, %{status: :closed}} ->
        {:error, :closed}

      {:ok, %{balance: balance, status: :open}} ->
        {:ok, balance}
    end
  end

  defp put_open_balance(state, account_id, new_balance) do
    account = Map.fetch!(state.accounts, account_id)
    updated = %{account | balance: new_balance}
    %{state | accounts: Map.put(state.accounts, account_id, updated)}
  end

  defp validate_positive(amount) when is_integer(amount) and amount > 0, do: :ok
  defp validate_positive(_), do: {:error, :invalid_amount}

  defp ensure_sufficient_funds(balance, amount) when balance >= amount, do: :ok
  defp ensure_sufficient_funds(_balance, _amount), do: {:error, :insufficient_funds}

  @doc false
  def reset_for_tests do
    GenServer.call(__MODULE__, :reset_state_for_tests)
  end
end
