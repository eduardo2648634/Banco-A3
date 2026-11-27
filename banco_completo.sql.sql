
-- =====================================================
-- PROJETO A3 - SISTEMA DE RECICLAGEM
-- BANCO DE DADOS SQLITE
-- =====================================================

PRAGMA foreign_keys = ON;

-- O SQLite cria o banco automaticamente ao abrir
-- o arquivo reciclagem_completo.db.


-- =====================================================
-- 1. CRIACAO DAS TABELAS
-- =====================================================

-- COOPERATIVA

CREATE TABLE IF NOT EXISTS COOPERATIVA (
    id_cooperativa INTEGER PRIMARY KEY AUTOINCREMENT,
    nome TEXT NOT NULL,
    cnpj TEXT UNIQUE,
    email TEXT,
    telefone TEXT,
    endereco TEXT,
    cidade TEXT,
    estado TEXT,
    data_cadastro DATE,
    status TEXT DEFAULT 'Ativa'
);


-- PONTO DE COLETA

CREATE TABLE IF NOT EXISTS PONTO_COLETA (
    id_ponto INTEGER PRIMARY KEY AUTOINCREMENT,
    id_cooperativa INTEGER NOT NULL,
    nome TEXT NOT NULL,
    endereco TEXT,
    numero TEXT,
    bairro TEXT,
    cidade TEXT,
    estado TEXT,
    cep TEXT,
    horario_funcionamento TEXT,
    telefone TEXT,
    status TEXT DEFAULT 'Ativo',

    FOREIGN KEY (id_cooperativa)
    REFERENCES COOPERATIVA(id_cooperativa)
);


-- COLETA

CREATE TABLE IF NOT EXISTS COLETA (
    id_coleta INTEGER PRIMARY KEY AUTOINCREMENT,
    id_cooperativa INTEGER NOT NULL,
    id_ponto INTEGER NOT NULL,
    data_coleta DATE,
    responsavel TEXT,
    observacao TEXT,
    status TEXT DEFAULT 'Registrada',

    FOREIGN KEY (id_cooperativa)
    REFERENCES COOPERATIVA(id_cooperativa),

    FOREIGN KEY (id_ponto)
    REFERENCES PONTO_COLETA(id_ponto)
);


-- MATERIAL

CREATE TABLE IF NOT EXISTS MATERIAL (
    id_material INTEGER PRIMARY KEY AUTOINCREMENT,
    nome TEXT NOT NULL,
    categoria TEXT NOT NULL
        CHECK (categoria IN ('Eletronico', 'Normal', 'Outro')),
    descricao TEXT,
    unidade_medida TEXT DEFAULT 'Unidade',
    valor_pontuacao REAL DEFAULT 0,
    reciclavel TEXT,
    status TEXT DEFAULT 'Ativo'
);


-- ITEM DA COLETA

CREATE TABLE IF NOT EXISTS ITEM_COLETA (
    id_item_coleta INTEGER PRIMARY KEY AUTOINCREMENT,
    id_coleta INTEGER NOT NULL,
    id_material INTEGER NOT NULL,
    quantidade REAL NOT NULL CHECK (quantidade > 0),

    FOREIGN KEY (id_coleta)
    REFERENCES COLETA(id_coleta),

    FOREIGN KEY (id_material)
    REFERENCES MATERIAL(id_material),

    UNIQUE (id_coleta, id_material)
);


-- USUARIO

CREATE TABLE IF NOT EXISTS USUARIO (
    id_usuario INTEGER PRIMARY KEY AUTOINCREMENT,
    nome TEXT NOT NULL,
    email TEXT UNIQUE,
    senha TEXT NOT NULL,
    telefone TEXT,
    cpf TEXT UNIQUE,
    data_cadastro DATE,
    status TEXT DEFAULT 'Ativo'
);


-- DESCARTE

CREATE TABLE IF NOT EXISTS DESCARTE (
    id_descarte INTEGER PRIMARY KEY AUTOINCREMENT,
    id_usuario INTEGER NOT NULL,
    id_material INTEGER NOT NULL,
    id_ponto INTEGER NOT NULL,
    quantidade REAL NOT NULL CHECK (quantidade > 0),
    data_descarte DATE,
    observacao TEXT,
    status TEXT DEFAULT 'Registrado',

    FOREIGN KEY (id_usuario)
    REFERENCES USUARIO(id_usuario),

    FOREIGN KEY (id_material)
    REFERENCES MATERIAL(id_material),

    FOREIGN KEY (id_ponto)
    REFERENCES PONTO_COLETA(id_ponto)
);


