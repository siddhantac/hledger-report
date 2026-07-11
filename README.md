# finance-charts

Minimal hledger + Vega-Lite dashboard: income vs expenses, and expense
categories. Pattern cloned from
[hledger-vega](https://github.com/xitian9/hledger-vega).

## Usage

```sh
export LEDGER_FILE=/path/to/your.journal   # or use ~/.hledger.journal
make data     # runs ./hledger-charts, writes charts/*.csv
make serve    # starts a local web server on :8000
```

Then open http://127.0.0.1:8000 in a browser.

Re-run `make data` any time you want to refresh the charts with the latest
journal entries.

## Customizing

- `datasets/expenses.args` and `datasets/income.args` assume standard
  top-level account names (`expenses`, `revenue`/`income`). If your chart of
  accounts differs, edit the regexes there.
- `datasets/common.args` uses `--value=then --cost --monthly`. These are
  safe no-ops for a single-currency journal. If you use multiple
  currencies, pin one with e.g. `--value=then,USD`.
- `datasets/expensecategories.args` uses `--depth=2` to group expenses by
  top-level category. Increase the depth for finer-grained breakdowns.
