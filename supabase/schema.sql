-- =====================================================================
-- AFETOS: banco de dados da pesquisa (Supabase / PostgreSQL)
-- Cole este arquivo inteiro no Supabase em: SQL Editor > New query > Run
-- Pode ser executado de novo sem perder dados.
-- =====================================================================

-- ---------- Tabelas --------------------------------------------------

create table if not exists public.grupos (
  codigo     text primary key check (codigo ~ '^[a-z0-9-]{3,40}$'),
  nome       text not null check (char_length(nome) between 1 and 80),
  setor      text check (char_length(setor) <= 60),
  empresa    text check (char_length(empresa) <= 60),
  bairro     text check (char_length(bairro) <= 60),
  cidade     text not null check (char_length(cidade) between 1 and 60),
  estado     text not null check (char_length(estado) between 1 and 40),
  pais       text not null default 'Brasil' check (char_length(pais) between 1 and 40),
  ativo      boolean not null default true,
  criado_em  timestamptz not null default now()
);
comment on table public.grupos is 'Grupos convidados (palestras, turmas, equipes). Cada grupo tem um link e um QR Code.';
-- O gestor do grupo decide se os participantes podem ver o mapa do grupo.
alter table public.grupos add column if not exists mapa_liberado boolean not null default false;
-- Participantes previstos (opcional): permite calcular a taxa de resposta.
alter table public.grupos add column if not exists previstos integer check (previstos between 1 and 100000);

create table if not exists public.respostas (
  id              uuid primary key default gen_random_uuid(),
  token_retirada  uuid not null default gen_random_uuid(),
  grupo           text references public.grupos(codigo) on update cascade on delete set null,
  pais            text not null,
  estado          text not null,
  cidade          text not null,
  bairro          text,
  setor           text,
  empresa         text,
  itens           smallint[] not null
                  check (array_length(itens, 1) = 30 and 0 <= all(itens) and 2 >= all(itens)),
  a smallint generated always as (itens[1]+itens[2]+itens[3]+itens[4]+itens[5]) stored,
  f smallint generated always as (itens[6]+itens[7]+itens[8]+itens[9]+itens[10]) stored,
  e smallint generated always as (itens[11]+itens[12]+itens[13]+itens[14]+itens[15]) stored,
  t smallint generated always as (itens[16]+itens[17]+itens[18]+itens[19]+itens[20]) stored,
  o smallint generated always as (itens[21]+itens[22]+itens[23]+itens[24]+itens[25]) stored,
  s smallint generated always as (itens[26]+itens[27]+itens[28]+itens[29]+itens[30]) stored,
  tcle_versao     text not null,
  criado_em       timestamptz not null default now()
);
-- Quem respondeu. O e-mail fica só aqui, fora da tabela de respostas, e nenhuma função do painel o mostra.
-- Guardado em forma única (ver _email_unico), para que cada pessoa valha uma vez só.
create table if not exists public.pessoas (
  id         uuid primary key default gen_random_uuid(),
  email      text not null unique,
  criado_em  timestamptz not null default now()
);
comment on table public.pessoas is 'E-mail confirmado de quem respondeu. Sigiloso: ligado às respostas só pelo código interno.';
-- Nome ou apelido, para as boas-vindas a quem volta (opcional), e se a pessoa quer receber lembrete.
alter table public.pessoas add column if not exists nome text check (char_length(nome) between 1 and 40);
alter table public.pessoas add column if not exists lembrete boolean not null default true;
-- Apagar a pessoa apaga todas as respostas dela.
alter table public.respostas add column if not exists pessoa uuid references public.pessoas(id) on delete cascade;
-- Quando a pessoa responde de novo, a resposta anterior sai do mapa atual e continua na evolução.
alter table public.respostas add column if not exists substituida_em timestamptz;
-- Quando o lembrete para renovar esta resposta foi enviado.
alter table public.respostas add column if not exists lembrada_em timestamptz;
create unique index if not exists respostas_uma_por_pessoa on public.respostas (pessoa) where substituida_em is null;
comment on table public.respostas is 'Respostas sigilosas: notas das 30 afirmações, local e versão do termo aceito. Sem nome, e-mail ou IP. As colunas grupo, setor e empresa são das respostas antigas: as novas usam respostas_grupos.';

-- Uma resposta pode valer para vários grupos. Quem sai de um grupo sai do mapa atual dele, e a resposta fica na evolução.
create table if not exists public.respostas_grupos (
  resposta   uuid not null references public.respostas(id) on delete cascade,
  grupo      text not null references public.grupos(codigo) on update cascade on delete cascade,
  entrou_em  timestamptz not null default now(),
  saiu_em    timestamptz,
  primary key (resposta, grupo)
);
create index if not exists respostas_grupos_grupo_idx on public.respostas_grupos (grupo);

-- Início do ciclo do grupo: a primeira resposta com e-mail e, depois, cada lembrete enviado ao gestor.
alter table public.grupos add column if not exists ciclo_desde date;

-- Fila de e-mails. A função enviar-fila (supabase/functions) envia pelo Gmail e apaga cada mensagem já enviada.
create table if not exists public.mensagens (
  id          bigint generated always as identity primary key,
  tipo        text not null check (tipo in ('codigo', 'gestor', 'pessoa')),
  para        text not null,
  assunto     text not null,
  corpo       text not null,
  criada_em   timestamptz not null default now(),
  pega_em     timestamptz,
  tentativas  int not null default 0,
  erro        text
);

-- Confirmação do e-mail: o código e o passe ficam só em resumo criptográfico e são apagados depois de vencidos.
create table if not exists public.codigos (
  email       text primary key,
  sal         uuid not null,
  resumo      bytea not null,
  expira_em   timestamptz not null,
  tentativas  int not null default 0,
  enviado_em  timestamptz not null default now(),
  dia         date not null,
  pedidos     int not null default 1
);
create table if not exists public.passes (
  resumo     bytea primary key,
  email      text not null,
  expira_em  timestamptz not null
);
create table if not exists public.envios (dia date primary key, n int not null);
comment on table public.envios is 'Quantos e-mails saíram em cada dia, para não passar do limite do Gmail.';
create index if not exists respostas_grupo_idx on public.respostas (grupo);
create index if not exists respostas_local_idx on public.respostas (lower(estado), lower(cidade));

-- Ninguém acessa as tabelas diretamente pela internet: só pelas funções abaixo.
alter table public.grupos    enable row level security;
alter table public.respostas enable row level security;
alter table public.pessoas   enable row level security;
alter table public.respostas_grupos enable row level security;
alter table public.codigos   enable row level security;
alter table public.passes    enable row level security;
alter table public.envios    enable row level security;
alter table public.mensagens enable row level security;
revoke all on public.grupos, public.respostas, public.pessoas, public.respostas_grupos, public.codigos, public.passes, public.envios, public.mensagens from anon, authenticated;

-- ---------- Funções auxiliares ---------------------------------------

create or replace function public._limpa(t text, maxlen int default 60)
returns text language sql immutable as $$
  select nullif(left(regexp_replace(btrim(coalesce(t, '')), '\s+', ' ', 'g'), maxlen), '')
$$;

-- Nota de 0 a 10 de uma dimensão (d de 0 a 5: A, F, E, T, O, S).
-- Com as 5 respostas, é a soma. Com 1 em branco (null), é proporcional: soma / pontos possíveis x 10.
-- Com menos de 4 respostas, não há nota. As colunas a, f, e, t, o, s da tabela só valem para dimensões
-- completas (ficam nulas se houver branco): use sempre esta função.
create or replace function public._nota(p_itens smallint[], d int)
returns numeric language sql immutable as $$
  select case count(v) when 5 then sum(v)::numeric when 4 then round(sum(v) * 10 / 8.0, 2) end
  from unnest(p_itens[d * 5 + 1 : d * 5 + 5]) v
$$;