-- RECOMPENSA

CREATE TABLE IF NOT EXISTS RECOMPENSA (
    id_recompensa INTEGER PRIMARY KEY AUTOINCREMENT,
    nome TEXT NOT NULL,
    descricao TEXT,
    pontos_necessarios INTEGER DEFAULT 0,
    data_validade DATE,
    tipo_recompensa TEXT,
    status TEXT DEFAULT 'Ativa'
);


-- RESGATE

CREATE TABLE IF NOT EXISTS RESGATE (
    id_resgate INTEGER PRIMARY KEY AUTOINCREMENT,
    id_usuario INTEGER NOT NULL,
    id_recompensa INTEGER NOT NULL,
    data_resgate DATE,
    pontos_utilizados INTEGER DEFAULT 0,
    valor_resgatado REAL NOT NULL CHECK (valor_resgatado > 0),
    status TEXT DEFAULT 'Concluido'
        CHECK (status IN ('Concluido', 'Cancelado', 'Pendente')),

    FOREIGN KEY (id_usuario)
    REFERENCES USUARIO(id_usuario),

    FOREIGN KEY (id_recompensa)
    REFERENCES RECOMPENSA(id_recompensa)
);


-- =====================================================
-- 2. CRIACAO DOS INDICES
-- =====================================================

CREATE INDEX IF NOT EXISTS idx_ponto_cooperativa
ON PONTO_COLETA(id_cooperativa);

CREATE INDEX IF NOT EXISTS idx_coleta_ponto
ON COLETA(id_ponto);

CREATE INDEX IF NOT EXISTS idx_coleta_cooperativa
ON COLETA(id_cooperativa);

CREATE INDEX IF NOT EXISTS idx_item_coleta
ON ITEM_COLETA(id_coleta);

CREATE INDEX IF NOT EXISTS idx_item_material
ON ITEM_COLETA(id_material);

CREATE INDEX IF NOT EXISTS idx_descarte_usuario
ON DESCARTE(id_usuario);

CREATE INDEX IF NOT EXISTS idx_descarte_material
ON DESCARTE(id_material);

CREATE INDEX IF NOT EXISTS idx_descarte_ponto
ON DESCARTE(id_ponto);

CREATE INDEX IF NOT EXISTS idx_resgate_usuario
ON RESGATE(id_usuario);

CREATE INDEX IF NOT EXISTS idx_resgate_recompensa
ON RESGATE(id_recompensa);


-- =====================================================
-- 3. CRIACAO DAS VIEWS
-- =====================================================

-- VIEW 1: TOTAL DE DESCARTES POR USUARIO

CREATE VIEW IF NOT EXISTS vw_total_descartes AS
SELECT
    U.id_usuario,
    U.nome,

    COALESCE(SUM(
        CASE
            WHEN M.categoria = 'Eletronico'
            THEN D.quantidade ELSE 0
        END
    ), 0) AS total_eletronicos,

    COALESCE(SUM(
        CASE
            WHEN M.categoria = 'Normal'
            THEN D.quantidade ELSE 0
        END
    ), 0) AS total_normais

FROM USUARIO U

LEFT JOIN DESCARTE D
    ON U.id_usuario = D.id_usuario
    AND D.status = 'Registrado'

LEFT JOIN MATERIAL M
    ON D.id_material = M.id_material

GROUP BY U.id_usuario, U.nome;


-- VIEW 2: CALCULO DAS RECOMPENSAS

CREATE VIEW IF NOT EXISTS vw_recompensas_usuario AS
SELECT
    id_usuario,
    nome,
    total_eletronicos,
    total_normais,

    CAST(total_eletronicos / 10 AS INTEGER) * 100
    AS recompensa_eletronicos,

    CAST(total_normais / 10 AS INTEGER) * 50
    AS recompensa_normais,

    (
        CAST(total_eletronicos / 10 AS INTEGER) * 100
        +
        CAST(total_normais / 10 AS INTEGER) * 50
    ) AS total_ganho

FROM vw_total_descartes;


-- VIEW 3: SALDO E LIMITE DE RESGATES

