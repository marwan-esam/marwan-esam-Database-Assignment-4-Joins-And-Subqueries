-- Task 01
SELECT 
  c.Code AS CourseCode,
  upper(c.Title) AS CourseTitle,
  d.Name AS DepartmentName,
  CAST(c.CreditHours AS INT) AS CreditHours,
  c.Price
FROM academic.Courses c
INNER JOIN academic.Departments d
  ON c.DepartmentId = d.Id
WHERE c.IsActive = 1
ORDER BY c.Price DESC, c.Code ASC;

-- Task 02
SELECT 
  d.Code AS DeptCode,
  d.Name AS Department,
  c.Code AS CourseCode,
  ISNULL(c.Title, 'No Courses Available') AS Course
FROM academic.Departments d
LEFT JOIN academic.Courses c 
  ON d.Id = c.DepartmentId
ORDER BY d.Name ASC, c.Title ASC;

-- Task 03
SELECT 
  sp.StudentNumber as StudentNo,
  CONCAT(u.FirstName, ' ', u.LastName) AS FullName,
  u.Email,
  ISNULL(u.PhoneNumber, 'Not Provided') AS Phone,
  sp.AdmissionDate AS Admitted,
  DATEDIFF(DAY, sp.AdmissionDate, CAST(SYSUTCDATETIME() AS DATE)) AS DaysSinceAdmission,
  sp.CurrentGpa AS GPA
FROM [identity].StudentProfiles as sp 
INNER JOIN [identity].Users as u
  ON sp.UserId = u.Id
ORDER BY sp.AdmissionDate DESC, sp.StudentNumber ASC;

-- Task 04
SELECT 
  c.Code,
  c.Title AS Course,
  CAST(c.CreditHours AS INT) AS CreditHours,
  c.Price
FROM academic.Courses as c
LEFT JOIN content.CourseModules as cm
  ON c.Id = cm.CourseId
WHERE c.IsActive = 1 AND cm.Id IS NULL
ORDER BY c.CreditHours DESC, c.Title ASC;

-- Task 05
SELECT 
  sp.StudentNumber as StudentNo,
  i.InvoiceNumber as Invoice,
  i.TotalAmount as Total,
  i.PaidAmount as Paid,
  i.TotalAmount - i.PaidAmount as Remaining,
  i.DueAtUtc AS Due,
  DATEDIFF(DAY, SYSUTCDATETIME(), i.DueAtUtc) AS DaysUntilDue
FROM finance.Invoices as i
INNER JOIN [identity].StudentProfiles as sp
  ON i.StudentId = sp.Id
WHERE i.PaidAmount < i.TotalAmount
ORDER BY Remaining DESC, Invoice ASC;


-- Task 06
SELECT 
  i.InvoiceNumber as Invoice,
  i.TotalAmount as InvoiceTotal,
  ISNULL(p.Amount, 0.00) as Payment,
  p.PaidAtUtc,
  CASE 
    WHEN p.Id IS NULL THEN 'No Qualifying Payment' ELSE 'Payment Recorded'
  END as [Status]
FROM finance.Invoices as i
LEFT JOIN finance.Payments as p
  ON i.Id = p.InvoiceId AND p.Amount >= 500
ORDER BY Invoice ASC, p.PaidAtUtc DESC;

-- Task 07
SELECT 
  c.Title as Course,
  CONCAT(c.Code, '-', s.SectionCode) as Section,
  t.Name as Term,
  s.Capacity as Seats,
  DATEDIFF(DAY, t.StartDate, t.EndDate) as TermLengthInDays
FROM delivery.Sections as s
INNER JOIN academic.Courses as c
  ON s.CourseId = c.Id
INNER JOIN delivery.AcademicTerms as t
  ON s.TermId = t.Id
WHERE c.IsActive = 1
ORDER BY t.StartDate DESC, Section ASC;

-- Task 08
SELECT 
  sp.StudentNumber as StudentNo,
  CONCAT(u.FirstName, ' ', u.LastName) as FullName,
  s.SectionCode as Section,
  e.EnrolledAtUtc,
  e.FinalScore,
  COALESCE(e.FinalGrade, 'Pending') as Grade
FROM delivery.Enrollments as e
INNER JOIN [identity].StudentProfiles as sp
  ON e.StudentId = sp.Id
INNER JOIN delivery.Sections as s
  ON e.SectionId = s.Id
INNER JOIN [identity].Users as u
  ON sp.UserId = u.Id
ORDER BY FinalScore DESC, StudentNo ASC;