-- Regras do mapa dinâmico, em dias corridos no horário de Brasília. Para mudar, basta mudar aqui.
create or replace function public._dias_trava()    returns int language sql immutable as $$ select 91 $$;   -- para responder de novo, e do lembrete à pessoa
create or replace function public._dias_validade() returns int language sql immutable as $$ select 180 $$;  -- para a resposta valer no mapa
create or replace function public._dias_guarda()   returns int language sql immutable as $$ select 365 $$;  -- para a resposta ficar na base; depois, só as médias
create or replace function public._dias_gestor()   returns int language sql immutable as $$ select 150 $$;  -- entre os lembretes ao gestor
create or replace function public._max_envios()    returns int language sql immutable as $$ select 450 $$;  -- e-mails por dia, no app inteiro (o Gmail comum aceita 500)
create or replace function public._max_lembretes() returns int language sql immutable as $$ select 150 $$;  -- dos quais lembretes, para sobrar envio para os códigos
create or replace function public._site()          returns text language sql immutable as $$ select 'https://afetos.felicidadenaoesorte.com.br'::text $$;
create or replace function public._dia(t timestamptz) returns date language sql immutable as $$ select (t at time zone 'America/Sao_Paulo')::date $$;

-- A resposta está no mapa atual? Só a mais recente de cada pessoa, dentro da validade.
-- Respostas de antes do e-mail (pessoa nula) aparecem só na evolução.
create or replace function public._vale(r public.respostas)
returns boolean language sql stable as $$
  select r.pessoa is not null and r.substituida_em is null
     and public._dia(now()) - public._dia(r.criado_em) <= public._dias_validade()
$$;

-- Grupos de uma resposta que cabem no filtro. Com p_hist, inclui os grupos de que a pessoa já saiu.
create or replace function public._vinculos(p_resposta uuid, p jsonb, p_hist boolean)
returns setof public.grupos language sql stable security definer set search_path = public as $$
  select g.* from public.respostas_grupos v join public.grupos g on g.codigo = v.grupo
  where v.resposta = p_resposta and (p_hist or v.saiu_em is null)
    and (p->>'grupo'   is null or g.codigo = p->>'grupo')
    and (p->>'empresa' is null or lower(coalesce(g.empresa, '')) = lower(p->>'empresa'))
    and (p->>'setor'   is null or lower(coalesce(g.setor, ''))   = lower(p->>'setor'))
$$;

-- Mapa atual (p_hist falso) ou todas as respostas já dadas (p_hist verdadeiro, para a evolução e a estatística).
drop function if exists public._filtra(public.respostas, jsonb);
create or replace function public._filtra(r public.respostas, p jsonb, p_hist boolean default false)
returns boolean language sql stable as $$
  select (p_hist or public._vale(r))
     and (p->>'pais'    is null or lower(r.pais)    = lower(p->>'pais'))
     and (p->>'estado'  is null or lower(r.estado)  = lower(p->>'estado'))
     and (p->>'cidade'  is null or lower(r.cidade)  = lower(p->>'cidade'))
     and (p->>'bairro'  is null or lower(coalesce(r.bairro, ''))  = lower(p->>'bairro'))
     and case
       when p->>'grupo' = 'individual' then not exists (select 1 from public._vinculos(r.id, '{}'::jsonb, p_hist))
       when coalesce(p->>'grupo', p->>'empresa', p->>'setor') is not null then exists (select 1 from public._vinculos(r.id, p, p_hist))
       else true end
$$;

-- ---------- Funções públicas (chamadas pelo app) ---------------------

-- Dados de um grupo ativo, para o convite (link ou QR Code).
create or replace function public.grupo_info(p_codigo text)
returns json language sql stable security definer set search_path = public as $$
  select json_build_object('codigo', codigo, 'nome', nome, 'setor', setor, 'empresa', empresa,
                           'bairro', bairro, 'cidade', cidade, 'estado', estado, 'pais', pais,
                           'mapa_liberado', mapa_liberado)
  from public.grupos where codigo = lower(p_codigo) and ativo
$$;

-- ---------- E-mail de quem responde ----------------------------------

-- Forma única do e-mail: "Ana.Lima+teste@Gmail.com" e "analima@gmail.com" são a mesma caixa, e a mesma pessoa.
create or replace function public._email_unico(t text)
returns text language plpgsql immutable as $$
declare e text := lower(btrim(coalesce(t, ''))); u text; d text;
begin
  if char_length(e) > 254 or e !~ '^[^@\s<>",;]+@[^@\s<>",;]+\.[^@\s<>",;.]+$' then return null; end if;
  u := split_part(split_part(e, '@', 1), '+', 1); d := split_part(e, '@', 2);
  if d in ('gmail.com', 'googlemail.com') then u := replace(u, '.', ''); d := 'gmail.com'; end if;
  if u = '' then return null; end if;
  return u || '@' || d;
end $$;

create or replace function public._resumo_cod(t text)
returns bytea language sql immutable as $$ select sha256(convert_to(t, 'UTF8')) $$;

-- Põe um e-mail na fila. Devolve falso se o limite do dia acabou.
create or replace function public._enfileira(p_tipo text, p_para text, p_assunto text, p_corpo text)
returns boolean language plpgsql volatile security definer set search_path = public as $$
begin
  insert into public.envios as v (dia, n) values (public._dia(now()), 1) on conflict (dia) do update set n = v.n + 1 where v.n < public._max_envios();
  if not found then return false; end if;
  insert into public.mensagens (tipo, para, assunto, corpo) values (p_tipo, p_para, p_assunto, p_corpo);
  return true;
end $$;

-- Chama a função que esvazia a fila. Não leva nenhum dado nem senha: quem a chamar só adianta o envio.
create or replace function public._acorda_envio()
returns void language plpgsql volatile security definer set search_path = public as $$
begin
  perform net.http_post(url := 'https://uundgdzrtzexrhtogqki.supabase.co/functions/v1/enviar-fila', timeout_milliseconds := 8000);
exception when invalid_schema_name or undefined_function then raise exception 'envio_desligado';
end $$;

-- Só a função enviar-fila usa as duas abaixo (papel service_role).
create or replace function public.fila_pegar(p_max int default 40)
returns table (id bigint, para text, assunto text, corpo text) language plpgsql volatile security definer set search_path = public as $$
begin
  delete from public.mensagens m where (m.tipo = 'codigo' and m.criada_em < now() - interval '15 minutes') or m.criada_em < now() - interval '7 days';
  return query
    update public.mensagens m set pega_em = now(), tentativas = m.tentativas + 1
    where m.id in (select x.id from public.mensagens x where x.tentativas < 3 and (x.pega_em is null or x.pega_em < now() - interval '5 minutes')
                   order by x.tipo <> 'codigo', x.id limit p_max for update skip locked)
    returning m.id, m.para, m.assunto, m.corpo;
end $$;

create or replace function public.fila_resultado(p_id bigint, p_erro text default null)
returns void language plpgsql volatile security definer set search_path = public as $$
begin
  if p_erro is null then delete from public.mensagens where id = p_id;
  else update public.mensagens set erro = left(p_erro, 300) where id = p_id; end if;
end $$;

