# finance-charts

Minimal hledger + Vega-Lite dashboard, split into 3 time-sliced pages. Pattern
cloned from [hledger-vega](https://github.com/xitian9/hledger-vega).

- `thisyear.html` — income vs expenses by month, net savings by month,
  expense categories (year-to-date total).
- `lastmonth.html` — expense categories for the most recent completed month,
  and an income/expenses comparison against the month before that.
- `alltime.html` — income vs expenses by year, expense categories by year
  (stacked), net worth over time.

## Usage

```sh
export LEDGER_FILE=/path/to/your.journal   # or use ~/.hledger.journal
make data     # runs ./hledger-charts, writes charts/<slice>/*.csv
make serve    # starts a local web server on :8000
```

Then open http://127.0.0.1:8000 (redirects to `thisyear.html`), or open any
of the 3 pages directly. Re-run `make data` any time you want to refresh the
charts with the latest journal entries.

## Structure

Each time slice has its own self-contained folder under `datasets/` and
`charts/`:

```
datasets/<slice>/common.args      shared flags + period expression for that slice
datasets/<slice>/*.args           one per hledger query, @-includes common.args
charts/<slice>/*.report           combines one or more datasets into a named CSV
charts/<slice>/*.json             Vega-Lite spec reading that CSV
```

Time-slicing is done with hledger's smart-date period expressions
(`-p thisyear`, `-p lastmonth`, `-b 2 months ago -e thismonth`), so nothing
needs to be updated as time passes — re-running `make data` always picks up
the correct "this year" / "last month" window relative to today.

## Customizing

- `datasets/<slice>/expenses.args` and `income.args` assume standard
  top-level account names (`expenses`, `revenue`/`income`). If your chart of
  accounts differs, edit the regexes there.
- `--value=then --cost` (in each slice's `common.args`) are safe no-ops for a
  single-currency journal. If you use multiple currencies, pin one with e.g.
  `--value=then,USD`.
- `expensecategories.args` uses `--depth=2` to group expenses by top-level
  category. Increase the depth for finer-grained breakdowns.
- `datasets/alltime/networth.args` sums `^assets` and `^liabilities` at
  depth 0. This only produces a meaningful chart if your journal actually
  tracks asset/liability account balances — if it's income/expense-only,
  `alltime.html`'s net worth chart will render blank.