-- Task 09
SELECT 
  c.Title as Course,
  cm.Title as Module,
  l.Title as Lesson,
  ISNULL(l.EstimatedMinutes, 0) as [Minutes],
  CASE 
    WHEN cm.Id IS NULL THEN 'Module Missing'
    WHEN l.Id IS NULL THEN 'Lesson Missing'
    when l.IsPublished = 0 THEN 'Draft' ELSE 'Ready'
  END AS [Status]
FROM academic.Courses as c
LEFT JOIN content.CourseModules as cm
  ON cm.CourseId = c.Id
LEFT JOIN content.Lessons as l
  ON l.ModuleId = cm.Id
ORDER BY Course ASC, cm.SortOrder ASC, l.SortOrder ASC;

-- Task 10
SELECT 
  ip.EmployeeNumber as EmployeeNo,
  CONCAT(u.FirstName, ' ', u.LastName) as Instructor,
  ip.AcademicTitle as Title,
  c.Title as Course,
  s.SectionCode as Section,
  DATEDIFF(MONTH, ip.HireDate, CAST(SYSUTCDATETIME() AS DATE)) as MonthsOfService,
  CASE 
    WHEN si.IsPrimary = 1 THEN 'Lead Instructor' ELSE 'Supporting Instructor'
  END AS Responsibility
FROM delivery.SectionInstructors as si
INNER JOIN [identity].InstructorProfiles as ip
  ON si.InstructorId = ip.Id
INNER JOIN delivery.Sections as s
  ON si.SectionId = s.Id
INNER JOIN academic.Courses as c
  ON s.CourseId = c.Id
INNER JOIN [identity].Users as u
  ON ip.UserId = u.Id
ORDER BY ip.HireDate ASC, Instructor ASC;

-- Task 11
SELECT 
  sp.StudentNumber as StudentNo,
  CONCAT(u.FirstName, ' ', u.LastName) as Name,
  c.Code,
  c.Title as Course,
  s.SectionCode as Section,
  c.PassingScore as PassMark,
  e.FinalScore as Score,
  (e.FinalScore - c.PassingScore) as Difference,
  CASE 
    WHEN e.FinalScore IS NULL THEN 'Pending'
    WHEN (e.FinalScore - c.PassingScore) >= 0 THEN 'Passed' ELSE 'Failed'
  END as Result
FROM delivery.Enrollments as e
INNER JOIN delivery.Sections as s
  ON e.SectionId = s.Id
INNER JOIN academic.Courses as c
  ON s.CourseId = c.Id
INNER JOIN [identity].StudentProfiles as sp
  ON e.StudentId = sp.Id
INNER JOIN [identity].Users as u
  ON sp.UserId = u.Id
ORDER BY Course ASC, Score DESC;

-- Task 12
SELECT 
  c.Title as Course,
  s.SectionCode as Section,
  s.Capacity,
  Count(*) as SeatsTaken,
  (s.Capacity - Count(*)) as SeatsLeft,
  CAST((100.00 * Count(*) / NULLIF(s.Capacity, 0)) AS DECIMAL(10, 2)) as Occupancy
FROM delivery.Enrollments as e
INNER JOIN delivery.Sections as s
  ON e.SectionId = s.Id
INNER JOIN academic.Courses as c
  ON s.CourseId = c.Id
INNER JOIN ref.EnrollmentStatuses as es
  ON e.EnrollmentStatusId = es.Id
WHERE es.CountsTowardCapacity = 1 AND c.IsActive = 1
GROUP BY 
  s.Id,
  c.Title,
  s.SectionCode,
  s.Capacity
HAVING COUNT(*) >= 20
ORDER BY Occupancy DESC, Section ASC;

-- Task 13
SELECT 
  c.Code,
  c.Title as Course,
  COUNT(*) as Graded,
  MAX(e.FinalScore) as Highest,
  MIN(e.FinalScore) as Lowest,
  CAST(AVG(e.FinalScore) AS DECIMAL(5, 2)) as Average,
  COUNT(CASE WHEN e.FinalScore >= c.PassingScore THEN 1 END) AS Passed,
  COUNT(CASE WHEN e.FinalScore < c.PassingScore THEN 1 END) AS Failed
FROM delivery.Enrollments as e
INNER JOIN delivery.Sections as s
  ON e.SectionId = s.Id
INNER JOIN academic.Courses as c
  ON s.CourseId = c.Id
WHERE e.FinalScore IS NOT NULL AND c.IsActive = 1
GROUP BY
  c.Code,
  c.Title
HAVING COUNT(*) >= 10 AND AVG(e.FinalScore) >= 85
ORDER BY Average DESC, c.Code ASC;