-- Lembretes do dia: ao gestor, a cada 150 dias; à pessoa, quando ela já pode renovar a resposta (uma vez por resposta).
create or replace function public._lembretes()
returns void language plpgsql volatile security definer set search_path = public as $$
declare hoje date := public._dia(now()); x record; n int := 0;
begin
  -- Um e-mail por gestor, com todos os grupos que venceram. Sem gestor do grupo, vai ao da instituição; sem este, ao administrador.
  for x in
    with g as (select codigo, nome, empresa from public.grupos where ativo and hoje - ciclo_desde >= public._dias_gestor()),
    d as (
      select g.*, t.email from g cross join lateral (
        select email from public.gestores where grupo = g.codigo
        union select email from public.gestores_instituicao i where lower(i.instituicao) = lower(g.empresa) and not exists (select 1 from public.gestores where grupo = g.codigo)
        union select email from public.admins where not exists (select 1 from public.gestores where grupo = g.codigo)
          and not exists (select 1 from public.gestores_instituicao i where lower(i.instituicao) = lower(g.empresa))) t)
    select email, array_agg(codigo) as cods, string_agg('- ' || concat_ws(' · ', nome, empresa) || ': ' || public._site() || '/?g=' || codigo, E'\n' order by nome) as linhas
    from d group by email order by email
  loop
    exit when n >= public._max_lembretes() or not public._enfileira('gestor', x.email, 'Mapa AFETOS: hora de renovar o mapa do seu grupo',
      E'Olá!\n\nJá se passaram ' || public._dias_gestor() || E' dias. Convide a equipe a responder de novo até ' || to_char(hoje + public._dias_validade() - public._dias_gestor(), 'DD/MM/YYYY')
      || E', para o mapa continuar completo. As respostas que passam de ' || public._dias_validade() || E' dias saem do mapa atual.\n\nLinks para enviar:\n' || x.linhas
      || E'\n\nResponder é voluntário e sigiloso: não pergunte quem respondeu nem o que respondeu.\n\nMapa AFETOS');
    n := n + 1;
    update public.grupos set ciclo_desde = hoje where codigo = any(x.cods);
  end loop;
  for x in
    select r.id, p.email, p.nome from public.respostas r join public.pessoas p on p.id = r.pessoa
    where p.lembrete and r.lembrada_em is null and public._vale(r) and hoje - public._dia(r.criado_em) >= public._dias_trava()
    order by r.criado_em
  loop
    exit when n >= public._max_lembretes() or not public._enfileira('pessoa', x.email, 'Mapa AFETOS: você já pode renovar o seu mapa',
      'Olá' || coalesce(', ' || x.nome, '') || E'!\n\nJá se passaram ' || public._dias_trava() || E' dias desde a sua última resposta. Refaça o autodiagnóstico e veja o que mudou:\n' || public._site()
      || E'\n\nLeva cerca de 5 minutos e é voluntário. Para não receber lembretes, abra “Meu mapa” no aplicativo e use “Parar lembretes”.\n\nMapa AFETOS');
    n := n + 1;
    update public.respostas set lembrada_em = now() where id = x.id;
  end loop;
  if n > 0 then perform public._acorda_envio(); end if;
end $$;

-- Pede o código de confirmação. Não conta se o e-mail já respondeu: só quem recebe o código fica sabendo.
create or replace function public.pedir_codigo(p_email text)
returns json language plpgsql volatile security definer set search_path = public as $$
declare e text := public._email_unico(p_email); k public.codigos; hoje date := public._dia(now()); c text; s uuid := gen_random_uuid();
begin
  if e is null then return json_build_object('ok', false, 'motivo', 'email_invalido'); end if;
  delete from public.codigos where enviado_em < now() - interval '1 day';
  delete from public.passes where expira_em < now();
  select * into k from public.codigos where email = e for update;
  if found and k.enviado_em > now() - interval '60 seconds' then
    return json_build_object('ok', false, 'motivo', 'aguarde', 'espera', ceil(extract(epoch from k.enviado_em + interval '60 seconds' - now())));
  end if;
  if k.dia = hoje and k.pedidos >= 5 then return json_build_object('ok', false, 'motivo', 'limite_pessoa'); end if;
  -- 6 algarismos, sorteados com o gerador seguro do banco
  c := lpad((('x' || left(gen_random_uuid()::text, 8))::bit(32)::bigint % 1000000)::text, 6, '0');
  if not public._enfileira('codigo', lower(btrim(p_email)), 'Seu código do Mapa AFETOS: ' || c,
    'Seu código é ' || c || E'. Ele vale por 15 minutos.\n\nDigite-o na página do Mapa AFETOS para continuar. Se você não pediu este código, ignore esta mensagem.')
  then return json_build_object('ok', false, 'motivo', 'limite_dia'); end if;
  insert into public.codigos as x (email, sal, resumo, expira_em, dia) values (e, s, public._resumo_cod(s || c), now() + interval '15 minutes', hoje)
  on conflict (email) do update set sal = excluded.sal, resumo = excluded.resumo, expira_em = excluded.expira_em, tentativas = 0, enviado_em = now(),
    pedidos = case when x.dia = hoje then x.pedidos + 1 else 1 end, dia = hoje;
  perform public._acorda_envio();   -- se o envio estiver desligado, desfaz tudo
  return json_build_object('ok', true);
end $$;

-- Passe: prova, por 24 horas, que o e-mail foi confirmado. Vale para um envio.
create or replace function public._novo_passe(p_email text)
returns text language plpgsql volatile security definer set search_path = public as $$
declare v text := gen_random_uuid()::text || gen_random_uuid()::text;
begin
  insert into public.passes (resumo, email, expira_em) values (public._resumo_cod(v), public._email_unico(p_email), now() + interval '24 hours');
  return v;
end $$;

create or replace function public._email_do_passe(p_passe text)
returns text language plpgsql stable security definer set search_path = public as $$
declare e text;
begin
  select email into e from public.passes where resumo = public._resumo_cod(coalesce(p_passe, '')) and expira_em > now();
  if e is null then raise exception 'passe_vencido'; end if;
  return e;
end $$;

create or replace function public._situacao(r public.respostas)
returns text language sql stable as $$
  select case when r.pessoa is null then 'teste' when r.substituida_em is not null then 'substituida'
              when public._vale(r) then 'atual' else 'vencida' end
$$;

-- O que a própria pessoa vê sobre a sua resposta: situação, prazos e grupos ativos. Sem as notas.
create or replace function public._participacao(r public.respostas)
returns json language sql stable security definer set search_path = public as $$
  select json_build_object('nome', (select nome from public.pessoas where id = r.pessoa), 'lembrete', (select lembrete from public.pessoas where id = r.pessoa),
    'id', r.id, 'token', r.token_retirada, 'situacao', public._situacao(r),
    'pode_responder', r.pessoa is null or r.substituida_em is not null or public._dia(now()) - public._dia(r.criado_em) >= public._dias_trava(), 'data', public._dia(r.criado_em),
    'libera_em', public._dia(r.criado_em) + public._dias_trava(), 'vale_ate', public._dia(r.criado_em) + public._dias_validade(),
    'grupos', coalesce((select json_agg(json_build_object('codigo', g.codigo, 'nome', g.nome, 'empresa', g.empresa, 'mapa_liberado', g.mapa_liberado) order by g.nome)
                        from public._vinculos(r.id, '{}'::jsonb, false) g where g.ativo), '[]'::json))
$$;

-- Situação de quem confirmou o e-mail: pode responder agora? Já tem resposta valendo?
create or replace function public.situacao(p_passe text)
returns json language plpgsql stable security definer set search_path = public as $$
declare quem text := public._email_do_passe(p_passe); r public.respostas;
begin
  select x.* into r from public.respostas x join public.pessoas p on p.id = x.pessoa where p.email = quem and x.substituida_em is null;
  if r.id is null then return json_build_object('pode_responder', true, 'resposta', null); end if;
  return json_build_object('pode_responder', public._participacao(r)->'pode_responder', 'resposta', public._participacao(r));
end $$;

create or replace function public.confirmar_codigo(p_email text, p_codigo text)
returns json language plpgsql volatile security definer set search_path = public as $$
declare e text := public._email_unico(p_email); k public.codigos; v text;
begin
  update public.codigos set tentativas = tentativas + 1 where email = e and expira_em > now() and tentativas < 5 returning * into k;
  if not found then return json_build_object('ok', false, 'motivo', 'codigo_vencido'); end if;
  -- responde sem "raise", para a tentativa errada ficar contada
  if k.resumo <> public._resumo_cod(k.sal || regexp_replace(coalesce(p_codigo, ''), '\D', '', 'g')) then
    return json_build_object('ok', false, 'motivo', case when k.tentativas >= 5 then 'codigo_vencido' else 'codigo_errado' end); end if;
  update public.codigos set expira_em = now() where email = e;
  v := public._novo_passe(e);
  return json_build_object('ok', true, 'passe', v, 'situacao', public.situacao(v));
end $$;

