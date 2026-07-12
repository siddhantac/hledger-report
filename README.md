# finance-charts

Minimal hledger + Vega-Lite dashboard, split into time-sliced pages. Pattern
cloned from [hledger-vega](https://github.com/xitian9/hledger-vega).

- `2020.html` … `2026.html` — one page per year. Each has a summary-cards
  row (Income/Expenses/Investments/Assets), then switches between two chart
  layouts via a month dropdown:
  - **All months** (year layout): income vs expenses by month (side by side
    with net savings by month), expense categories bar, expense-categories
    pie+table, investments pie+table.
  - **A specific month** (month layout): expense categories bar,
    expense-categories pie+table, investments pie+table. Income vs
    expenses/net savings are hidden — filtered to one month they'd just be a
    single bar, which isn't useful. The cards row stays, updated to that
    month's numbers.
- `lastmonth.html` — always the month layout: summary-cards row, expense
  categories bar, expense-categories pie+table, investments pie+table. No
  dropdown (there's only one month to show).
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
are fixed (`-p 2020`, `-p 2021`, ... `-p 2026`), not relative — adding a new
year (e.g. 2027) means copying `datasets/2026/` and `charts/2026/` to a new
folder, updating the period, adding a new `<year>.html`, and adding that
year to the nav `<select>` on every page (see "Yearly Reports nav" below).
The `alltime` page's year-by-year charts pick up new years automatically
with no changes needed.

### Yearly Reports nav

Every page's nav has a `<select>` listing every year page (2020–2026) that
navigates via `location.href` on change, instead of one `<a>` per year —
avoids the nav bar growing forever as more years are added. On a year page,
that year is pre-selected; on `lastmonth.html`/`alltime.html` a "Yearly
Reports" placeholder is selected instead.

### Month dropdown (year pages)

Each year page has a `<select id="monthSelect">` wired via a small script
to call `view.signal('monthSelect', value).run()` on all five embedded
chart views. Each chart's Vega-Lite spec declares an unbound `monthSelect`
param and a `filter` transform (`monthSelect == 'All' || datum.period ==
monthSelect`), so one dropdown drives all the charts at once. This requires
the underlying dataset to have monthly granularity (`--monthly`) even for
charts whose default view is an annual total — `expensecategories.args`
adds `--monthly` for exactly this reason; when "All months" is selected the
filter is a no-op and the `sum` aggregate in the chart spec reproduces the
same annual total as before.

### Pie charts and tables (year pages, `lastmonth.html`)

Each pie chart has a plain HTML `<table>` next to it showing the same
numbers (Vega-Lite has no tabular mark worth using here). The table is
populated by a small vanilla JS helper, inlined in each page: fetch the same
CSV the pie chart reads, parse it, group by account, sum, sort descending.

The investments pie/table (`charts/{<year>,lastmonth}/investments.json`) is
different from every other chart: it shows a point-in-time balance, not a
period sum. On year pages, "All months" shows the *latest available*
balance (via a `joinaggregate` max-period + conditional filter transform),
and a specific month shows the balance as of that month's end — summing
across months would double-count a balance that persists month to month.

### Investments dataset

`datasets/{<year>,lastmonth}/investments.args` uses the account regex
`^assets:investment` — **edit this to match your own chart of accounts**;
there's no universal convention for where investment holdings live (e.g.
some journals use direct broker names like `assets:brokerage:etrade` with
no common "investments" node). It uses `--depth=3`, not `--depth=2`, because
`assets:investment` is itself depth 2 — depth 3 is needed to see the
sub-holdings underneath it (brokerage account, 401k, etc.) rather than one
collapsed total.

### Display-friendly account names (`--drop`)

`expensecategories.args` and `investments.args` add `--drop=N` so charts and
tables show bare names (`rent`, `401k`) instead of full account paths
(`expenses:rent`, `assets:investment:401k`). The drop count matches the
`--depth`: `expensecategories.args` is `--depth=2 --drop=1` (drop the
`expenses` root); `investments.args` is `--depth=3 --drop=2` (drop `assets`
and `investment`). If you change the depth or the account regex, recompute
the drop count — get it wrong and you'll either see no change or an empty
account name.

### Summary cards row

Every year page and `lastmonth.html` show a top row of four cards (Income,
Expenses, Investments, Assets). Income/Expenses come from
`incomevsexpenses.csv`; Investments/Assets are point-in-time balances (see
above) via a `datasets/{<year>,lastmonth}/assets.args` dataset
(`--historical --depth=0 ^assets`, i.e. every asset account, not just
investments). `lastmonth.html` also has a data-only (no chart)
`incomevsexpenses.csv` feeding its cards, generated from
`datasets/lastmonth/{expenses,income}.args`.

### Themes

Every page has a row of theme radio buttons (Default, Dark, Quartz, Vox,
FiveThirtyEight, ggplot2) below the nav bar, using
[vega-themes](https://github.com/vega/vega-themes). Picking one re-embeds
every chart on the page with that theme's Vega config and remembers your
choice (via `localStorage`) across every page. Defaults to **Vox** on first
visit.

Cards, tables, and the page background also restyle to match, via CSS
custom properties (`--bg`, `--card-bg`, `--border`, `--muted`, `--accent`,
etc.) that a small hand-authored palette (`chromePalettes` in each page's
script) sets on theme change — this is a separate palette from the Vega
theme itself, loosely matched to it (reusing each theme's own signature
color for `--accent` where one exists). Nav links and the theme-picker
labels aren't wired to the palette and keep their default styling.

## Customizing

- `datasets/<slice>/expenses.args` and `income.args` assume standard
  top-level account names (`expenses`, `revenue`/`income`). If your chart of
  accounts differs, edit the regexes there.
- `--value=then --cost` (in each slice's `common.args`) are safe no-ops for a
  single-currency journal. If you use multiple currencies, pin one with e.g.
  `--value=then,USD`.
- `expensecategories.args` uses `--depth=2` to group expenses by top-level
  category. Increase the depth for finer-grained breakdowns.
- `investments.args` uses `--depth=3` and `^assets:investment` — see above,
  edit the regex/depth to match your own accounts.
- `datasets/alltime/networth.args` sums `^assets` and `^liabilities` at
  depth 0. This only produces a meaningful chart if your journal actually
  tracks asset/liability account balances — if it's income/expense-only,
  `alltime.html`'s net worth chart will render blank.
- Page width is capped via `body { max-width: 75%; margin: 0 auto; }` in
  each page's `<style>` block — adjust there if you want it wider/narrower.
- The `.theme-picker` radio list is hardcoded per page (same
  no-shared-partial convention as nav). To add/remove a theme option, edit
  the `<label>` list and make sure the `value` matches a key on
  `vegaThemes` (see its [README](https://github.com/vega/vega-themes) for
  the full list — `carbong10`, `excel`, `googlecharts`, `latimes`,
  `powerbi`, `urbaninstitute` are also available but not currently wired
  in). Keep `vega-themes` pinned to `2.x` — `3.x` is ESM-only and won't work
  with this project's plain `<script src>` tags.