-- Task 14
SELECT 
  YEAR(e.EnrolledAtUtc) as Year,
  MONTH(e.EnrolledAtUtc) as MonthNo,
  DATENAME(MONTH, e.EnrolledAtUtc) as Month,
  COUNT(*) as Enrollments,
  COUNT(DISTINCT e.StudentId) as Students,
  COUNT(DISTINCT s.CourseId) as Courses
FROM delivery.Enrollments as e
INNER JOIN delivery.Sections as s
  ON e.SectionId = s.Id
WHERE 
  e.EnrolledAtUtc >= DATEFROMPARTS(YEAR(SYSUTCDATETIME()), 1, 1) 
  AND
  e.EnrolledAtUtc < DATEFROMPARTS(YEAR(SYSUTCDATETIME()) + 1, 1, 1)
GROUP BY 
  YEAR(e.EnrolledAtUtc),
  MONTH(e.EnrolledAtUtc),
  DATENAME(MONTH, e.EnrolledAtUtc)
HAVING COUNT(*) >= 20
ORDER BY Year ASC, MonthNo ASC;

-- Task 15
SELECT 
  Code,
  Title,
  Price
FROM academic.Courses
WHERE IsActive = 1 AND Price > (
  SELECT 
    AVG(Price)
  FROM academic.Courses
  WHERE IsActive = 1
)
ORDER BY Price DESC, Code ASC;

-- Task 16
SELECT 
  Code,
  Title as Course,
  CAST(CreditHours AS INT) as CreditHours,
  Price
FROM academic.Courses
WHERE IsActive = 1 AND CreditHours IN (
  SELECT DISTINCT TOP(2) CreditHours FROM academic.Courses WHERE IsActive = 1 ORDER BY CreditHours DESC
)
ORDER BY CreditHours DESC, Price DESC, Code ASC;

-- Task 17
SELECT 
  Code,
  Title as Course,
  CAST(CreditHours AS INT) as CreditHours,
  Price
FROM academic.Courses
WHERE IsActive = 1 AND Price = (
  SELECT 
    MAX(Price)
  FROM academic.Courses
  WHERE IsActive = 1 AND Price < (
    SELECT 
      MAX(Price)
    FROM academic.Courses
    WHERE IsActive = 1
  )
)
ORDER BY CreditHours DESC, Course ASC, Code ASC;

-- Task 18
SELECT 
  UPPER(d.Name) as Department,
  c.Code as CourseCode,
  c.Title as CourseName,
  c.Price
FROM academic.Courses as c
INNER JOIN academic.Departments as d
  ON c.DepartmentId = d.Id
WHERE c.IsActive = 1 AND c.Price = (
  SELECT MAX(c2.Price)
  FROM academic.Courses as c2
  WHERE c2.IsActive = 1 AND c2.DepartmentId = c.DepartmentId
)
ORDER BY Department ASC, CourseName ASC, CourseCode ASC;

-- Task 19
SELECT 
  CourseAverages.Department,
  COUNT(*) as GradedCourses,
  CAST(AVG(CourseAverages.AveragePerCourse) AS DECIMAL(5, 2)) as DepartmentAverage
FROM (
  SELECT 
    d.Name as Department,
    AVG(e.FinalScore) as AveragePerCourse
  FROM delivery.Enrollments as e
  INNER JOIN delivery.Sections as s
    ON e.SectionId = s.Id
  INNER JOIN academic.Courses as c
    ON s.CourseId = c.Id
  INNER JOIN academic.Departments as d
    ON c.DepartmentId = d.Id
  WHERE e.FinalScore IS NOT NULL
  GROUP BY d.Id, d.Name, c.Code
) AS CourseAverages
GROUP BY CourseAverages.Department
ORDER BY DepartmentAverage DESC, Department ASC;

-- Task 20
SET STATISTICS IO ON; SET STATISTICS TIME ON;

SELECT DISTINCT
  s.Id,
  s.StudentNumber
FROM [identity].StudentProfiles AS s
INNER JOIN delivery.Enrollments AS e
  ON e.StudentId = s.Id
ORDER BY s.StudentNumber, s.Id;

SELECT
  s.Id,
  s.StudentNumber
FROM [identity].StudentProfiles AS s
WHERE EXISTS (
  SELECT 1
  FROM delivery.Enrollments AS e
  WHERE e.StudentId = s.Id
)
ORDER BY s.StudentNumber, s.Id;

SET STATISTICS IO OFF; SET STATISTICS TIME OFF;