-- ---------- Respostas ------------------------------------------------

-- Envia uma resposta com o e-mail já confirmado. Ela substitui a anterior da mesma pessoa no mapa e vale para os grupos
-- indicados. País, estado, cidade e bairro (onde a pessoa mora) são obrigatórios.
drop function if exists public.enviar_resposta(int[], text, text, text, text, text, text);
create or replace function public.enviar_resposta(
  p_itens int[], p_tcle text, p_passe text, p_grupos text[] default '{}',
  p_pais text default null, p_estado text default null, p_cidade text default null, p_bairro text default null, p_nome text default null)
returns json language plpgsql volatile security definer set search_path = public as $$
declare r public.respostas; e text; quem uuid; gs text[];
begin
  if p_itens is null or array_length(p_itens, 1) is distinct from 30 or exists (select 1 from unnest(p_itens) v where v not between 0 and 2) then
    raise exception 'respostas_invalidas';
  end if;
  -- Item em branco (null) é permitido: no máximo 1 em cada dimensão.
  if exists (select 1 from generate_series(0, 5) d where public._nota(p_itens::smallint[], d) is null) then
    raise exception 'respostas_insuficientes';
  end if;
  if public._limpa(p_tcle, 10) is null then raise exception 'termo_nao_aceito'; end if;
  if public._limpa(p_pais, 40) is null or public._limpa(p_estado, 40) is null
     or public._limpa(p_cidade) is null or public._limpa(p_bairro) is null then
    raise exception 'local_incompleto';
  end if;
  select coalesce(array_agg(distinct lower(btrim(g))), '{}') into gs from unnest(p_grupos) g where btrim(g) <> '';
  if cardinality(gs) > 10 then raise exception 'grupos_demais'; end if;
  if (select count(*) from public.grupos where codigo = any(gs) and ativo) <> cardinality(gs) then raise exception 'grupo_inexistente'; end if;

  e := public._email_do_passe(p_passe);
  -- o "do update" tranca a linha: dois envios ao mesmo tempo não passam pela trava
  insert into public.pessoas as p (email, nome) values (e, public._limpa(p_nome, 40))
  on conflict (email) do update set nome = coalesce(excluded.nome, p.nome) returning id into quem;
  if exists (select 1 from public.respostas x where x.pessoa = quem and x.substituida_em is null
             and public._dia(now()) - public._dia(x.criado_em) < public._dias_trava()) then
    raise exception 'ainda_nao';
  end if;
  update public.respostas set substituida_em = now() where pessoa = quem and substituida_em is null;
  insert into public.respostas (pessoa, pais, estado, cidade, bairro, itens, tcle_versao)
  values (quem, public._limpa(p_pais, 40), public._limpa(p_estado, 40), public._limpa(p_cidade), public._limpa(p_bairro),
          p_itens::smallint[], public._limpa(p_tcle, 10))
  returning * into r;
  insert into public.respostas_grupos (resposta, grupo) select r.id, g from unnest(gs) g;
  update public.grupos set ciclo_desde = public._dia(now()) where codigo = any(gs) and ciclo_desde is null;
  delete from public.passes where email = e;
  return public._participacao(r);
end $$;

-- Com o comprovante guardado no aparelho (id e token), a pessoa cuida da própria resposta sem pedir outro código.
create or replace function public._por_comprovante(p_id uuid, p_token uuid)
returns public.respostas language plpgsql stable security definer set search_path = public as $$
declare r public.respostas;
begin
  select * into r from public.respostas where id = p_id and token_retirada = p_token;
  if r.id is null then raise exception 'resposta_inexistente'; end if;
  return r;
end $$;

create or replace function public.participacao(p_id uuid, p_token uuid)
returns json language sql stable security definer set search_path = public as $$
  select public._participacao(public._por_comprovante(p_id, p_token))
$$;

-- Usa a resposta que já está valendo em mais um grupo.
create or replace function public.entrar_grupo(p_id uuid, p_token uuid, p_grupo text)
returns json language plpgsql volatile security definer set search_path = public as $$
declare r public.respostas := public._por_comprovante(p_id, p_token); c text := lower(btrim(coalesce(p_grupo, '')));
begin
  if not public._vale(r) then raise exception 'resposta_vencida'; end if;
  if not exists (select 1 from public.grupos where codigo = c and ativo) then raise exception 'grupo_inexistente'; end if;
  if (select count(*) from public.respostas_grupos where resposta = r.id and saiu_em is null and grupo <> c) >= 10 then raise exception 'grupos_demais'; end if;
  insert into public.respostas_grupos (resposta, grupo) values (r.id, c)
  on conflict (resposta, grupo) do update set saiu_em = null;
  update public.grupos set ciclo_desde = public._dia(now()) where codigo = c and ciclo_desde is null;
  return public._participacao(r);
end $$;

-- Sai do mapa atual de um grupo (por exemplo, ao deixar a empresa).
create or replace function public.sair_grupo(p_id uuid, p_token uuid, p_grupo text)
returns json language plpgsql volatile security definer set search_path = public as $$
declare r public.respostas := public._por_comprovante(p_id, p_token);
begin
  update public.respostas_grupos set saiu_em = now() where resposta = r.id and grupo = lower(btrim(coalesce(p_grupo, ''))) and saiu_em is null;
  return public._participacao(r);
end $$;

-- Liga ou desliga os lembretes por e-mail.
create or replace function public.definir_lembrete(p_id uuid, p_token uuid, p_ativo boolean)
returns json language plpgsql volatile security definer set search_path = public as $$
declare r public.respostas := public._por_comprovante(p_id, p_token);
begin
  update public.pessoas set lembrete = coalesce(p_ativo, false) where id = r.pessoa;
  return public._participacao(r);
end $$;

-- Retira uma resposta (com o comprovante). Se era a única da pessoa, o e-mail também é apagado.
create or replace function public.retirar_resposta(p_id uuid, p_token uuid)
returns boolean language plpgsql volatile security definer set search_path = public as $$
declare quem uuid;
begin
  delete from public.respostas where id = p_id and token_retirada = p_token returning pessoa into quem;
  if not found then return false; end if;
  delete from public.pessoas p where p.id = quem and not exists (select 1 from public.respostas where pessoa = quem);
  return true;
end $$;

-- Apaga o e-mail e todas as respostas da pessoa, atuais e antigas.
create or replace function public.apagar_tudo(p_id uuid, p_token uuid)
returns boolean language plpgsql volatile security definer set search_path = public as $$
declare r public.respostas := public._por_comprovante(p_id, p_token);
begin
  if r.pessoa is null then delete from public.respostas where id = r.id; return true; end if;
  delete from public.passes using public.pessoas p where p.id = r.pessoa and passes.email = p.email;
  delete from public.codigos using public.pessoas p where p.id = r.pessoa and codigos.email = p.email;
  delete from public.mensagens m using public.pessoas p where p.id = r.pessoa and public._email_unico(m.para) = p.email;
  delete from public.pessoas where id = r.pessoa;
  return true;
end $$;

-- Administradores: e-mails de contas do Supabase Auth que podem ver o mapa geral.
create table if not exists public.admins (
  email     text primary key check (email = lower(email)),
  criado_em timestamptz not null default now()
);
alter table public.admins enable row level security;
revoke all on public.admins from anon, authenticated;

create or replace function public._eh_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.admins where email = lower(coalesce(auth.jwt() ->> 'email', '')))
$$;

-- O app pergunta se quem está logado é administrador.
create or replace function public.sou_admin()
returns boolean language sql stable security definer set search_path = public as $$ select public._eh_admin() $$;

-- Gestores: líderes que acompanham um ou mais grupos (cadastrados pelo administrador).
create table if not exists public.gestores (
  email     text not null check (email = lower(email)),
  grupo     text not null references public.grupos(codigo) on delete cascade,
  criado_em timestamptz not null default now(),
  primary key (email, grupo)
);
alter table public.gestores enable row level security;
revoke all on public.gestores from anon, authenticated;

