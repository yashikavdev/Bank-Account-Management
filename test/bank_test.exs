defmodule BankTest do
  use ExUnit.Case, async: false

  setup do
    assert :ok = Bank.Server.reset_for_tests()
    :ok
  end

  describe "open/0 and balance/1" do
    test "new account has balance zero" do
      assert {:ok, id} = Bank.open()
      assert Bank.balance(id) == {:ok, 0}
    end

    test "open returns increasing ids" do
      assert {:ok, a} = Bank.open()
      assert {:ok, b} = Bank.open()
      assert a < b
    end

    test "unknown account" do
      missing = 9_999_999_999
      assert Bank.balance(missing) == {:error, :not_found}
    end
  end

  describe "deposit/2 and withdraw/2" do
    setup do
      {:ok, id} = Bank.open()
      %{account_id: id}
    end

    test "deposit increases balance", %{account_id: id} do
      assert Bank.deposit(id, 100) == {:ok, 100}
      assert Bank.balance(id) == {:ok, 100}
      assert Bank.deposit(id, 25) == {:ok, 125}
    end

    test "withdraw decreases balance", %{account_id: id} do
      assert Bank.deposit(id, 50) == {:ok, 50}
      assert Bank.withdraw(id, 20) == {:ok, 30}
      assert Bank.balance(id) == {:ok, 30}
    end

    test "withdraw can empty the account", %{account_id: id} do
      assert Bank.deposit(id, 10) == {:ok, 10}
      assert Bank.withdraw(id, 10) == {:ok, 0}
      assert Bank.balance(id) == {:ok, 0}
    end

    test "insufficient funds", %{account_id: id} do
      assert Bank.deposit(id, 5) == {:ok, 5}
      assert Bank.withdraw(id, 10) == {:error, :insufficient_funds}
      assert Bank.balance(id) == {:ok, 5}
    end

    test "invalid deposit amount", %{account_id: id} do
      assert Bank.deposit(id, 0) == {:error, :invalid_amount}
      assert Bank.deposit(id, -1) == {:error, :invalid_amount}
      assert Bank.balance(id) == {:ok, 0}
    end

    test "invalid withdraw amount", %{account_id: id} do
      assert Bank.deposit(id, 5) == {:ok, 5}
      assert Bank.withdraw(id, 0) == {:error, :invalid_amount}
      assert Bank.withdraw(id, -3) == {:error, :invalid_amount}
    end

    test "unknown account for deposit and withdraw" do
      missing = 9_999_999_999
      assert Bank.deposit(missing, 1) == {:error, :not_found}
      assert Bank.withdraw(missing, 1) == {:error, :not_found}
    end
  end

  describe "close/1" do
    test "closes an open account and rejects further operations" do
      assert {:ok, id} = Bank.open()
      assert Bank.deposit(id, 40) == {:ok, 40}
      assert Bank.close(id) == :ok

      assert Bank.balance(id) == {:error, :closed}
      assert Bank.deposit(id, 1) == {:error, :closed}
      assert Bank.withdraw(id, 1) == {:error, :closed}
      assert Bank.close(id) == {:error, :closed}
    end

    test "close on unknown id" do
      assert Bank.close(9_999_999_999) == {:error, :not_found}
    end
  end

  describe "concurrency" do
    test "parallel deposits on one account preserve total balance" do
      assert {:ok, id} = Bank.open()
      n = 200

      1..n
      |> Task.async_stream(fn _ -> Bank.deposit(id, 1) end, max_concurrency: 50, timeout: :infinity)
      |> Stream.run()

      assert Bank.balance(id) == {:ok, n}
    end

    test "parallel mixed deposits and withdrawals match sequential result" do
      assert {:ok, id} = Bank.open()
      assert Bank.deposit(id, 10_000) == {:ok, 10_000}

      ops =
        for i <- 1..500 do
          if rem(i, 2) == 0, do: {:withdraw, 3}, else: {:deposit, 5}
        end

      expected =
        Enum.reduce(ops, 10_000, fn
          {:deposit, x}, acc -> acc + x
          {:withdraw, x}, acc -> acc - x
        end)

      ops
      |> Task.async_stream(
        fn
          {:deposit, x} -> Bank.deposit(id, x)
          {:withdraw, x} -> Bank.withdraw(id, x)
        end,
        max_concurrency: 100,
        timeout: :infinity
      )
      |> Stream.run()

      assert Bank.balance(id) == {:ok, expected}
    end
  end
end
