# Task 20 — Developer A vs. Developer B

## 1. Same result?
Rows returned by A: **419,597** Rows returned by B: **419,597** How I proved they are identical: **Ran `EXCEPT` in both directions (`(Query A EXCEPT Query B)` and `(Query B EXCEPT Query A)`). Both returned 0 rows, and both queries returned the exact same row count (`419,597`) with the same `ORDER BY s.StudentNumber, s.Id` ordering.**

## 2. Actual execution plans
![Developer A plan](screenshots/01-dev-a-actual-plan.png)
![Developer B plan](screenshots/02-dev-b-actual-plan.png)

## 3. Operators
SQL Server's query optimizer compiled **both** Developer A (`INNER JOIN` + `SELECT DISTINCT`) and Developer B (`WHERE EXISTS`) into the **exact same execution plan** (50.00% vs. 50.00% relative cost, Degree of Parallelism = 16). Because `s.Id` is the Primary Key (guaranteed unique) of `[identity].StudentProfiles` and Developer A only selects columns from `StudentProfiles`, the optimizer proves that `INNER JOIN + DISTINCT` is logically equivalent to a `Left Semi Join` (`EXISTS`) and eliminates `DISTINCT` completely.

Reading the plan from right to left:

1. **Index Scan on `[identity].[StudentProfiles].[UQ_StudentProfiles_StudentNumber]`**
   - **Physical operator:** Index Scan (Batch Mode on RowStore)
   - **Logical operator:** Index Scan
   - **What it does:** Reads all `419,597` rows (`2,343` logical reads, 16 parallel executions / 476 batches) from the nonclustered unique index on `StudentNumber` (which automatically includes the clustered key `Id`).
   - **Why SQL Server chose it:** This narrow covering nonclustered index contains both required columns (`StudentNumber` and `Id`), making it much cheaper in I/O than scanning the full clustered table.

2. **Index Scan on `[delivery].[Enrollments].[UQ_Enrollments_SectionStudent]`**
   - **Physical operator:** Index Scan (Batch Mode on RowStore)
   - **Logical operator:** Index Scan
   - **What it does:** Reads all `2,038,870` enrollment rows (`17,919` logical reads, 16 parallel executions / 2,275 batches) as the Hash Match probe input to the Adaptive Join.
   - **Why SQL Server chose it:** It is a narrow covering index containing `StudentId`, and Batch Mode scanning is fast when probing a large hash table (`419.6K` build rows).

3. **Index Seek on `[delivery].[Enrollments].[IX_Enrollments_StudentStatus]`**
   - **Physical operator:** Index Seek (Row Mode)
   - **Logical operator:** Index Seek
   - **What it does:** Candidate Nested Loops probe branch for the Adaptive Join. **Actual rows read = `0`, Number of executions = `0`.**
   - **Why SQL Server chose it:** Included as the Nested Loops fallback path inside the Adaptive Join. At runtime, because the build input (`419,597` students) exceeded the adaptive row threshold, SQL Server chose the Hash Match branch and never executed this Index Seek.

4. **Adaptive Join (`Left Semi Join`)**
   - **Physical operator:** Adaptive Join (dynamically executed as **Hash Match** at runtime)
   - **Logical operator:** **Left Semi Join**
   - **What it does:** Builds a hash table from `StudentProfiles` (`419,597` rows) and probes it with `Enrollments` (`2,038,870` rows), outputting each matching student **at most once** (`419,597` rows output vs. `116,375` estimated).
   - **Why SQL Server chose it:** Batch Mode Adaptive Join lets SQL Server defer the Hash Match vs. Nested Loops choice until runtime after observing the actual build row count, and `Left Semi Join` satisfies both `EXISTS` and `INNER JOIN + DISTINCT` on unique `StudentProfiles.Id`.