-- Gestores de instituição: veem e administram todos os grupos de uma instituição (campo "empresa").
create table if not exists public.gestores_instituicao (
  email       text not null check (email = lower(email)),
  instituicao text not null check (char_length(instituicao) between 1 and 60),
  criado_em   timestamptz not null default now(),
  primary key (email, instituicao)
);
alter table public.gestores_instituicao enable row level security;
revoke all on public.gestores_instituicao from anon, authenticated;

create or replace function public._email()
returns text language sql stable as $$ select lower(coalesce(auth.jwt() ->> 'email', '')) $$;

-- Gestor da instituição (ou administrador).
create or replace function public._gere_inst(i text)
returns boolean language sql stable security definer set search_path = public as $$
  select public._eh_admin() or (coalesce(btrim(i), '') <> '' and exists (
    select 1 from public.gestores_instituicao where email = public._email() and email <> '' and lower(instituicao) = lower(btrim(i))))
$$;

-- Gestor do grupo, gestor da instituição do grupo, ou administrador.
create or replace function public._gere_grupo(c text)
returns boolean language sql stable security definer set search_path = public as $$
  select public._eh_admin()
      or exists (select 1 from public.gestores where email = public._email() and email <> '' and grupo = lower(c))
      or exists (select 1 from public.grupos g join public.gestores_instituicao gi on lower(gi.instituicao) = lower(g.empresa)
                 where g.codigo = lower(c) and gi.email = public._email() and gi.email <> '')
$$;

-- Tem conta de login criada no Supabase Auth? (null se não for possível saber)
create or replace function public._tem_conta(e text)
returns boolean language plpgsql stable security definer set search_path = public as $$
begin
  return exists (select 1 from auth.users u where lower(u.email) = lower(e));
exception when others then return null;
end $$;

-- Código de grupo: nome legível + sufixo aleatório (difícil de adivinhar).
create or replace function public._slug(t text)
returns text language sql immutable as $$
  select btrim(regexp_replace(regexp_replace(
    translate(lower(coalesce(t, '')), 'áàâãäéèêëíìîïóòôõöúùûüçñ', 'aaaaaeeeeiiiiooooouuuucn'),
    '[^a-z0-9]+', '-', 'g'), '-+', '-', 'g'), '-')
$$;

create or replace function public._novo_codigo(base text)
returns text language plpgsql volatile set search_path = public as $$
declare b text := left(btrim(public._slug(base), '-'), 34); c text; k text := 'abcdefghjkmnpqrstuvwxyz23456789'; u bytea; i int;
begin
  b := btrim(b, '-'); if b = '' then b := 'grupo'; end if;
  loop
    u := uuid_send(gen_random_uuid()); c := b || '-';
    for i in 0..4 loop c := c || substr(k, 1 + get_byte(u, i) % 31, 1); end loop;
    exit when not exists (select 1 from public.grupos where codigo = c);
  end loop;
  return c;
end $$;

-- Pode ver o mapa do grupo: gestor, administrador, ou qualquer um se o gestor liberou.
create or replace function public._ve_grupo(c text)
returns boolean language sql stable security definer set search_path = public as $$
  select public._gere_grupo(c) or exists (select 1 from public.grupos where codigo = lower(c) and mapa_liberado)
$$;

-- Papel de quem está logado.
create or replace function public.meu_papel()
returns json language sql stable security definer set search_path = public as $$
  select json_build_object('email', public._email(), 'admin', public._eh_admin(),
    'gestor', public._eh_admin()
              or exists (select 1 from public.gestores where email = public._email() and email <> '')
              or exists (select 1 from public.gestores_instituicao where email = public._email() and email <> ''),
    'instituicoes', coalesce((select json_agg(instituicao order by instituicao) from public.gestores_instituicao
                              where email = public._email() and email <> ''), '[]'::json))
$$;

-- Grupos que o gestor acompanha (o administrador vê todos). Inclui os desativados, para reativar.
drop function if exists public.meus_grupos();
create function public.meus_grupos()
returns table (codigo text, nome text, empresa text, setor text, cidade text, estado text, mapa_liberado boolean, n bigint,
               bairro text, pais text, ativo boolean, pode_editar boolean, criado_em timestamptz, previstos integer)
language plpgsql stable security definer set search_path = public as $$
begin
  if public._email() = '' then raise exception 'nao_autorizado'; end if;
  return query
    select g.codigo, g.nome, g.empresa, g.setor, g.cidade, g.estado, g.mapa_liberado,
           (select count(*) from public.respostas r where public._filtra(r, jsonb_build_object('grupo', g.codigo))),
           g.bairro, g.pais, g.ativo, public._gere_inst(g.empresa), g.criado_em, g.previstos
    from public.grupos g
    where public._gere_grupo(g.codigo) and (g.ativo or public._gere_inst(g.empresa))
    order by g.empresa nulls last, g.setor nulls first, g.nome;
end $$;

-- Cria um grupo: administrador (qualquer instituição) ou gestor da instituição.
drop function if exists public.grupo_criar(text, text, text, text, text, text, text);
create or replace function public.grupo_criar(p_nome text, p_empresa text, p_setor text, p_cidade text, p_estado text,
  p_bairro text default null, p_pais text default 'Brasil', p_previstos integer default null)
returns json language plpgsql volatile security definer set search_path = public as $$
declare c text; emp text := public._limpa(p_empresa); inst text;
begin
  if public._email() = '' then raise exception 'nao_autorizado'; end if;
  if not public._eh_admin() then
    if emp is null or not public._gere_inst(emp) then raise exception 'nao_autorizado'; end if;
    -- mantém a grafia cadastrada da instituição
    select instituicao into inst from public.gestores_instituicao where email = public._email() and lower(instituicao) = lower(emp) limit 1;
    emp := coalesce(inst, emp);
  elsif emp is not null then
    select g.empresa into inst from public.grupos g where lower(g.empresa) = lower(emp) order by g.criado_em limit 1;
    emp := coalesce(inst, emp);
  end if;
  if public._limpa(p_nome, 80) is null then raise exception 'nome_obrigatorio'; end if;
  if public._limpa(p_cidade) is null or public._limpa(p_estado, 40) is null then raise exception 'local_incompleto'; end if;
  c := public._novo_codigo(concat_ws('-', emp, public._limpa(p_setor), public._limpa(p_nome, 80)));
  insert into public.grupos (codigo, nome, empresa, setor, bairro, cidade, estado, pais, previstos)
  values (c, public._limpa(p_nome, 80), emp, public._limpa(p_setor), public._limpa(p_bairro), public._limpa(p_cidade),
          public._limpa(p_estado, 40), coalesce(public._limpa(p_pais, 40), 'Brasil'), nullif(p_previstos, 0));
  return json_build_object('codigo', c);
end $$;

-- Edita nome, setor e local. O código (link e QR) nunca muda. Só o administrador muda a instituição.
drop function if exists public.grupo_editar(text, text, text, text, text, text, text);
create or replace function public.grupo_editar(p_codigo text, p_nome text, p_setor text, p_cidade text, p_estado text,
  p_bairro text default null, p_empresa text default null, p_previstos integer default null)
returns boolean language plpgsql volatile security definer set search_path = public as $$
begin
  if not public._gere_grupo(p_codigo) then raise exception 'nao_autorizado'; end if;
  if public._limpa(p_nome, 80) is null then raise exception 'nome_obrigatorio'; end if;
  if public._limpa(p_cidade) is null or public._limpa(p_estado, 40) is null then raise exception 'local_incompleto'; end if;
  update public.grupos set nome = public._limpa(p_nome, 80), setor = public._limpa(p_setor), bairro = public._limpa(p_bairro),
    cidade = public._limpa(p_cidade), estado = public._limpa(p_estado, 40), previstos = nullif(p_previstos, 0),
    empresa = case when public._eh_admin() and p_empresa is not null then public._limpa(p_empresa) else empresa end
  where codigo = lower(p_codigo);
  return found;
end $$;

