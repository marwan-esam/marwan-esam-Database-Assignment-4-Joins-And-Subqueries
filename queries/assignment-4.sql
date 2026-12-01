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