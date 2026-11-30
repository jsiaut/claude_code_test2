SELECT q.id, groupArraySorted(10)((L2Distance(b.vec, q.vec), b.id))
FROM base AS b CROSS JOIN query AS q
GROUP BY q.id
ORDER BY q.id;
