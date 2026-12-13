# Phase III: database setup

Scripts that create the TankWatch pluggable database on my own laptop (Oracle Database 21c, container database ORCL).

| Item | Value |
|---|---|
| PDB | `mon_20251sen292_igiraneza_t_db` (30 characters; the project name is shortened to `t` to fit the limit) |
| Admin user | `igiraneza_admin`, DBA role inside the PDB |
| Tablespaces | `tankwatch_data` (100M, up to 1G), `tankwatch_idx` (50M, up to 500M), `tankwatch_temp` (50M, up to 500M), all growing 10M at a time |
| EM Express | https://localhost:5592/em (55 + the last two digits of 20251SEN292) |

## Running order

Run the scripts in SQL*Plus, from this folder, in this order.

| Script | Connect as | What it does |
|---|---|---|
| `01_create_pdb.sql` | `sqlplus sys@//localhost:1521/ORCL as sysdba` | Creates the PDB, opens it and saves its state |
| `02_create_user.sql` | `sqlplus sys@//localhost:1521/ORCL as sysdba` | Grants DBA to the admin user, sets the EM Express port, then connects as the admin user |
| `03_tablespaces.sql` | `sqlplus igiraneza_admin/<your_password>@//localhost:1521/mon_20251sen292_igiraneza_t_db` | Creates the three tablespaces and sets the user's defaults and quotas |
| `04_archive_log.sql` | `sqlplus / as sysdba` | Shows the archive log mode, then restarts the CDB in ARCHIVELOG mode |
| `05_verify.sql` | `sqlplus igiraneza_admin/<your_password>@//localhost:1521/mon_20251sen292_igiraneza_t_db` | Checks everything and writes `05_verify_output.txt` |

Inside SQL*Plus, start a script with `@01_create_pdb.sql`.

Script 04 restarts the whole database, so it must run in SQL*Plus, not SQL Developer, and only on my own installation, never on the shared lab server.

No password is stored in these scripts. 01 and 02 ask for the admin password when they run (`ACCEPT ... HIDE`), and the commands above use `<your_password>` as a placeholder.