-- proof both return same number of rows
SELECT DISTINCT
  s.Id,
  s.StudentNumber
FROM [identity].StudentProfiles AS s
INNER JOIN delivery.Enrollments AS e
  ON e.StudentId = s.Id
EXCEPT
SELECT
  s.Id,
  s.StudentNumber
FROM [identity].StudentProfiles AS s
WHERE EXISTS (
  SELECT 1
  FROM delivery.Enrollments AS e
  WHERE e.StudentId = s.Id
)
ORDER BY s.StudentNumber, s.Id;

SELECT
  s.Id,
  s.StudentNumber
FROM [identity].StudentProfiles AS s
WHERE EXISTS (
  SELECT 1
  FROM delivery.Enrollments AS e
  WHERE e.StudentId = s.Id
)
EXCEPT
SELECT DISTINCT
  s.Id,
  s.StudentNumber
FROM [identity].StudentProfiles AS s
INNER JOIN delivery.Enrollments AS e
  ON e.StudentId = s.Id
ORDER BY s.StudentNumber, s.Id;

-- 5 alternating runs of both queries
SET NOCOUNT ON;
SET STATISTICS IO OFF;
SET STATISTICS TIME ON;

PRINT '=== Run 1: A -> B ===';
PRINT '-- Dev A';
SELECT DISTINCT
  s.Id,
  s.StudentNumber
FROM [identity].StudentProfiles AS s
INNER JOIN delivery.Enrollments AS e
  ON e.StudentId = s.Id
ORDER BY s.StudentNumber, s.Id;


PRINT '-- Dev B';
SELECT
  s.Id,
  s.StudentNumber
FROM [identity].StudentProfiles AS s
WHERE EXISTS (
  SELECT 1
  FROM delivery.Enrollments AS e
  WHERE e.StudentId = s.Id
)
ORDER BY s.StudentNumber, s.Id;

PRINT '=== Run 2: B -> A ===';
PRINT '-- Dev B';
SELECT
  s.Id,
  s.StudentNumber
FROM [identity].StudentProfiles AS s
WHERE EXISTS (
  SELECT 1
  FROM delivery.Enrollments AS e
  WHERE e.StudentId = s.Id
)
ORDER BY s.StudentNumber, s.Id;


PRINT '-- Dev A';
SELECT DISTINCT
  s.Id,
  s.StudentNumber
FROM [identity].StudentProfiles AS s
INNER JOIN delivery.Enrollments AS e
  ON e.StudentId = s.Id
ORDER BY s.StudentNumber, s.Id;

PRINT '=== Run 3: A -> B ===';
PRINT '-- Dev A';
SELECT DISTINCT
  s.Id,
  s.StudentNumber
FROM [identity].StudentProfiles AS s
INNER JOIN delivery.Enrollments AS e
  ON e.StudentId = s.Id
ORDER BY s.StudentNumber, s.Id;


PRINT '-- Dev B';
SELECT
  s.Id,
  s.StudentNumber
FROM [identity].StudentProfiles AS s
WHERE EXISTS (
  SELECT 1
  FROM delivery.Enrollments AS e
  WHERE e.StudentId = s.Id
)
ORDER BY s.StudentNumber, s.Id;

PRINT '=== Run 4: B -> A ===';
PRINT '-- Dev B';
SELECT
  s.Id,
  s.StudentNumber
FROM [identity].StudentProfiles AS s
WHERE EXISTS (
  SELECT 1
  FROM delivery.Enrollments AS e
  WHERE e.StudentId = s.Id
)
ORDER BY s.StudentNumber, s.Id;


PRINT '-- Dev A';
SELECT DISTINCT
  s.Id,
  s.StudentNumber
FROM [identity].StudentProfiles AS s
INNER JOIN delivery.Enrollments AS e
  ON e.StudentId = s.Id
ORDER BY s.StudentNumber, s.Id;

PRINT '=== Run 5: A -> B ===';
PRINT '-- Dev A';
SELECT DISTINCT
  s.Id,
  s.StudentNumber
FROM [identity].StudentProfiles AS s
INNER JOIN delivery.Enrollments AS e
  ON e.StudentId = s.Id
ORDER BY s.StudentNumber, s.Id;


PRINT '-- Dev B';
SELECT
  s.Id,
  s.StudentNumber
FROM [identity].StudentProfiles AS s
WHERE EXISTS (
  SELECT 1
  FROM delivery.Enrollments AS e
  WHERE e.StudentId = s.Id
)
ORDER BY s.StudentNumber, s.Id;

SET STATISTICS TIME OFF;
