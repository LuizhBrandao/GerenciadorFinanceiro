-- ====================================================================================
-- MIGRATION V2: Constraints de integridade e unicidade contra Race Conditions (MySQL 8.4)
-- ====================================================================================

-- 1. Constraint CHECK para garantir que o saldo de uma conta nunca fique negativo no banco
ALTER TABLE contas
    ADD CONSTRAINT chk_contas_saldo_nao_negativo CHECK (saldo >= 0);

-- 2. Constraint UNIQUE para impedir múltiplos orçamentos para a mesma categoria na mesma competência
ALTER TABLE orcamentos
    ADD CONSTRAINT uk_orcamentos_categoria_ano_mes UNIQUE (categoria_id, ano, mes);

-- 3. Constraint UNIQUE para impedir categorias duplicadas com mesmo nome e tipo para o mesmo usuário
ALTER TABLE categorias
    ADD CONSTRAINT uk_categorias_usuario_nome_tipo UNIQUE (usuario_id, nome, tipo);

-- 4. Constraint UNIQUE para impedir tags duplicadas com mesmo nome para o mesmo usuário
ALTER TABLE tags
    ADD CONSTRAINT uk_tags_usuario_nome UNIQUE (usuario_id, nome);

-- 5. Constraint UNIQUE para chave idempotente de transações geradas por recorrência
ALTER TABLE transacoes
    ADD CONSTRAINT uk_transacoes_chave_recorrencia UNIQUE (chave_recorrencia);
