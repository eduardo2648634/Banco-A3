import sqlite3

# ==========================================
# CONEXÃO COM O BANCO DE DADOS
# ==========================================

conexao = sqlite3.connect("reciclagem.db")
cursor = conexao.cursor()

# Ativar o funcionamento das chaves estrangeiras
cursor.execute("PRAGMA foreign_keys = ON")


# ==========================================
# 1. TABELA COOPERATIVA
# ==========================================

cursor.execute("""
CREATE TABLE IF NOT EXISTS COOPERATIVA (
    id_cooperativa INTEGER PRIMARY KEY AUTOINCREMENT,
    nome TEXT NOT NULL,
    cnpj TEXT,
    email TEXT,
    telefone TEXT,
    endereco TEXT,
    cidade TEXT,
    estado TEXT,
    data_cadastro DATE,
    status TEXT
)
""")


# ==========================================
# 2. TABELA PONTO_COLETA
# ==========================================

cursor.execute("""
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
    status TEXT,

    FOREIGN KEY (id_cooperativa)
    REFERENCES COOPERATIVA(id_cooperativa)
)
""")


# ==========================================
# 3. TABELA COLETA
# ==========================================

cursor.execute("""
CREATE TABLE IF NOT EXISTS COLETA (
    id_coleta INTEGER PRIMARY KEY AUTOINCREMENT,
    id_cooperativa INTEGER NOT NULL,
    id_ponto INTEGER NOT NULL,
    data_coleta DATE,
    responsavel TEXT,
    observacao TEXT,
    status TEXT,

    FOREIGN KEY (id_cooperativa)
    REFERENCES COOPERATIVA(id_cooperativa),

    FOREIGN KEY (id_ponto)
    REFERENCES PONTO_COLETA(id_ponto)
)
""")


# ==========================================
# 4. TABELA MATERIAL
# ==========================================

cursor.execute("""
CREATE TABLE IF NOT EXISTS MATERIAL (
    id_material INTEGER PRIMARY KEY AUTOINCREMENT,
    nome TEXT NOT NULL,
    categoria TEXT,
    descricao TEXT,
    unidade_medida TEXT,
    valor_pontuacao REAL,
    reciclavel TEXT,
    status TEXT
)
""")


# ==========================================
# 5. TABELA ITEM_COLETA
# ==========================================

cursor.execute("""
CREATE TABLE IF NOT EXISTS ITEM_COLETA (
    id_item_coleta INTEGER PRIMARY KEY AUTOINCREMENT,
    id_coleta INTEGER NOT NULL,
    id_material INTEGER NOT NULL,
    quantidade REAL NOT NULL,

    FOREIGN KEY (id_coleta)
    REFERENCES COLETA(id_coleta),

    FOREIGN KEY (id_material)
    REFERENCES MATERIAL(id_material)
)
""")


# ==========================================
# 6. TABELA USUARIO
# ==========================================

cursor.execute("""
CREATE TABLE IF NOT EXISTS USUARIO (
    id_usuario INTEGER PRIMARY KEY AUTOINCREMENT,
    nome TEXT NOT NULL,
    email TEXT,
    senha TEXT NOT NULL,
    telefone TEXT,
    cpf TEXT,
    data_cadastro DATE,
    status TEXT
)
""")


# ==========================================
# 7. TABELA DESCARTE
# ==========================================

cursor.execute("""
CREATE TABLE IF NOT EXISTS DESCARTE (
    id_descarte INTEGER PRIMARY KEY AUTOINCREMENT,
    id_usuario INTEGER NOT NULL,
    id_material INTEGER NOT NULL,
    id_ponto INTEGER NOT NULL,
    quantidade REAL NOT NULL,
    data_descarte DATE,
    observacao TEXT,
    status TEXT,

    FOREIGN KEY (id_usuario)
    REFERENCES USUARIO(id_usuario),

    FOREIGN KEY (id_material)
    REFERENCES MATERIAL(id_material),

    FOREIGN KEY (id_ponto)
    REFERENCES PONTO_COLETA(id_ponto)
)
""")


# ==========================================
# 8. TABELA RECOMPENSA
# ==========================================

cursor.execute("""
CREATE TABLE IF NOT EXISTS RECOMPENSA (
    id_recompensa INTEGER PRIMARY KEY AUTOINCREMENT,
    nome TEXT NOT NULL,
    descricao TEXT,
    pontos_necessarios INTEGER,
    data_validade DATE,
    tipo_recompensa TEXT,
    status TEXT
)
""")


# ==========================================
# 9. TABELA RESGATE
# ==========================================

cursor.execute("""
CREATE TABLE IF NOT EXISTS RESGATE (
    id_resgate INTEGER PRIMARY KEY AUTOINCREMENT,
    id_usuario INTEGER NOT NULL,
    id_recompensa INTEGER NOT NULL,
    data_resgate DATE,
    pontos_utilizados INTEGER,
    status TEXT,

    FOREIGN KEY (id_usuario)
    REFERENCES USUARIO(id_usuario),

    FOREIGN KEY (id_recompensa)
    REFERENCES RECOMPENSA(id_recompensa)
)
""")


# ==========================================
# FINALIZAÇÃO
# ==========================================

conexao.commit()

print("Banco de dados criado com sucesso!")
print("As 9 tabelas foram criadas.")

conexao.close()
