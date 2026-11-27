SELECT
    name AS nome_trigger,
    tbl_name AS tabela,
    sql AS codigo_trigger
FROM sqlite_master
WHERE type = 'trigger';