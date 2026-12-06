# Database Assignment 4 — Connect, Summarize & Compare

- **Student:** Marwan Mohamed Esam
- **Track:** Backend .NET
- **Database:** `LmsTrainingLab` (SQL Server / T-SQL)

## Repository Structure

```text
.
├── README.md
├── queries/
│   └── assignment-4.sql          # All 20 tasks (-- Task 01 … -- Task 20)
└── performance/
    ├── TASK-20.md                # Developer A vs. Developer B investigation report
    └── screenshots/
        ├── 01-dev-a-actual-plan.png
        ├── 02-dev-b-actual-plan.png
        ├── 03-dev-a-statistics-io-time.png
        ├── 04-dev-b-statistics-io-time.png
        └── 05-five-runs-results.png
```

## How to Run the Script

1. Restore and connect to a fresh copy of the **`LmsTrainingLab`** database in SQL Server Management Studio (SSMS), Azure Data Studio, or VS Code (MSSQL extension).
2. Make sure `LmsTrainingLab` is selected as the active database (`USE LmsTrainingLab;`).
3. Open `queries/assignment-4.sql` and execute it from top to bottom.
   - Tasks are labeled `-- Task 01` through `-- Task 20` in order.
   - To inspect execution plans for **Task 20**, enable **Include Actual Execution Plan** (`Ctrl + M` in SSMS) before running the Task 20 queries.
4. For the full Task 20 performance analysis and measurements, see [`performance/TASK-20.md`](performance/TASK-20.md).
