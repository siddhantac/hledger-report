# finance-charts

Minimal hledger + Vega-Lite dashboard, split into time-sliced pages. Pattern
cloned from [hledger-vega](https://github.com/xitian9/hledger-vega).

- `2026.html` — income vs expenses by month, net savings by month, and
  expense categories, for the year 2026. A month dropdown filters all three
  charts down to a single month (or "All months" for the year total).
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

Then open http://127.0.0.1:8000 (redirects to `2026.html`), or open any page
directly. Re-run `make data` any time you want to refresh the charts with the
latest journal entries.

## Structure

Each page has its own self-contained folder under `datasets/` and `charts/`:

```
datasets/<slice>/common.args      shared flags + period expression for that slice
datasets/<slice>/*.args           one per hledger query, @-includes common.args
charts/<slice>/*.report           combines one or more datasets into a named CSV
charts/<slice>/*.json             Vega-Lite spec reading that CSV
```

`lastmonth`'s dataset uses hledger's smart-date period expressions
(`-p lastmonth`, `--begin=2 months ago --end=thismonth`), so it always
tracks the correct window relative to today with no maintenance. Year pages
like `2026` are fixed (`-p 2026`), not relative — adding a new year (e.g.
2027) means copying the `datasets/2026/` and `charts/2026/` folders to a new
`2027` folder, updating the period to `-p 2027`, adding a `2027.html`, and
updating the nav links across pages (see below). The `alltime` page's
year-by-year charts pick up new years automatically with no changes needed.

### Month dropdown (year pages)

`2026.html` has a `<select id="monthSelect">` wired via a small script to
call `view.signal('monthSelect', value).run()` on all three embedded chart
views. Each chart's Vega-Lite spec declares an unbound `monthSelect` param
and a `filter` transform (`monthSelect == 'All' || datum.period == monthSelect`),
so one dropdown drives all three charts at once. This requires the
underlying dataset to have monthly granularity (`--monthly`) even for charts
whose default view is an annual total — `datasets/2026/expensecategories.args`
adds `--monthly` for exactly this reason; when "All months" is selected the
filter is a no-op and the `sum` aggregate in the chart spec reproduces the
same annual total as before.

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