CREATE VIEW IF NOT EXISTS vw_saldo_usuario AS
SELECT
    R.id_usuario,
    R.nome,
    R.total_eletronicos,
    R.total_normais,
    R.total_ganho,

    COALESCE((
        SELECT SUM(valor_resgatado)
        FROM RESGATE
        WHERE id_usuario = R.id_usuario
        AND status = 'Concluido'
    ), 0) AS total_resgatado,

    MAX(
        0,
        R.total_ganho - COALESCE((
            SELECT SUM(valor_resgatado)
            FROM RESGATE
            WHERE id_usuario = R.id_usuario
            AND status = 'Concluido'
        ), 0)
    ) AS saldo_disponivel,

    (
        SELECT COUNT(*)
        FROM RESGATE
        WHERE id_usuario = R.id_usuario
        AND status = 'Concluido'
    ) AS resgates_realizados,

    MAX(
        0,
        3 - (
            SELECT COUNT(*)
            FROM RESGATE
            WHERE id_usuario = R.id_usuario
            AND status = 'Concluido'
        )
    ) AS resgates_restantes

FROM vw_recompensas_usuario R;


-- =====================================================
-- 4. CRIACAO DOS TRIGGERS
-- =====================================================

-- TRIGGER 1:
-- Impede mais de 3 resgates concluidos por usuario.

CREATE TRIGGER IF NOT EXISTS trg_limite_resgates

BEFORE INSERT ON RESGATE

WHEN NEW.status = 'Concluido'

BEGIN

    SELECT CASE

        WHEN (
            SELECT COUNT(*)
            FROM RESGATE
            WHERE id_usuario = NEW.id_usuario
            AND status = 'Concluido'
        ) >= 3

        THEN RAISE(
            ABORT,
            'Limite de 3 resgates atingido!'
        )

    END;

END;


-- TRIGGER 2:
-- Impede resgatar um valor maior que o saldo.

CREATE TRIGGER IF NOT EXISTS trg_validar_saldo

BEFORE INSERT ON RESGATE

WHEN NEW.status = 'Concluido'

BEGIN

    SELECT CASE

        WHEN NEW.valor_resgatado > COALESCE((
            SELECT saldo_disponivel
            FROM vw_saldo_usuario
            WHERE id_usuario = NEW.id_usuario
        ), 0)

        THEN RAISE(
            ABORT,
            'Saldo insuficiente para realizar o resgate!'
        )

    END;

END;


-- TRIGGER 3:
-- Impede alterar resgates ja registrados.
-- Isso preserva o historico financeiro.

CREATE TRIGGER IF NOT EXISTS trg_proteger_resgate

BEFORE UPDATE ON RESGATE

BEGIN

    SELECT RAISE(
        ABORT,
        'Resgates registrados nao podem ser alterados!'
    );

END;


-- =====================================================
-- 5. DADOS DE TESTE
-- =====================================================

-- COOPERATIVA

INSERT OR IGNORE INTO COOPERATIVA
(id_cooperativa, nome, cnpj, email, telefone,
 endereco, cidade, estado, data_cadastro, status)

VALUES
(1, 'Cooperativa Recicla Brasil',
 '12345678000199', 'contato@recicla.com',
 '11999999999', 'Rua da Reciclagem',
 'Sao Paulo', 'SP', '2026-01-10', 'Ativa');


-- PONTO DE COLETA

INSERT OR IGNORE INTO PONTO_COLETA
(id_ponto, id_cooperativa, nome, endereco,
 numero, bairro, cidade, estado, cep,
 horario_funcionamento, telefone, status)

VALUES
(1, 1, 'Ponto Central',
 'Rua das Flores', '100', 'Centro',
 'Sao Paulo', 'SP', '01000000',
 '08:00 as 18:00', '11988888888', 'Ativo');


-- USUARIOS

INSERT OR IGNORE INTO USUARIO
(id_usuario, nome, email, senha, telefone,
 cpf, data_cadastro, status)

VALUES
(1, 'Joao Silva', 'joao@email.com',
 'hash_senha_teste', '11977777777',
 '11111111111', '2026-01-15', 'Ativo'),

(2, 'Maria Souza', 'maria@email.com',
 'hash_senha_teste', '11966666666',
 '22222222222', '2026-01-16', 'Ativo');


-- MATERIAIS

INSERT OR IGNORE INTO MATERIAL
(id_material, nome, categoria, descricao,
 unidade_medida, valor_pontuacao, reciclavel, status)

VALUES
(1, 'Celular usado', 'Eletronico',
 'Aparelho eletronico descartado',
 'Unidade', 10, 'Sim', 'Ativo'),

(2, 'Computador antigo', 'Eletronico',
 'Computador para reciclagem',
 'Unidade', 10, 'Sim', 'Ativo'),

