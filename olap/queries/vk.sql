SELECT q.id, min({'d': array_distance(b.vec, q.vec), 'id': b.id}, 10)
FROM query q, base b
GROUP BY q.id
ORDER BY q.id;
