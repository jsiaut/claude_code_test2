SELECT
    sum(rn * (o_orderkey % 1000))
FROM (
    SELECT
        o_orderkey,
        row_number() OVER (ORDER BY o_totalprice DESC, o_orderdate, o_orderkey) AS rn
    FROM
        orders);