-- Desativa (não recebe mais respostas; as respostas ficam) ou reativa um grupo.
create or replace function public.grupo_ativar(p_codigo text, p_ativo boolean)
returns boolean language plpgsql volatile security definer set search_path = public as $$
begin
  if not exists (select 1 from public.grupos g where g.codigo = lower(p_codigo) and public._gere_inst(g.empresa)) then
    raise exception 'nao_autorizado'; end if;
  update public.grupos set ativo = coalesce(p_ativo, true) where codigo = lower(p_codigo);
  return found;
end $$;

-- O gestor libera ou fecha o mapa do grupo para os participantes.
create or replace function public.liberar_mapa(p_codigo text, p_liberado boolean)
returns boolean language plpgsql volatile security definer set search_path = public as $$
begin
  if not public._gere_grupo(p_codigo) then raise exception 'nao_autorizado'; end if;
  update public.grupos set mapa_liberado = coalesce(p_liberado, false) where codigo = lower(p_codigo);
  return found;
end $$;

-- Gestores de grupo: o administrador vê e cadastra todos; o gestor de instituição, os dos grupos dela.
drop function if exists public.gestores_listar();
create function public.gestores_listar()
returns table (email text, grupo text, nome text, empresa text, conta boolean)
language plpgsql stable security definer set search_path = public as $$
begin
  if public._email() = '' then raise exception 'nao_autorizado'; end if;
  return query select x.email, x.grupo, g.nome, g.empresa, public._tem_conta(x.email)
    from public.gestores x join public.grupos g on g.codigo = x.grupo
    where public._gere_inst(g.empresa) order by x.email, g.nome;
end $$;

create or replace function public.gestor_definir(p_email text, p_grupo text, p_ativo boolean)
returns boolean language plpgsql volatile security definer set search_path = public as $$
declare e text := lower(trim(coalesce(p_email, '')));
begin
  if not exists (select 1 from public.grupos g where g.codigo = lower(p_grupo) and public._gere_inst(g.empresa)) then
    raise exception 'nao_autorizado'; end if;
  if e !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then raise exception 'email_invalido'; end if;
  if p_ativo then
    insert into public.gestores (email, grupo) values (e, lower(p_grupo)) on conflict do nothing;
  else
    delete from public.gestores where email = e and grupo = lower(p_grupo);
  end if;
  return true;
end $$;

-- Resumo de um recorte (interno). As notas só aparecem com 3 ou mais respostas.
create or replace function public._resumo(p jsonb default '{}'::jsonb)
returns json language sql stable security definer set search_path = public as $$
  with x as (
    select r.id, r.criado_em, public._nota(r.itens, 0) as a, public._nota(r.itens, 1) as f, public._nota(r.itens, 2) as e, public._nota(r.itens, 3) as t, public._nota(r.itens, 4) as o, public._nota(r.itens, 5) as s
    from public.respostas r where public._filtra(r, coalesce(p, '{}'::jsonb)))
  select case when count(*) < 3 then json_build_object('n', count(*))
  else json_build_object(
    'n', count(*),
    'grupos', (select count(distinct coalesce(v.codigo, 'individual')) from x x2 left join lateral public._vinculos(x2.id, coalesce(p, '{}'::jsonb), false) v on true),
    'media', json_build_array(round(avg(a),2), round(avg(f),2), round(avg(e),2), round(avg(t),2), round(avg(o),2), round(avg(s),2)),
    'min',   json_build_array(min(a), min(f), min(e), min(t), min(o), min(s)),
    'max',   json_build_array(max(a), max(f), max(e), max(t), max(o), max(s)),
    'ultima', max(criado_em))
  end from x
$$;

-- Comparação por nível (interno). Médias só com 3 ou mais respostas.
create or replace function public._comparar(p jsonb default '{}'::jsonb, p_por text default 'grupo')
returns table (valor text, rotulo text, n bigint, a numeric, f numeric, e numeric, t numeric, o numeric, s numeric)
language sql stable security definer set search_path = public as $$
  -- Uma resposta que vale para dois grupos aparece nos dois, mas conta uma vez só em cada linha.
  with x as (
    select distinct on (r.id, k.chave) k.chave, k.nome,
      public._nota(r.itens, 0) as a, public._nota(r.itens, 1) as f, public._nota(r.itens, 2) as e, public._nota(r.itens, 3) as t, public._nota(r.itens, 4) as o, public._nota(r.itens, 5) as s
    from public.respostas r
    left join lateral public._vinculos(r.id, coalesce(p, '{}'::jsonb), false) g on p_por in ('empresa','setor','grupo')
    cross join lateral (select
      case p_por
        when 'pais' then lower(r.pais) when 'estado' then lower(r.estado) when 'cidade' then lower(r.cidade)
        when 'bairro' then lower(coalesce(r.bairro, '')) when 'empresa' then lower(coalesce(g.empresa, ''))
        when 'setor' then lower(coalesce(g.setor, '')) when 'grupo' then coalesce(g.codigo, 'individual')
      end as chave,
      case p_por
        when 'pais' then r.pais when 'estado' then r.estado when 'cidade' then r.cidade
        when 'bairro' then r.bairro when 'empresa' then g.empresa when 'setor' then g.setor
        when 'grupo' then coalesce(g.nome, 'Individual (sem grupo)')
      end as nome) k
    where p_por in ('pais','estado','cidade','bairro','empresa','setor','grupo')
      and public._filtra(r, coalesce(p, '{}'::jsonb))
    order by r.id, k.chave
  )
  select chave, coalesce(min(nome), 'Sem informação'), count(*),
    case when count(*) >= 3 then round(avg(x.a),2) end, case when count(*) >= 3 then round(avg(x.f),2) end,
    case when count(*) >= 3 then round(avg(x.e),2) end, case when count(*) >= 3 then round(avg(x.t),2) end,
    case when count(*) >= 3 then round(avg(x.o),2) end, case when count(*) >= 3 then round(avg(x.s),2) end
  from x group by chave order by count(*) desc, 2
$$;

-- Mapa geral, filtros e comparação: só administradores.
create or replace function public.resumo(p jsonb default '{}'::jsonb)
returns json language plpgsql stable security definer set search_path = public as $$
begin
  if not public._eh_admin() then raise exception 'nao_autorizado'; end if;
  return public._resumo(p);
end $$;

create or replace function public.comparar(p jsonb default '{}'::jsonb, p_por text default 'grupo')
returns table (valor text, rotulo text, n bigint, a numeric, f numeric, e numeric, t numeric, o numeric, s numeric)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public._eh_admin() then raise exception 'nao_autorizado'; end if;
  return query select * from public._comparar(p, p_por);
end $$;

-- Mapa de UM grupo: gestor e administrador; participantes só se o gestor liberou.
create or replace function public.resumo_grupo(p_codigo text)
returns json language plpgsql stable security definer set search_path = public as $$
declare c text := lower(trim(coalesce(p_codigo, '')));
begin
  if not exists (select 1 from public.grupos where codigo = c) then raise exception 'grupo_inexistente'; end if;
  if not public._ve_grupo(c) then raise exception 'nao_autorizado'; end if;
  return public._resumo(jsonb_build_object('grupo', c));
end $$;

-- Gestores de instituição: só o administrador cadastra.
create or replace function public.gestores_inst_listar()
returns table (email text, instituicao text, conta boolean)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public._eh_admin() then raise exception 'nao_autorizado'; end if;
  return query select x.email, x.instituicao, public._tem_conta(x.email) from public.gestores_instituicao x order by x.instituicao, x.email;
end $$;

create or replace function public.gestor_inst_definir(p_email text, p_instituicao text, p_ativo boolean)
returns boolean language plpgsql volatile security definer set search_path = public as $$
declare e text := lower(trim(coalesce(p_email, ''))); i text := public._limpa(p_instituicao); ex text;
begin
  if not public._eh_admin() then raise exception 'nao_autorizado'; end if;
  if e !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then raise exception 'email_invalido'; end if;
  if i is null then raise exception 'instituicao_obrigatoria'; end if;
  if p_ativo then
    -- usa a grafia que os grupos já têm
    select g.empresa into ex from public.grupos g where lower(g.empresa) = lower(i) order by g.criado_em limit 1;
    insert into public.gestores_instituicao (email, instituicao) values (e, coalesce(ex, i)) on conflict do nothing;
  else
    delete from public.gestores_instituicao where email = e and lower(instituicao) = lower(i);
  end if;
  return true;
