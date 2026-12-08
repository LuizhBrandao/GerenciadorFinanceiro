-- ====================================================================================
-- MIGRATION V1: Schema inicial do Gerenciador Financeiro (MySQL 8.4 InnoDB)
-- ====================================================================================

CREATE TABLE IF NOT EXISTS usuarios (
    id BIGINT NOT NULL AUTO_INCREMENT,
    nome VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL,
    senha VARCHAR(255) NOT NULL,
    data_criacao DATETIME(6) NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uk_usuarios_email UNIQUE (email)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS preferencias_usuario (
    id BIGINT NOT NULL AUTO_INCREMENT,
    usuario_id BIGINT NOT NULL,
    moeda_padrao VARCHAR(10) NOT NULL DEFAULT 'BRL',
    receber_notificacoes BIT(1) NOT NULL DEFAULT b'1',
    tema VARCHAR(20) NOT NULL DEFAULT 'LIGHT',
    PRIMARY KEY (id),
    CONSTRAINT uk_preferencias_usuario_id UNIQUE (usuario_id),
    CONSTRAINT fk_preferencias_usuario FOREIGN KEY (usuario_id) REFERENCES usuarios (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS categorias (
    id BIGINT NOT NULL AUTO_INCREMENT,
    usuario_id BIGINT NOT NULL,
    nome VARCHAR(80) NOT NULL,
    tipo VARCHAR(20) NOT NULL,
    descricao VARCHAR(255),
    icone VARCHAR(30),
    PRIMARY KEY (id),
    INDEX idx_categorias_usuario (usuario_id),
    CONSTRAINT fk_categorias_usuario FOREIGN KEY (usuario_id) REFERENCES usuarios (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS contas (
    id BIGINT NOT NULL AUTO_INCREMENT,
    version BIGINT DEFAULT 0,
    usuario_id BIGINT NOT NULL,
    nome VARCHAR(100) NOT NULL,
    instituicao_financeira VARCHAR(50),
    tipo_conta VARCHAR(30) NOT NULL,
    saldo DECIMAL(19, 2) NOT NULL DEFAULT 0.00,
    ativo BIT(1) NOT NULL DEFAULT b'1',
    data_criacao DATETIME(6) NOT NULL,
    PRIMARY KEY (id),
    INDEX idx_contas_usuario (usuario_id),
    CONSTRAINT fk_contas_usuario FOREIGN KEY (usuario_id) REFERENCES usuarios (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS orcamentos (
    id BIGINT NOT NULL AUTO_INCREMENT,
    categoria_id BIGINT NOT NULL,
    ano INT NOT NULL,
    mes INT NOT NULL,
    valor_limite DECIMAL(19, 2) NOT NULL,
    observacao VARCHAR(255),
    PRIMARY KEY (id),
    CONSTRAINT fk_orcamentos_categoria FOREIGN KEY (categoria_id) REFERENCES categorias (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS tags (
    id BIGINT NOT NULL AUTO_INCREMENT,
    usuario_id BIGINT NOT NULL,
    nome VARCHAR(50) NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT fk_tags_usuario FOREIGN KEY (usuario_id) REFERENCES usuarios (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS transacoes_recorrentes (
    id BIGINT NOT NULL AUTO_INCREMENT,
    usuario_id BIGINT NOT NULL,
    descricao VARCHAR(150) NOT NULL,
    valor DECIMAL(19, 2) NOT NULL,
    tipo VARCHAR(20) NOT NULL,
    frequencia VARCHAR(20) NOT NULL DEFAULT 'MENSAL',
    dia_vencimento INT NOT NULL DEFAULT 1,
    conta_id BIGINT NOT NULL,
    categoria_id BIGINT NOT NULL,
    data_inicio DATE NOT NULL,
    data_fim DATE,
    ativo BIT(1) NOT NULL DEFAULT b'1',
    ultimo_lancamento DATE,
    observacao VARCHAR(500),
    data_criacao DATETIME(6) NOT NULL,
    PRIMARY KEY (id),
    INDEX idx_recorrencias_usuario (usuario_id),
    CONSTRAINT fk_recorrencias_usuario FOREIGN KEY (usuario_id) REFERENCES usuarios (id) ON DELETE CASCADE,
    CONSTRAINT fk_recorrencias_conta FOREIGN KEY (conta_id) REFERENCES contas (id),
    CONSTRAINT fk_recorrencias_categoria FOREIGN KEY (categoria_id) REFERENCES categorias (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS transacoes (
    id BIGINT NOT NULL AUTO_INCREMENT,
    version BIGINT DEFAULT 0,
    usuario_id BIGINT NOT NULL,
    descricao VARCHAR(150) NOT NULL,
    valor DECIMAL(19, 2) NOT NULL,
    tipo VARCHAR(20) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'PAGA',
    data_transacao DATE NOT NULL,
    conta_id BIGINT NOT NULL,
    categoria_id BIGINT,
    recorrencia_id BIGINT,
    chave_recorrencia VARCHAR(100),
    transferencia BOOLEAN DEFAULT FALSE,
    observacao VARCHAR(500),
    data_registro DATETIME(6) NOT NULL,
    PRIMARY KEY (id),
    INDEX idx_transacoes_usuario_data (usuario_id, data_transacao),
    INDEX idx_transacoes_conta (conta_id),
    INDEX idx_transacoes_categoria (categoria_id),
    CONSTRAINT fk_transacoes_usuario FOREIGN KEY (usuario_id) REFERENCES usuarios (id) ON DELETE CASCADE,
    CONSTRAINT fk_transacoes_conta FOREIGN KEY (conta_id) REFERENCES contas (id),
    CONSTRAINT fk_transacoes_categoria FOREIGN KEY (categoria_id) REFERENCES categorias (id),
    CONSTRAINT fk_transacoes_recorrencia FOREIGN KEY (recorrencia_id) REFERENCES transacoes_recorrentes (id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS transacao_tags (
    transacao_id BIGINT NOT NULL,
    tag_id BIGINT NOT NULL,
    PRIMARY KEY (transacao_id, tag_id),
    CONSTRAINT fk_transacao_tags_transacao FOREIGN KEY (transacao_id) REFERENCES transacoes (id) ON DELETE CASCADE,
    CONSTRAINT fk_transacao_tags_tag FOREIGN KEY (tag_id) REFERENCES tags (id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
