defmodule Bank do
  @moduledoc """
  Thread-safe bank API. All operations go through a single `Bank.Server` process,
  so balance reads and updates cannot race each other.

  Step 1: open an account and read its balance.
  Step 2: deposit and withdraw (amounts must be positive integers).
  Step 3: close an account; further operations return `{:error, :closed}`.
  """

  @doc """
  Opens a new account with balance `0`.

  Returns `{:ok, account_id}` where `account_id` is a positive integer.
  """
  @spec open() :: {:ok, pos_integer()}
  def open do
    GenServer.call(Bank.Server, :open)
  end

  @doc """
  Returns `{:ok, balance}` for an open account, `{:error, :closed}` if the account was closed,
  or `{:error, :not_found}` if the id is unknown.
  """
  @spec balance(pos_integer()) ::
          {:ok, non_neg_integer()} | {:error, :not_found | :closed}
  def balance(account_id) do
    GenServer.call(Bank.Server, {:balance, account_id})
  end

  @doc """
  Closes an account. Further `balance`, `deposit`, and `withdraw` calls return `{:error, :closed}`.

  Returns `:ok`, `{:error, :not_found}`, or `{:error, :closed}` if already closed.
  """
  @spec close(pos_integer()) :: :ok | {:error, :not_found | :closed}
  def close(account_id) do
    GenServer.call(Bank.Server, {:close, account_id})
  end

  @doc """
  Adds `amount` to the account balance.

  `amount` must be a positive integer. Returns `{:ok, new_balance}` on success.
  """
  @spec deposit(pos_integer(), pos_integer()) ::
          {:ok, non_neg_integer()}
          | {:error, :not_found | :invalid_amount | :closed}
  def deposit(account_id, amount) do
    GenServer.call(Bank.Server, {:deposit, account_id, amount})
  end

  @doc """
  Subtracts `amount` from the account balance.

  `amount` must be a positive integer. Returns `{:error, :insufficient_funds}` if the
  balance would go below zero.
  """
  @spec withdraw(pos_integer(), pos_integer()) ::
          {:ok, non_neg_integer()}
          | {:error, :not_found | :invalid_amount | :insufficient_funds | :closed}
  def withdraw(account_id, amount) do
    GenServer.call(Bank.Server, {:withdraw, account_id, amount})
  end
end