end $$;

-- Mapa da instituição inteira e comparação entre os seus grupos: gestor da instituição e administrador.
create or replace function public.resumo_instituicao(p_instituicao text)
returns json language plpgsql stable security definer set search_path = public as $$
begin
  if not public._gere_inst(p_instituicao) then raise exception 'nao_autorizado'; end if;
  return public._resumo(jsonb_build_object('empresa', btrim(p_instituicao)));
end $$;

create or replace function public.comparar_instituicao(p_instituicao text, p_por text default 'grupo')
returns table (valor text, rotulo text, n bigint, a numeric, f numeric, e numeric, t numeric, o numeric, s numeric)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public._gere_inst(p_instituicao) then raise exception 'nao_autorizado'; end if;
  return query select * from public._comparar(jsonb_build_object('empresa', btrim(p_instituicao)), case when p_por = 'setor' then 'setor' else 'grupo' end);
end $$;

-- Evolução mês a mês (interno), calculada das respostas que ainda estão na base: todas as respostas dadas em cada mês, inclusive as que já foram substituídas,
-- venceram ou são de quem saiu do grupo. Médias só em meses com 3 ou mais respostas.
create or replace function public._evolucao_viva(p jsonb default '{}'::jsonb)
returns table (mes text, n bigint, a numeric, f numeric, e numeric, t numeric, o numeric, s numeric)
language sql stable security definer set search_path = public as $$
  select to_char(date_trunc('month', r.criado_em at time zone 'America/Sao_Paulo'), 'YYYY-MM'), count(*),
    case when count(*) >= 3 then round(avg(public._nota(r.itens, 0)),2) end, case when count(*) >= 3 then round(avg(public._nota(r.itens, 1)),2) end,
    case when count(*) >= 3 then round(avg(public._nota(r.itens, 2)),2) end, case when count(*) >= 3 then round(avg(public._nota(r.itens, 3)),2) end,
    case when count(*) >= 3 then round(avg(public._nota(r.itens, 4)),2) end, case when count(*) >= 3 then round(avg(public._nota(r.itens, 5)),2) end
  from public.respostas r where public._filtra(r, coalesce(p, '{}'::jsonb), true)
  group by 1 order by 1
$$;

-- Médias mensais guardadas quando as respostas do mês completam o prazo de guarda e são apagadas. Sem nada individual.
create table if not exists public.medias (
  escopo  text not null check (escopo in ('grupo', 'empresa', 'geral')),
  valor   text not null,
  mes     text not null check (mes ~ '^\d{4}-\d{2}$'),
  n       bigint not null,
  a numeric, f numeric, e numeric, t numeric, o numeric, s numeric,
  primary key (escopo, valor, mes)
);
comment on table public.medias is 'Médias por mês do grupo, da instituição e gerais, que ficam depois que as respostas são apagadas. Sem notas em meses com menos de 3 respostas.';
alter table public.medias enable row level security;
revoke all on public.medias from anon, authenticated;

-- Apaga as respostas com mais de 365 dias, inclusive as de teste, e guarda só as médias. Roda todo dia (pg_cron).
-- Na primeira vez que um mês chega ao prazo, as médias do mês inteiro são calculadas e não mudam mais.
create or replace function public._apagar_vencidas()
returns void language plpgsql volatile security definer set search_path = public as $$
declare m text;
begin
  for m in
    select distinct to_char(public._dia(r.criado_em), 'YYYY-MM') from public.respostas r
    where public._dia(now()) - public._dia(r.criado_em) > public._dias_guarda()
    except select x.mes from public.medias x where x.escopo = 'geral'
  loop
    insert into public.medias
      select 'geral', '', v.* from public._evolucao_viva('{}'::jsonb) v where v.mes = m
      union all
      select 'grupo', g.codigo, v.* from public.grupos g, lateral public._evolucao_viva(jsonb_build_object('grupo', g.codigo)) v where v.mes = m
      union all
      select 'empresa', i.nome, v.* from (select distinct lower(empresa) as nome from public.grupos where empresa is not null) i,
        lateral public._evolucao_viva(jsonb_build_object('empresa', i.nome)) v where v.mes = m;
  end loop;
  delete from public.respostas r where public._dia(now()) - public._dia(r.criado_em) > public._dias_guarda();
  delete from public.pessoas p where not exists (select 1 from public.respostas r where r.pessoa = p.id);
end $$;

-- Evolução completa: médias guardadas dos meses antigos e, nos outros, as respostas da base.
create or replace function public._evolucao(p jsonb default '{}'::jsonb)
returns table (mes text, n bigint, a numeric, f numeric, e numeric, t numeric, o numeric, s numeric)
language sql stable security definer set search_path = public as $$
  select x.mes, x.n, x.a, x.f, x.e, x.t, x.o, x.s from public.medias x
  where x.escopo = case when p->>'grupo' is not null then 'grupo' when p->>'empresa' is not null then 'empresa' else 'geral' end
    and x.valor = lower(coalesce(p->>'grupo', p->>'empresa', ''))
  union all
  select v.* from public._evolucao_viva(p) v where not exists (select 1 from public.medias x where x.escopo = 'geral' and x.mes = v.mes)
  order by 1
$$;

-- Evolução de um grupo (quem pode ver o mapa do grupo), de uma instituição (gestor dela) ou geral (administrador).
create or replace function public.evolucao(p_escopo text, p_valor text default null)
returns table (mes text, n bigint, a numeric, f numeric, e numeric, t numeric, o numeric, s numeric)
language plpgsql stable security definer set search_path = public as $$
begin
  if p_escopo = 'grupo' then
    if not exists (select 1 from public.grupos where codigo = lower(p_valor)) then raise exception 'grupo_inexistente'; end if;
    if not public._ve_grupo(p_valor) then raise exception 'nao_autorizado'; end if;
    return query select * from public._evolucao(jsonb_build_object('grupo', lower(p_valor)));
    return;
  elsif p_escopo = 'instituicao' then
    if not public._gere_inst(p_valor) then raise exception 'nao_autorizado'; end if;
    return query select * from public._evolucao(jsonb_build_object('empresa', btrim(p_valor)));
    return;
  elsif p_escopo = 'geral' then
    if not public._eh_admin() then raise exception 'nao_autorizado'; end if;
    return query select * from public._evolucao('{}'::jsonb);
    return;
  end if;
  raise exception 'escopo_invalido';
end $$;

-- Dados de um grupo para o relatório (gestor do grupo, da instituição ou administrador).
create or replace function public.grupo_detalhe(p_codigo text)
returns json language plpgsql stable security definer set search_path = public as $$
begin
  if not public._gere_grupo(p_codigo) then raise exception 'nao_autorizado'; end if;
  return (select json_build_object('codigo', codigo, 'nome', nome, 'empresa', empresa, 'setor', setor, 'bairro', bairro,
    'cidade', cidade, 'estado', estado, 'pais', pais, 'previstos', previstos, 'ativo', ativo, 'criado_em', criado_em,
    'n', (select count(*) from public.respostas r where public._filtra(r, jsonb_build_object('grupo', g.codigo))))
    from public.grupos g where codigo = lower(p_codigo));
end $$;

