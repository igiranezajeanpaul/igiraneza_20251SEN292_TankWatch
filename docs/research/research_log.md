# TankWatch research log

Student: Igiraneza Jean Paul (20251SEN292) · INSY 8311

| # | Source (APA) | Type | Link | Key finding | Gap it shows |
|---|---|---|---|---|---|
| 1 | Biernacki, P., & Libal, U. (2025). Fuel level estimation in tank of truck in motion. *International Journal of Electronics and Telecommunications, 71*(2), 413–418. | Research paper | https://doi.org/10.24425/ijet.2025.153587 | A particle filter and digital filters estimate the level in a moving truck; braking or stopping on an incline can cause a refuelling to be detected when there is none (p. 415). | Incline is not corrected for (a gyroscope is proposed as future work, p. 418) and theft detection is not tested. |
| 2 | Yamini Devi, J., Murki, K., Hanmanthu, B., Ram, A., & Kamran, M. (2023). An efficient novel approach for detection of fuel monitoring system through IoT sensors for a sustainable environment. *E3S Web of Conferences, 430*, 01095. | Research paper | https://doi.org/10.1051/e3sconf/202343001095 | An ultrasonic sensor and microcontroller raise an alarm and send a GSM message when the rate of level change passes a threshold. | The threshold value is not given, no accuracy or false-alarm results are reported, and tank tilt is not handled. |
| 3 | TAPA EMEA. (2022). *18 months of cargo crime: Europe, Middle East & Africa region.* | Report / statistic | https://tapaemea.org/wp-content/uploads/2022/10/TAPA-EMEA-18-month-Cargo-Theft-Report-to-30-June-2022.pdf | Fuel was the product category with most thefts in January–June 2022: 167, or 5.6% of all recorded crimes (p. 9). | Covers reported cargo crime, not personal cars, and does not show how a single owner could detect a loss. |
| 4 | Wialon. (n.d.). *How to get rid of false fuel drains.* | Existing system | https://help.wialon.com/en/wialon-hosting/expert-articles/fuel/how-to-get-rid-of-false-fuel-drains | A commercial platform detects fuel drains and lists causes of false ones (sloshing, jumps at start or stop, tank shape and others) with filters and settings against them. | The article does not mention parking on a slope; reducing false drains depends on tuning settings. |
| 5 | Oh, G. S. (n.d.). *VED (Vehicle Energy Dataset)* [Data set]. GitHub. | Dataset | https://github.com/gsoh/VED | Real driving records from 383 cars, November 2017 to November 2018, including speed, mass air flow and fuel trims; Apache 2.0 licence. | No tank level, refuel or theft records, so these must be simulated and labelled. |
| 6 | Oh, G. S., LeBlanc, D. J., & Peng, H. (2019). *Vehicle Energy Dataset (VED), a large-scale dataset for vehicle energy consumption research.* arXiv. | Research paper | https://arxiv.org/abs/1905.02081 | Describes how VED was collected with OBD-II loggers and de-identified; 264 of the vehicles are petrol cars. | The study is about energy use, not fuel loss or theft. |
| 7 | Oracle. (n.d.). DML triggers. In *Database PL/SQL language reference* (Release 19). | Technical source | https://docs.oracle.com/en/database/oracle/oracle-database/19/lnpls/dml-triggers.html | Triggers on insert, update and delete can log changes and reject invalid data; compound triggers avoid the mutating-table error. | General documentation: the fuel rules themselves must be designed for this project. |

## What I took from this
- One low reading is not enough evidence, so my alerts start as *suspected* and are decided after the vehicle moves.
- I should state my limits openly and count false alarms, not only the thefts I catch.
- Every alert and change should be recorded, so I can check a decision later.
