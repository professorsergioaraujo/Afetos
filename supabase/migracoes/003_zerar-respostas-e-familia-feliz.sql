-- Pedido em 13/12/2026: apagar todas as respostas de teste e renomear o grupo da família.
-- Roda uma única vez (a automação registra as migrações já aplicadas).
delete from public.respostas;
update public.grupos set nome = 'Família Feliz' where codigo = 'familia';