-- Exportação para estatística: uma linha por resposta, com os 30 itens (em branco = null). Só administradores.
-- Sem identificação: não sai o e-mail, o id, o comprovante nem a hora (só a data).
-- situacao: atual (está no mapa; só uma por pessoa), substituida, vencida ou teste (de antes do e-mail).
drop function if exists public.exportar_respostas(jsonb);
create or replace function public.exportar_respostas(p jsonb default '{}'::jsonb)
returns table (data date, grupo text, grupo_nome text, empresa text, setor text, pais text, estado text, cidade text, bairro text,
               tcle text, itens smallint[], a numeric, f numeric, e numeric, t numeric, o numeric, s numeric, situacao text)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public._eh_admin() then raise exception 'nao_autorizado'; end if;
  return query
    select public._dia(r.criado_em), v.codigos, v.nomes, v.empresas, v.setores, r.pais, r.estado, r.cidade, r.bairro,
           r.tcle_versao, r.itens,
           public._nota(r.itens, 0), public._nota(r.itens, 1), public._nota(r.itens, 2), public._nota(r.itens, 3), public._nota(r.itens, 4), public._nota(r.itens, 5),
           public._situacao(r)
    from public.respostas r
    left join lateral (select string_agg(g.codigo, ' | ' order by g.codigo) as codigos, string_agg(g.nome, ' | ' order by g.codigo) as nomes,
                              string_agg(distinct g.empresa, ' | ') as empresas, string_agg(distinct g.setor, ' | ') as setores
                       from public._vinculos(r.id, '{}'::jsonb, true) g) v on true
    where public._filtra(r, coalesce(p, '{}'::jsonb), true)
    order by r.criado_em;
end $$;

-- Contas de login dos gestores, criadas pelo painel (sem passar pelo painel do Supabase).
-- Pode: o administrador, para qualquer gestor; o gestor de instituição, para os gestores de grupo da sua instituição.
create or replace function public._pode_gerir_conta(e text)
returns boolean language sql stable security definer set search_path = public as $$
  select public._eh_admin() or (
    lower(e) <> public._email()
    and not exists (select 1 from public.admins where email = lower(e))
    and not exists (select 1 from public.gestores_instituicao where email = lower(e))
    and exists (select 1 from public.gestores x join public.grupos g on g.codigo = x.grupo
                where x.email = lower(e) and g.empresa is not null and public._gere_inst(g.empresa)))
$$;

create or replace function public.conta_criar(p_email text, p_senha text)
returns boolean language plpgsql volatile security definer set search_path = public as $$
declare e text := lower(trim(coalesce(p_email, ''))); uid uuid := gen_random_uuid();
begin
  if e !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then raise exception 'email_invalido'; end if;
  if not public._pode_gerir_conta(e) then raise exception 'nao_autorizado'; end if;
  if not (exists (select 1 from public.gestores where email = e) or exists (select 1 from public.gestores_instituicao where email = e)
          or exists (select 1 from public.admins where email = e)) then raise exception 'nao_e_gestor'; end if;
  if char_length(coalesce(p_senha, '')) < 8 then raise exception 'senha_curta'; end if;
  if exists (select 1 from auth.users where lower(email) = e) then raise exception 'conta_existe'; end if;
  insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at, confirmation_token, recovery_token, email_change_token_new, email_change)
  values ('00000000-0000-0000-0000-000000000000', uid, 'authenticated', 'authenticated', e,
    extensions.crypt(p_senha, extensions.gen_salt('bf')), now(),
    '{"provider":"email","providers":["email"]}'::jsonb, '{}'::jsonb, now(), now(), '', '', '', '');
  insert into auth.identities (provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
  values (uid::text, uid, jsonb_build_object('sub', uid::text, 'email', e, 'email_verified', true), 'email', now(), now(), now());
  return true;
end $$;

-- Nova senha temporária (para quem esqueceu). A pessoa troca depois, na Área do gestor.
create or replace function public.conta_nova_senha(p_email text, p_senha text)
returns boolean language plpgsql volatile security definer set search_path = public as $$
declare e text := lower(trim(coalesce(p_email, '')));
begin
  if not public._pode_gerir_conta(e) then raise exception 'nao_autorizado'; end if;
  if char_length(coalesce(p_senha, '')) < 8 then raise exception 'senha_curta'; end if;
  update auth.users set encrypted_password = extensions.crypt(p_senha, extensions.gen_salt('bf')),
    email_confirmed_at = coalesce(email_confirmed_at, now()), updated_at = now()
  where lower(email) = e;
  if not found then raise exception 'sem_conta'; end if;
  return true;
end $$;

-- Só as funções públicas abaixo ficam disponíveis para o app.
revoke all on function public._limpa(text, int), public._nota(smallint[], int), public._filtra(public.respostas, jsonb, boolean), public._eh_admin(),
  public._resumo(jsonb), public._comparar(jsonb, text), public._gere_grupo(text), public._ve_grupo(text),
  public._gere_inst(text), public._tem_conta(text), public._slug(text), public._novo_codigo(text), public._evolucao(jsonb), public._evolucao_viva(jsonb), public._apagar_vencidas(), public._dias_guarda(), public._pode_gerir_conta(text),
  public._dias_trava(), public._dias_validade(), public._max_envios(), public._dia(timestamptz), public._vale(public.respostas),
  public._vinculos(uuid, jsonb, boolean), public._email_unico(text), public._resumo_cod(text), public._enfileira(text, text, text, text), public._acorda_envio(), public._lembretes(), public._dias_gestor(), public._max_lembretes(), public._site(),
  public.fila_pegar(int), public.fila_resultado(bigint, text), public._novo_passe(text),
  public._email_do_passe(text), public._situacao(public.respostas), public._participacao(public.respostas), public._por_comprovante(uuid, uuid)
  from public, anon, authenticated;
revoke all on function public.grupo_info(text), public.pedir_codigo(text), public.confirmar_codigo(text, text), public.situacao(text),
  public.enviar_resposta(int[], text, text, text[], text, text, text, text, text), public.definir_lembrete(uuid, uuid, boolean), public.participacao(uuid, uuid),
  public.entrar_grupo(uuid, uuid, text), public.sair_grupo(uuid, uuid, text), public.apagar_tudo(uuid, uuid), public.retirar_resposta(uuid, uuid), public.resumo(jsonb), public.comparar(jsonb, text),
  public.resumo_grupo(text), public.sou_admin(), public.meu_papel(), public.meus_grupos(),
  public.liberar_mapa(text, boolean), public.gestores_listar(), public.gestor_definir(text, text, boolean), public.grupo_criar(text, text, text, text, text, text, text, integer),
  public.grupo_editar(text, text, text, text, text, text, text, integer), public.grupo_ativar(text, boolean),
  public.gestores_inst_listar(), public.gestor_inst_definir(text, text, boolean),
  public.resumo_instituicao(text), public.comparar_instituicao(text, text),
  public.evolucao(text, text), public.grupo_detalhe(text), public.exportar_respostas(jsonb),
  public.conta_criar(text, text), public.conta_nova_senha(text, text) from public;
grant execute on function public.grupo_info(text), public.pedir_codigo(text), public.confirmar_codigo(text, text), public.situacao(text),
  public.enviar_resposta(int[], text, text, text[], text, text, text, text, text), public.definir_lembrete(uuid, uuid, boolean), public.participacao(uuid, uuid),
  public.entrar_grupo(uuid, uuid, text), public.sair_grupo(uuid, uuid, text), public.apagar_tudo(uuid, uuid), public.retirar_resposta(uuid, uuid), public.resumo(jsonb), public.comparar(jsonb, text),
  public.resumo_grupo(text), public.sou_admin(), public.meu_papel(), public.meus_grupos(),
  public.liberar_mapa(text, boolean), public.gestores_listar(), public.gestor_definir(text, text, boolean), public.grupo_criar(text, text, text, text, text, text, text, integer),
  public.grupo_editar(text, text, text, text, text, text, text, integer), public.grupo_ativar(text, boolean),
  public.gestores_inst_listar(), public.gestor_inst_definir(text, text, boolean),
  public.resumo_instituicao(text), public.comparar_instituicao(text, text),
  public.evolucao(text, text), public.grupo_detalhe(text), public.exportar_respostas(jsonb),
  public.conta_criar(text, text), public.conta_nova_senha(text, text) to anon, authenticated;
grant execute on function public.fila_pegar(int), public.fila_resultado(bigint, text) to service_role;
