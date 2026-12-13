# Innovation: Power BI dashboard

The fleet manager should not have to write SQL to see where fuel is going. This dashboard puts the results of the TankWatch detection run on one page. It reads straight from my PDB through four read-only views, and it signs in with an account that can do nothing except read those views.

![TankWatch fuel loss board](screenshots/04_dashboard_page.png)

## What it shows

| Part | What the manager learns |
|---|---|
| Five cards | 135.31 litres lost, 14 confirmed thefts, 9 overstated refuels, 22 alerts still waiting for review, 14 denied change attempts |
| Confirmed litres lost per vehicle | Which vehicles to check first (557 and 500 lost the most) |
| Litres lost per day, with the running total | When the losses happened during the week of 21 to 27 February 2018 |
| Fuel alerts from the detection run | Every alert: vehicle, day, type, CONFIRMED or CLEARED, missing litres, OPEN or CLOSED |
| Change attempts per account | Allowed and denied DML attempts from the audit log, per database user |

The measures are written in DAX: `Litres lost`, `Confirmed thefts`, `Overstated refuels`, `Awaiting review`, `Denied attempts` and `Change attempts`. Clicking a bar or a row filters the rest of the page.

## Tool and version

- Power BI Desktop 2.160.1233.0, 64-bit (November 2026), from the Microsoft Store
- Built-in Oracle connector (no Oracle client needed), Import mode
- Theme: [`tankwatch_theme.json`](tankwatch_theme.json), the same colours as the data pipeline diagram

## Files

| File | Purpose |
|---|---|
| `sql/01_reporting_views.sql` | Creates `vw_bi_alerts`, `vw_bi_vehicle_loss`, `vw_bi_daily_loss` and `vw_bi_change_attempts`, all `WITH READ ONLY` |
| `sql/02_bi_account.sql` | Creates `tankwatch_bi_role`, the profile `tankwatch_bi_profile` and the user `tankwatch_bi`. Asks for the password, stores none |
| `sql/03_test_bi_account.sql` | Six checks that the account can read the views and nothing else |
| `TankWatch_dashboard.pbix` | The report. It holds no password; Power BI keeps credentials on the PC that signs in |
| `tankwatch_theme.json` | Report theme |
| `screenshots/` | Evidence, each showing the PDB name |

## How to run it

1. In SQL Developer or SQL*Plus, connect as `igiraneza_admin` to `//localhost:1521/mon_20251sen292_igiraneza_t_db` and run `sql/01_reporting_views.sql`, then `sql/02_bi_account.sql`. The second script asks for a password for `tankwatch_bi`; type your own.
2. Run `sql/03_test_bi_account.sql`. It asks for the same password and should print B01 to B06, all PASS.
3. Open `TankWatch_dashboard.pbix` in Power BI Desktop.
4. When Power BI asks for credentials, choose **Database** and enter:
   - Server: `localhost:1521/mon_20251sen292_igiraneza_t_db`
   - User name: `tankwatch_bi`
   - Password: `<your_password>`
5. Click **Refresh** on the Home tab. Any new trip, alert or change attempt in the PDB shows up on the page.

To build the connection from scratch instead: Get data, Oracle database, the server above, Import, then tick the four `VW_BI_` views under `IGIRANEZA_ADMIN`.

## Security

- The business rules stay in PL/SQL. Power BI only reads, so the triggers, the restricted-day rule and the audit log work the same whether the dashboard is open or not.
- `tankwatch_bi` has `CREATE SESSION` and `SELECT` on the four views, through a role. It cannot see any table. Results of `sql/03_test_bi_account.sql` (also in [`../tests/results/07_test_bi_account.txt`](../tests/results/07_test_bi_account.txt)):

| Check | Expected | Result |
|---|---|---|
| B01 read the alerts view | OK | PASS |
| B02 read the change-attempts view | OK | PASS |
| B03 read the `trips` table directly | ORA-942 | PASS |
| B04 insert a trip | ORA-942 | PASS |
| B05 close alerts through a view | ORA-1031 | PASS |
| B06 call `tankwatch_pkg.scan_all_trips` | ORA-6550 | PASS |

- The views are `WITH READ ONLY`, so even an UPDATE through a view is refused.
- `tankwatch_bi_profile` keeps the password rules of the staff profile (5 failed logins lock the account, 180-day password life, reuse limits, 30-minute idle time) but allows 10 sessions. Power BI opens several connections while it loads, and with the staff limit of 3 the first load failed with ORA-02391.
- No password is written in any file in this folder. The scripts use `ACCEPT ... HIDE` and this README uses `<your_password>`.

## Screenshots

| File | Shows |
|---|---|
| [`01_bi_account_tests.png`](screenshots/01_bi_account_tests.png) | `03_test_bi_account.sql` run as `TANKWATCH_BI` on `MON_20251SEN292_IGIRANEZA_T_DB`, B01 to B06 PASS |
| [`02_navigator_four_views.png`](screenshots/02_navigator_four_views.png) | Power BI connected to the PDB. Under `IGIRANEZA_ADMIN` the account sees only the four views |
| [`03_dashboard_in_power_bi.png`](screenshots/03_dashboard_in_power_bi.png) | The saved report open in Power BI Desktop |
| [`04_dashboard_page.png`](screenshots/04_dashboard_page.png) | The dashboard page on its own |
