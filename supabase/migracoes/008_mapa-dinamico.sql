-- Mapa dinâmico: liga as respostas antigas (sem e-mail) aos seus grupos, para continuarem na evolução.
-- Elas não entram no mapa atual.
insert into public.respostas_grupos (resposta, grupo, entrou_em)
select id, grupo, criado_em from public.respostas where grupo is not null
on conflict do nothing;

-- Envio de e-mails (Supabase): pg_net chama a função enviar-fila; pg_cron gera os lembretes às 9h de Brasília, apaga às 3h
-- as respostas com mais de 365 dias (guardando as médias) e tenta de novo, a cada 10 minutos, o que ficou na fila. A senha do Gmail fica nos segredos da função, nunca aqui.
do $$ begin
  create extension if not exists pg_net;
exception when others then raise notice 'pg_net não ativado (%). Ative em Database > Extensions', sqlerrm;
end $$;
do $$ begin
  create extension if not exists pg_cron;
  perform cron.schedule('afetos-lembretes', '0 12 * * *', 'select public._lembretes()');
  perform cron.schedule('afetos-guarda', '0 6 * * *', 'select public._apagar_vencidas()');
  perform cron.schedule('afetos-fila', '*/10 * * * *', 'select public._acorda_envio() where exists (select 1 from public.mensagens where tentativas < 3)');
exception when others then raise notice 'Lembretes não agendados (%). Ative pg_cron em Database > Extensions', sqlerrm;
end $$;