5. **Sort**
   - **Physical operator:** Sort
   - **Logical operator:** Sort
   - **What it does:** Sorts the `419,597` output rows by `s.StudentNumber, s.Id`.
   - **Why SQL Server chose it:** Required to satisfy `ORDER BY s.StudentNumber, s.Id` because the parallel Hash-based Adaptive Join does not preserve the index order of `StudentNumber`.

6. **Parallelism (`Gather Streams`)**
   - **Physical operator:** Parallelism
   - **Logical operator:** Gather Streams
   - **What it does:** Collects and merges the sorted streams from the 16 parallel worker threads back into a single ordered stream.
   - **Why SQL Server chose it:** The query cost (`~15.82`) exceeded the Cost Threshold for Parallelism, so SQL Server ran the scan, join, and sort in parallel (DOP = 16) and needed `Gather Streams` to return a single ordered result set to `SELECT`.

7. **SELECT**
   - **What it does:** Root iterator returning the final `419,597` rows to the client (Estimated Subtree Cost: `15.8207` for A, `15.8205` for B; Memory Grant: `66 MB` for A, `64 MB` for B).

## 4. Duplicate enrollments
In **both** plans, duplicate enrollments are eliminated inside the **Adaptive Join (`Left Semi Join`)** operator—**before** the `Sort` and without any `Distinct Sort` or `Aggregate` operator.

- **Developer B (`WHERE EXISTS`)** naturally maps to a `Left Semi Join`: once a student in the hash table matches its first enrollment from `delivery.Enrollments`, that student is emitted once and any additional enrollments for the same `StudentId` are ignored.
- **Developer A (`INNER JOIN` + `SELECT DISTINCT`)** does **not** materialize all `2,038,870` joined rows and deduplicate them afterward. Because `StudentProfiles.Id` is a Primary Key and no columns from `Enrollments` are returned, SQL Server's optimizer rewrites Developer A into the exact same `Left Semi Join` inside the `Adaptive Join`, removing duplicates at the exact same point in the plan as Developer B.

## 5. Seek / Scan / Sort / Aggregate
- **Index Scan:**
  - `[identity].[StudentProfiles]` using `[UQ_StudentProfiles_StudentNumber]` (both plans, `419,597` rows read).
  - `[delivery].[Enrollments]` using `[UQ_Enrollments_SectionStudent]` (both plans, `2,038,870` rows read).
- **Index Seek:**
  - `[delivery].[Enrollments]` using `[IX_Enrollments_StudentStatus]` (present in both plans as the unused Nested Loops branch of the Adaptive Join; **`0` executions and `0` rows read**).
- **Table Scan:** None in either plan.
- **Sort:** Present in both plans (`419,597` rows) to satisfy `ORDER BY s.StudentNumber, s.Id` after the parallel Hash-based Adaptive Join.
- **Aggregate:** None in either plan (the optimizer eliminated `DISTINCT` by rewriting Developer A to a `Left Semi Join`).

## 6. STATISTICS IO and TIME
![Developer A statistics](screenshots/03-dev-a-statistics-io-time.png)
![Developer B statistics](screenshots/04-dev-b-statistics-io-time.png)

- **Logical reads (identical for A and B):**
  - `Enrollments`: `17,919` logical reads (`Scan count 17`)
  - `StudentProfiles`: `2,343` logical reads (`Scan count 17`)
  - **Total:** `20,262` logical reads
- **Physical reads:** `0` for both A and B (warm cache).
- **Single-run execution times shown in screenshots:**
  - Developer A: CPU time = `952 ms`, elapsed time = `122 ms`
  - Developer B: CPU time = `991 ms`, elapsed time = `165 ms`

## 7. Five runs after warm-up
![Five runs results](screenshots/05-five-runs-results.png)

| Run | Order | A elapsed (ms) | B elapsed (ms) |
|-----|--------|----------------|----------------|
| 1 | A → B | 125 | 169 |
| 2 | B → A | 178 | 155 |
| 3 | A → B | 193 | 244 |
| 4 | B → A | 284 | 325 |
| 5 | A → B | 291 | 326 |
| Avg | | 214.2 | 243.8 |

