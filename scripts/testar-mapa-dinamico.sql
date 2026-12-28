-- Confere as regras do mapa dinâmico num banco LOCAL de teste (nunca no banco do ar: cria e altera respostas).
-- Uso: psql <banco local, já com schema.sql e migrações> -v ON_ERROR_STOP=1 -f scripts/testar-mapa-dinamico.sql
-- Tudo roda numa transação que é desfeita no fim.
begin;
-- No teste, os e-mails ficam na fila, e o código é lido de lá.
create or replace function public._acorda_envio() returns void language sql as $$ select $$;
insert into public.grupos (codigo, nome, empresa, setor, cidade, estado) values
  ('t-vendas', 'Vendas', 'Empresa T', 'Vendas', 'Aracaju', 'SE'), ('t-oficina', 'Oficina', 'Empresa T', 'Oficina', 'Aracaju', 'SE'),
  ('t-cidade', 'Cidade T', 'Prefeitura T', null, 'Aracaju', 'SE');

create function pg_temp.confere(nome text, ok boolean) returns void language plpgsql as $$
begin if ok is not true then raise exception 'FALHOU: %', nome; end if; raise notice 'ok: %', nome; end $$;
create function pg_temp.cod() returns text language sql as $$ select substring(assunto from '\d{6}') from public.mensagens where tipo = 'codigo' order by id desc limit 1 $$;
create function pg_temp.entra(e text) returns json language plpgsql as $$   -- pede e confirma o código
declare j json; begin
  j := public.pedir_codigo(e); if not (j->>'ok')::boolean then return j; end if;
  update public.codigos set enviado_em = enviado_em - interval '61 seconds' where email = public._email_unico(e);
  return public.confirmar_codigo(e, pg_temp.cod()); end $$;
create function pg_temp.responde(e text, v int, gs text[]) returns json language sql as $$
  select public.enviar_resposta(array_fill(v, array[30]), '2.3', pg_temp.entra(e)->>'passe', gs, 'Brasil', 'SE', 'Aracaju', 'Centro') $$;
create function pg_temp.erro(q text) returns text language plpgsql as $$ begin execute q; return 'sem erro'; exception when others then return sqlerrm; end $$;
create function pg_temp.passa(dias int) returns void language sql as $$
  update public.respostas set criado_em = criado_em - make_interval(days => dias) $$;
create function pg_temp.n(p jsonb) returns int language sql as $$ select (public._resumo(p)->>'n')::int $$;
create function pg_temp.media(p jsonb) returns numeric language sql as $$ select (public._resumo(p)->'media'->>0)::numeric $$;

