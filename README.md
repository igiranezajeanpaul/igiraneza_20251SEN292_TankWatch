TankWatch: Vehicle Fuel Theft Detection System
Student: Igiraneza Jean Paul · ID: 20251SEN292 · Group: I  
Course: INSY 8311, Database Development with PL/SQL · Instructor: Eric Maniraguha
Problem statement
In my line of work we manage trucks, so we have to watch their fuel consumption and make sure no fuel is stolen. Fuel can be taken from a parked vehicle without anyone noticing, and without records it is hard to say when it happened or how much is gone.
But a lower tank reading does not always mean theft: stopping on an incline can distort fuel level readings, so a car on a slope may seem to lose fuel that reappears once it moves.
Objectives
Main: build an Oracle PL/SQL database that flags possible fuel theft from parked vehicles and clears drops that are only temporary.
Store vehicle, trip, tank and refuel data in tables in third normal form.
Raise, confirm or clear fuel-drop alerts and detect overstated refuel claims.
Audit every change of alert status and prevent alerts from being deleted.
Show alerts and fuel use on a dashboard, and test the rules against known simulated events.
How detection works
Step	Rule
Suspect	Level at previous trip end minus parked level is more than 3 L
Confirm	After moving, previous end minus settled level is still more than 3 L
Clear	Otherwise (slope or noise)
Refuel during the stop	Compare with the level just before refuelling
Overstated refuel	Claimed litres exceed the measured increase by more than 3 L
Data source
Vehicle Energy Dataset (VED), Apache License 2.0: 5 petrol cars, 533,433 raw records, 769 trips.
VED has no tank, refuel or theft data, so I simulated those records and labelled them. The data comes from cars, not trucks. Details and steps to reproduce: data/README.md.
My Python prototype of the rule confirmed 42 of 42 simulated thefts with no false confirmation. I wrote both the simulation and the rule, so this only shows that the logic works, not how accurate it would be on real vehicles.
Innovation
Slope-aware two-step alerting: a drop stays suspected until the car moves and the fuel settles.
Analytics dashboard (Power BI) connected to the Oracle database. Business rules stay in PL/SQL.
Planned tables
`vehicles`, `trips`, `tank\_readings`, `refuels`, `alerts`, `audit\_log`, `simulated\_events` (testing only).
Planned PL/SQL features
Package `tankwatch\_pkg`
Procedures: `check\_parked`, `check\_settled`, `check\_refuel`, `resolve\_alert`, `process\_vehicle`
Functions: `missing\_litres`, `vehicle\_loss\_l`
Cursor over each vehicle's trips in time order
Triggers: audit alert status changes, reject invalid refuels, block deleting alerts
Exceptions: unknown vehicle, missing previous trip, invalid litres, alert already closed
Repository
Folder	Content
`docs/research/`	Research log
`docs/proposal/`	Proposal (Word and PDF)
`docs/presentation/`	Phase 0 presentation (PowerPoint and PDF)
`data/`	Processed data and scripts
References
Biernacki, P., & Libal, U. (2025). Fuel level estimation in tank of truck in motion. International Journal of Electronics and Telecommunications, 71(2), 413–418. https://doi.org/10.24425/ijet.2025.153587
Oh, G. S. (n.d.). VED (Vehicle Energy Dataset) [Data set]. GitHub. https://github.com/gsoh/VED
Oh, G. S., LeBlanc, D. J., & Peng, H. (2019). Vehicle Energy Dataset (VED), a large-scale dataset for vehicle energy consumption research. arXiv. https://arxiv.org/abs/1905.02081
Oracle. (n.d.). DML triggers. In Database PL/SQL language reference (Release 19). https://docs.oracle.com/en/database/oracle/oracle-database/19/lnpls/dml-triggers.html
TAPA EMEA. (2022). 18 months of cargo crime: Europe, Middle East & Africa region. https://tapaemea.org/wp-content/uploads/2022/10/TAPA-EMEA-18-month-Cargo-Theft-Report-to-30-June-2022.pdf
Wialon. (n.d.). How to get rid of false fuel drains. https://help.wialon.com/en/wialon-hosting/expert-articles/fuel/how-to-get-rid-of-false-fuel-drains
Yamini Devi, J., Murki, K., Hanmanthu, B., Ram, A., & Kamran, M. (2023). An efficient novel approach for detection of fuel monitoring system through IoT sensors for a sustainable environment. E3S Web of Conferences, 430, 01095. https://doi.org/10.1051/e3sconf/202343001095