*(CPU time across the 5 runs — Dev A: 993, 1184, 1053, 1081, 1043 → Avg **1070.8 ms**; Dev B: 996, 971, 1079, 921, 1032 → Avg **999.8 ms**.)*

## 8. Comparison
| Metric | Developer A | Developer B |
|---------------------------|-------------|-------------|
| Returned rows | 419,597 | 419,597 |
| Logical reads | 20,262 (17,919 Enrollments + 2,343 StudentProfiles) | 20,262 (17,919 Enrollments + 2,343 StudentProfiles) |
| Physical reads | 0 | 0 |
| Average CPU time (ms) | 1070.8 | 999.8 |
| Average elapsed time (ms) | 214.2 | 243.8 |
| Main logical operators | Index Scan, Left Semi Join, Sort, Gather Streams | Index Scan, Left Semi Join, Sort, Gather Streams |
| Main physical operators | Index Scan (Batch), Adaptive Join (Hash Match), Sort, Parallelism | Index Scan (Batch), Adaptive Join (Hash Match), Sort, Parallelism |
| Estimated subtree cost | 15.8207 | 15.8205 |
| Final conclusion | Effectively tied (identical plan & logical I/O) | Effectively tied (identical plan & logical I/O; clearer & safer intent) |

## 9. Conclusion
**Which one is faster, and why?**
On this database and schema, **neither query is meaningfully faster—they are effectively tied.** SQL Server's optimizer compiles both Developer A and Developer B to the **exact same execution plan** (`Adaptive Join` running as a parallel Batch-Mode Hash `Left Semi Join` followed by a `Sort` and `Gather Streams`), producing **identical logical reads (`20,262`)** and virtually identical estimated subtree cost (`15.8207` vs. `15.8205`). Across the 5 alternating warm runs, Developer A had slightly lower average elapsed time (`214.2 ms` vs. `243.8 ms`), while Developer B had slightly lower average CPU time (`999.8 ms` vs. `1070.8 ms`); both differences are within normal parallel thread-scheduling and client result-rendering variance rather than a plan difference.

**Could the answer flip if the data grows or the indexes change?**
**Yes.** The only reason Developer A tied Developer B here is that SQL Server could prove `StudentProfiles.Id` is unique (via its Primary Key) and collapse `INNER JOIN + DISTINCT` into a `Left Semi Join`:

1. **Schema / query changes that break uniqueness simplification:** If a column from `Enrollments` is added to the `SELECT` list, or if the uniqueness constraint/Primary Key on `StudentProfiles.Id` is missing, SQL Server can no longer rewrite Developer A into a `Left Semi Join`. Developer A would then have to materialize all joined rows (multiplying rows by every enrollment per student) and run a `Distinct Sort` or `Hash Aggregate`, whereas Developer B would still use a `Left Semi Join`. As the number of enrollments per student grows, **Developer B would win decisively.**
2. **Data size & selectivity changes:** If `StudentProfiles` is heavily filtered (few outer rows) while `Enrollments` grows very large, the `Adaptive Join` can switch at runtime from **Hash Match + Index Scan** (`UQ_Enrollments_SectionStudent`) to **Nested Loops + Index Seek** (`IX_Enrollments_StudentStatus`), short-circuiting on the first matching enrollment per student instead of scanning all enrollments.
3. **Index changes:** Dropping the covering nonclustered indexes (`UQ_StudentProfiles_StudentNumber` or `UQ_Enrollments_SectionStudent`) would force wider Clustered Index Scans and much higher logical reads. Conversely, an index/join strategy that preserves `StudentNumber, Id` ordering (e.g., a Merge or Nested Loops Left Semi Join) could eliminate the `Sort` operator altogether.

**Recommendation:** Even though both queries perform identically right now, **Developer B (`WHERE EXISTS`)** is the better choice for production code because it directly communicates the business requirement (*"students with at least one enrollment"*) and does not rely on optimizer rewrites to avoid expensive `DISTINCT` work in the future.
