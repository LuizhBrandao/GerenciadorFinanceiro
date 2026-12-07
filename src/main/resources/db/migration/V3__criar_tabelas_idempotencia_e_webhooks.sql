-- ====================================================================================
-- MIGRATION V3: Tabelas e índices para Idempotência (multi-tenant) e Webhooks (MySQL 8.4)
-- ====================================================================================

-- 1. Tabela de eventos recebidos de Webhooks (ex: Stripe, gateways)
CREATE TABLE IF NOT EXISTS eventos_webhook (
    id BIGINT NOT NULL AUTO_INCREMENT,
    event_id VARCHAR(120) NOT NULL,
    gateway VARCHAR(50) NOT NULL,
    tipo_evento VARCHAR(100) NOT NULL,
    status VARCHAR(30) NOT NULL,
    payload_resumo VARCHAR(500),
    mensagem_erro VARCHAR(1000),
    data_recebimento DATETIME(6) NOT NULL,
    data_processamento DATETIME(6),
    PRIMARY KEY (id),
    CONSTRAINT uk_eventos_webhook_event_id UNIQUE (event_id),
    INDEX idx_eventos_webhook_status (status),
    INDEX idx_eventos_webhook_gateway (gateway)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 2. Tabela de registros de idempotência isolados por titular (usuario_id, chave)
CREATE TABLE IF NOT EXISTS registros_idempotencia (
    id BIGINT NOT NULL AUTO_INCREMENT,
    chave VARCHAR(100) NOT NULL,
    usuario_id BIGINT NOT NULL,
    metodo_http VARCHAR(10) NOT NULL,
    uri_endpoint VARCHAR(255) NOT NULL,
    request_hash VARCHAR(64) NOT NULL,
    status VARCHAR(30) NOT NULL,
    response_status_code INT,
    response_body TEXT,
    data_criacao DATETIME(6) NOT NULL,
    data_expiracao DATETIME(6) NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uk_registros_idempotencia_usuario_chave UNIQUE (usuario_id, chave),
    INDEX idx_registros_idempotencia_usuario (usuario_id),
    INDEX idx_registros_idempotencia_expiracao (data_expiracao)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
