# Bank

Small **OTP** exercise: a thread-safe in-memory bank. All account state lives in one `Bank.Server` **GenServer**, so concurrent callers cannot race when reading or updating balances. Accounts can be **opened**, **deposited** into, **withdrawn** from, **queried**, and **closed**; operations on a closed account fail.

**Requirements:** Elixir `~> 1.12` (see `mix.exs`).

## Run tests

```bash
mix test
```

On GitHub, **CI** (`.github/workflows/ci.yml`) runs `mix deps.get`, `mix compile --warnings-as-errors`, and `mix test` on pushes and pull requests to `main` / `master`, on Elixir **1.12** and **1.15** with matching OTP versions.

## Try in IEx

```bash
iex -S mix
```

Example session:

```elixir
{:ok, id} = Bank.open()
Bank.deposit(id, 100)
Bank.withdraw(id, 30)
Bank.balance(id)   # {:ok, 70}
Bank.close(id)
Bank.balance(id)   # {:error, :closed}
```

## Public API (`Bank`)

| Function | Notes |
|----------|--------|
| `open/0` | Returns `{:ok, account_id}`; new balance is `0`. |
| `balance/1` | `{:ok, balance}` on success. |
| `deposit/2` | `{:ok, new_balance}` on success; amount must be a **positive integer**. |
| `withdraw/2` | `{:ok, new_balance}` on success; amount must be a **positive integer**. |
| `close/1` | Returns `:ok` when the account was open and is now closed. |

## Error atoms

Returned as `{:error, atom}` unless noted.

| Atom | Meaning |
|------|--------|
| `:not_found` | No account with that id (never opened). |
| `:closed` | Account exists but is closed; also returned when calling `close/1` on an already closed account. |
| `:invalid_amount` | Deposit or withdraw amount is not a positive integer. |
| `:insufficient_funds` | Withdrawal would make the balance negative. |