do $$
declare ana json; j json; v text; q text; i int; base int;
begin
  -- e-mail e código
  perform pg_temp.confere('e-mail inválido é recusado', public.pedir_codigo('ana@@x')->>'motivo' = 'email_invalido');
  perform pg_temp.confere('apelidos do Gmail são a mesma pessoa', public._email_unico(' Ana.Lima+x@Gmail.com ') = 'analima@gmail.com');
  perform public.pedir_codigo('erra@t.com');
  perform pg_temp.confere('segundo pedido em menos de 1 minuto espera', public.pedir_codigo('erra@t.com')->>'motivo' = 'aguarde');
  v := pg_temp.cod();
  for i in 1..4 loop perform pg_temp.confere('código errado '||i, public.confirmar_codigo('erra@t.com', 'x')->>'motivo' = 'codigo_errado'); end loop;
  perform pg_temp.confere('5º erro cancela o código', public.confirmar_codigo('erra@t.com', 'x')->>'motivo' = 'codigo_vencido');
  perform pg_temp.confere('depois disso nem o código certo vale', public.confirmar_codigo('erra@t.com', v)->>'motivo' = 'codigo_vencido');
  for i in 1..4 loop update public.codigos set enviado_em = now() - interval '2 minutes'; perform public.pedir_codigo('erra@t.com'); end loop;
  update public.codigos set enviado_em = now() - interval '2 minutes';
  perform pg_temp.confere('no máximo 5 códigos por dia por pessoa', public.pedir_codigo('erra@t.com')->>'motivo' = 'limite_pessoa');
  q := $q$select public.enviar_resposta(array_fill(1, array[30]), '2.3', %L, '{}', 'Brasil', 'SE', 'Aracaju', 'Centro')$q$;
  perform pg_temp.confere('sem confirmar o e-mail não responde', pg_temp.erro(format(q, 'inventado')) = 'passe_vencido');

  -- uma resposta em vários grupos
  ana := pg_temp.responde('ana@t.com', 2, '{t-vendas,t-cidade}');
  perform pg_temp.responde('bia@t.com', 1, '{t-vendas}');
  perform pg_temp.confere('com 2 respostas não há notas', pg_temp.media('{"grupo":"t-vendas"}') is null);
  perform pg_temp.responde('caio@t.com', 0, '{t-vendas,t-oficina}');
  perform pg_temp.confere('com 3 respostas o mapa aparece', pg_temp.media('{"grupo":"t-vendas"}') = 5);
  perform pg_temp.confere('a mesma resposta vale na cidade', pg_temp.n('{"grupo":"t-cidade"}') = 1);
  perform pg_temp.confere('quem está em 2 setores conta 1 vez na empresa', pg_temp.n('{"empresa":"Empresa T"}') = 3);
  perform pg_temp.confere('a comparação da empresa não mostra grupos de fora',
    (select string_agg(valor || n, ',' order by valor) from public._comparar('{"empresa":"Empresa T"}', 'grupo')) = 't-oficina1,t-vendas3');

  -- trava de 90 dias
  j := pg_temp.entra('ana@t.com');
  perform pg_temp.confere('no mesmo dia não pode responder de novo', not (j->'situacao'->>'pode_responder')::boolean and pg_temp.erro(format(q, j->>'passe')) = 'ainda_nao');
  j := public.entrar_grupo((ana->>'id')::uuid, (ana->>'token')::uuid, 't-oficina');
  perform pg_temp.confere('mas pode usar a resposta em outro grupo', json_array_length(j->'grupos') = 3);
  perform public.sair_grupo((ana->>'id')::uuid, (ana->>'token')::uuid, 't-oficina');
  perform pg_temp.passa(90);
  perform pg_temp.confere('com 90 dias ainda não', not (pg_temp.entra('ana@t.com')->'situacao'->>'pode_responder')::boolean);
  perform pg_temp.passa(1);
  perform pg_temp.responde('ana@t.com', 1, '{t-vendas,t-cidade}');
  perform pg_temp.confere('com 91 dias a nova substitui a anterior', pg_temp.n('{"grupo":"t-vendas"}') = 3 and pg_temp.media('{"grupo":"t-vendas"}') = 3.33);
  perform pg_temp.confere('a anterior continua na evolução', (select sum(n) from public._evolucao('{"grupo":"t-vendas"}')) = 4);

  -- pessoa nova muda o mapa na hora
  perform pg_temp.responde('duda@t.com', 2, '{t-vendas}');
  perform pg_temp.confere('pessoa nova entra na hora', pg_temp.n('{"grupo":"t-vendas"}') = 4 and pg_temp.media('{"grupo":"t-vendas"}') = 5);

  -- validade de 180 dias (Bia e Caio responderam há 91; Ana e Duda, hoje)
  perform pg_temp.passa(89);
  perform pg_temp.confere('no 180º dia ainda vale', pg_temp.n('{"grupo":"t-vendas"}') = 4);
  perform pg_temp.passa(1);
  perform pg_temp.confere('no 181º dia sai do mapa', pg_temp.n('{"grupo":"t-vendas"}') = 2 and pg_temp.media('{"grupo":"t-vendas"}') is null);
  perform pg_temp.confere('e continua na evolução', (select sum(n) from public._evolucao('{"grupo":"t-vendas"}')) = 5);

  -- sair do grupo e apagar
  j := pg_temp.entra('duda@t.com')->'situacao'->'resposta';
  perform public.sair_grupo((j->>'id')::uuid, (j->>'token')::uuid, 't-vendas');
  perform pg_temp.confere('quem sai do grupo sai do mapa', pg_temp.n('{"grupo":"t-vendas"}') = 1);
  j := pg_temp.entra('ana@t.com')->'situacao'->'resposta';
  perform public.apagar_tudo((j->>'id')::uuid, (j->>'token')::uuid);
  perform pg_temp.confere('apagar tudo leva o e-mail e as respostas', not exists (select 1 from public.pessoas where email = 'ana@t.com') and (select sum(n) from public._evolucao('{"grupo":"t-vendas"}')) = 3);
  j := pg_temp.entra('duda@t.com')->'situacao'->'resposta';
  perform public.retirar_resposta((j->>'id')::uuid, (j->>'token')::uuid);
  perform pg_temp.confere('retirar a única resposta apaga o e-mail', not exists (select 1 from public.pessoas where email = 'duda@t.com'));

  -- lembretes
  delete from public.mensagens; delete from public.envios; delete from public.pessoas;
  update public.grupos set ciclo_desde = null;
  j := public.enviar_resposta(array_fill(1, array[30]), '2.3', pg_temp.entra('eva@t.com')->>'passe', '{t-vendas,t-oficina}', 'Brasil', 'SE', 'Aracaju', 'Centro', '  Eva  ');
  perform pg_temp.confere('guarda o nome para as boas-vindas', pg_temp.entra('eva@t.com')->'situacao'->'resposta'->>'nome' = 'Eva');
  perform pg_temp.responde('fabio@t.com', 1, '{}');
  perform public.definir_lembrete(x.id, x.token_retirada, false) from public.respostas x join public.pessoas p on p.id = x.pessoa where p.email = 'fabio@t.com';
  delete from public.mensagens;
  perform pg_temp.passa(90); perform public._lembretes();
  perform pg_temp.confere('com 90 dias não há lembrete', not exists (select 1 from public.mensagens));
  perform pg_temp.passa(1); perform public._lembretes(); perform public._lembretes();
  perform pg_temp.confere('com 91 dias, um só lembrete, com o nome, e só a quem quer', (select string_agg(para || left(corpo, 9), ',') from public.mensagens) = 'eva@t.comOlá, Eva!');
  delete from public.mensagens;
  insert into public.gestores (email, grupo) values ('gestor@t.com', 't-vendas'), ('gestor@t.com', 't-oficina');
  update public.grupos set ciclo_desde = ciclo_desde - 149; perform public._lembretes();
  perform pg_temp.confere('com 149 dias o gestor não recebe', not exists (select 1 from public.mensagens));
  update public.grupos set ciclo_desde = ciclo_desde - 1; perform public._lembretes(); perform public._lembretes();
  perform pg_temp.confere('com 150 dias, um e-mail ao gestor com os 2 grupos', (select count(*) = 1 and bool_and(para = 'gestor@t.com' and corpo like '%t-vendas%' and corpo like '%t-oficina%'
    and corpo like '%' || to_char(public._dia(now()) + 30, 'DD/MM/YYYY') || '%') from public.mensagens));
  perform pg_temp.confere('o e-mail ao gestor não cita quem respondeu', (select corpo !~* 'eva|fabio' from public.mensagens));
  update public.grupos set ciclo_desde = ciclo_desde - 150; delete from public.gestores where grupo like 't-%'; delete from public.mensagens;
  insert into public.admins values ('admin@t.com'); perform public._lembretes();
  perform pg_temp.confere('grupo sem gestor avisa o administrador', exists (select 1 from public.mensagens where para = 'admin@t.com'));
  -- fila
  delete from public.mensagens where para <> 'admin@t.com'; select id::int into i from public.mensagens;
  perform pg_temp.confere('a fila entrega uma vez', (select count(*) from public.fila_pegar()) = 1);
  perform pg_temp.confere('e não repete enquanto envia', (select count(*) from public.fila_pegar()) = 0);
  perform public.fila_resultado(i, 'falhou'); perform pg_temp.confere('a falha fica registrada', (select erro from public.mensagens) = 'falhou');
  perform public.fila_resultado(i); perform pg_temp.confere('o que foi enviado sai da fila', not exists (select 1 from public.mensagens));

  -- guarda de 365 dias
  delete from public.respostas; delete from public.pessoas; delete from public.codigos; delete from public.envios; delete from public.medias;
  perform pg_temp.responde('g1@t.com', 2, '{t-vendas,t-oficina}'); perform pg_temp.responde('g2@t.com', 1, '{t-vendas}'); perform pg_temp.responde('g3@t.com', 0, '{t-vendas}');
  insert into public.respostas (pais, estado, cidade, bairro, itens, tcle_versao, grupo) values ('Brasil', 'SE', 'A', 'B', array_fill(2, array[30])::smallint[], '2.2', 't-cidade');
  insert into public.respostas_grupos (resposta, grupo) select id, 't-cidade' from public.respostas where pessoa is null;
  perform pg_temp.passa(365);
  perform public._apagar_vencidas();
  perform pg_temp.confere('no 365º dia nada é apagado', (select count(*) from public.respostas) = 4 and not exists (select 1 from public.medias));
  perform pg_temp.passa(1);
  perform pg_temp.responde('g3@t.com', 2, '{t-vendas}');
  create temp table antes on commit drop as select 'v' as k, x.* from public._evolucao('{"grupo":"t-vendas"}') x union all select 'e', x.* from public._evolucao('{"empresa":"Empresa T"}') x union all select 'g', x.* from public._evolucao() x;
  perform public._apagar_vencidas();
  perform pg_temp.confere('depois de 365 dias as respostas saem, inclusive as de teste', (select count(*) from public.respostas) = 1);
  perform pg_temp.confere('e o e-mail de quem não renovou também', (select string_agg(email, ',') from public.pessoas) = 'g3@t.com');
  perform pg_temp.confere('as médias do grupo, da empresa e gerais continuam iguais', not exists (
    (select * from antes) except (select 'v', x.* from public._evolucao('{"grupo":"t-vendas"}') x union all select 'e', x.* from public._evolucao('{"empresa":"Empresa T"}') x union all select 'g', x.* from public._evolucao() x)));
  perform pg_temp.confere('com menos de 3 respostas não se guarda nota', (select n = 1 and a is null from public.medias where escopo = 'grupo' and valor = 't-oficina'));
  perform public._apagar_vencidas();
  perform pg_temp.confere('rodar de novo não muda nada', (select n = 3 and a = 5 from public.medias where escopo = 'grupo' and valor = 't-vendas'));

  -- limite diário e acesso
  update public.envios set n = public._max_envios();
  perform pg_temp.confere('o app para no limite diário de e-mails', public.pedir_codigo('novo@t.com')->>'motivo' = 'limite_dia');
  perform pg_temp.confere('a internet não chama funções internas', not exists (select 1 from pg_proc f where pronamespace = 'public'::regnamespace
    and proname like '\_%' and proname not in ('_email') and has_function_privilege('anon', f.oid, 'execute')));
  perform pg_temp.confere('a internet não mexe na fila', not has_function_privilege('anon', 'public.fila_pegar(int)', 'execute') and not has_function_privilege('authenticated', 'public.fila_resultado(bigint, text)', 'execute'));
  perform pg_temp.confere('a internet não lê tabelas', not exists (select 1 from pg_class where relnamespace = 'public'::regnamespace and relkind = 'r' and has_table_privilege('anon', oid, 'select')));
end $$;
rollback;
