-- Mapa dinâmico: liga as respostas antigas (sem e-mail) aos seus grupos, para continuarem na evolução.
-- Elas não entram no mapa atual.
insert into public.respostas_grupos (resposta, grupo, entrou_em)
select id, grupo, criado_em from public.respostas where grupo is not null
on conflict do nothing;

-- Envio do código por e-mail (Supabase). A chave do serviço vai para o cofre à parte, nunca para este repositório.
do $$ begin
  create extension if not exists pg_net;
exception when others then raise notice 'pg_net não disponível: ative em Database > Extensions';
end $$;
