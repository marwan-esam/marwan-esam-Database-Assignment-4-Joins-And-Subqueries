-- Task 01
SELECT 
  c.Code AS CourseCode,
  upper(c.Title) AS CourseTitle,
  d.Name AS DepartmentName,
  c.CreditHours,
  c.Price
FROM academic.Courses c
INNER JOIN academic.Departments d
  ON c.DepartmentId = d.Id
WHERE c.IsActive = 1
ORDER BY c.Price DESC, c.Code ASC;