(3, 'Garrafa plastica', 'Normal',
 'Garrafa plastica reciclavel',
 'Unidade', 5, 'Sim', 'Ativo'),

(4, 'Papel', 'Normal',
 'Papel para reciclagem',
 'Unidade', 5, 'Sim', 'Ativo');


-- RECOMPENSA

INSERT OR IGNORE INTO RECOMPENSA
(id_recompensa, nome, descricao,
 pontos_necessarios, tipo_recompensa, status)

VALUES
(1, 'Dinheiro por reciclagem',
 'Recompensa financeira por materiais reciclados',
 0, 'Dinheiro', 'Ativa');


-- DESCARTES DO JOAO
-- 20 eletronicos = R$ 200
-- 10 normais = R$ 50

INSERT INTO DESCARTE
(id_usuario, id_material, id_ponto,
 quantidade, data_descarte, observacao, status)

SELECT 1, 1, 1, 20, '2026-11-20',
       'Entrega de eletronicos', 'Registrado'

WHERE NOT EXISTS (
    SELECT 1 FROM DESCARTE
    WHERE id_usuario = 1
    AND observacao = 'Entrega de eletronicos'
);


INSERT INTO DESCARTE
(id_usuario, id_material, id_ponto,
 quantidade, data_descarte, observacao, status)

SELECT 1, 3, 1, 10, '2026-11-21',
       'Entrega de lixo normal', 'Registrado'

WHERE NOT EXISTS (
    SELECT 1 FROM DESCARTE
    WHERE id_usuario = 1
    AND observacao = 'Entrega de lixo normal'
);


-- DESCARTES DA MARIA
-- 10 eletronicos = R$ 100
-- 20 normais = R$ 100

INSERT INTO DESCARTE
(id_usuario, id_material, id_ponto,
 quantidade, data_descarte, observacao, status)

SELECT 2, 2, 1, 10, '2026-11-22',
       'Entrega de eletronicos Maria', 'Registrado'

WHERE NOT EXISTS (
    SELECT 1 FROM DESCARTE
    WHERE id_usuario = 2
    AND observacao = 'Entrega de eletronicos Maria'
);


INSERT INTO DESCARTE
(id_usuario, id_material, id_ponto,
 quantidade, data_descarte, observacao, status)

SELECT 2, 4, 1, 20, '2026-11-23',
       'Entrega de lixo normal Maria', 'Registrado'

WHERE NOT EXISTS (
    SELECT 1 FROM DESCARTE
    WHERE id_usuario = 2
    AND observacao = 'Entrega de lixo normal Maria'
);


-- =====================================================
-- 6. CONSULTAS PARA RELATORIOS
-- =====================================================

-- RELATORIO 1: TODOS OS USUARIOS E SEUS DESCARTES

SELECT *
FROM vw_total_descartes;


-- RELATORIO 2: RECOMPENSA DE CADA USUARIO

SELECT *
FROM vw_recompensas_usuario;


-- RELATORIO 3: SALDO E RESGATES DISPONIVEIS

SELECT *
FROM vw_saldo_usuario;


-- RELATORIO 4: USUARIOS QUE PODEM RESGATAR

SELECT
    nome,
    saldo_disponivel,
    resgates_restantes

FROM vw_saldo_usuario

WHERE saldo_disponivel > 0
AND resgates_restantes > 0;


-- RELATORIO 5: HISTORICO DE RESGATES

SELECT
    U.nome,
    R.data_resgate,
    R.valor_resgatado,
    R.status

FROM RESGATE R

INNER JOIN USUARIO U
ON R.id_usuario = U.id_usuario

ORDER BY R.data_resgate DESC;


-- RELATORIO 6: TOTAL PAGO EM RECOMPENSAS

SELECT
    COALESCE(SUM(valor_resgatado), 0)
    AS total_pago

FROM RESGATE

WHERE status = 'Concluido';


-- RELATORIO 7: QUANTIDADE DE DESCARTES POR MATERIAL

SELECT
    M.nome,
    M.categoria,
    SUM(D.quantidade) AS quantidade_total

FROM DESCARTE D

INNER JOIN MATERIAL M
ON D.id_material = M.id_material

WHERE D.status = 'Registrado'

GROUP BY M.id_material, M.nome, M.categoria

ORDER BY quantidade_total DESC;


-- =====================================================
-- FIM DO SCRIPT
-- =====================================================

