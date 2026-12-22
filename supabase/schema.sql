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
comment on table public.respostas is 'Respostas anônimas: notas das 30 afirmações, local e versão do termo aceito. Sem nome, e-mail ou IP.';
create index if not exists respostas_grupo_idx on public.respostas (grupo);
create index if not exists respostas_local_idx on public.respostas (lower(estado), lower(cidade));

-- Ninguém acessa as tabelas diretamente pela internet: só pelas funções abaixo.
alter table public.grupos    enable row level security;
alter table public.respostas enable row level security;
revoke all on public.grupos, public.respostas from anon, authenticated;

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

create or replace function public._filtra(r public.respostas, p jsonb)
returns boolean language sql stable as $$
  select (p->>'pais'    is null or lower(r.pais)    = lower(p->>'pais'))
     and (p->>'estado'  is null or lower(r.estado)  = lower(p->>'estado'))
     and (p->>'cidade'  is null or lower(r.cidade)  = lower(p->>'cidade'))
     and (p->>'bairro'  is null or lower(coalesce(r.bairro, ''))  = lower(p->>'bairro'))
     and (p->>'empresa' is null or lower(coalesce(r.empresa, '')) = lower(p->>'empresa'))
     and (p->>'setor'   is null or lower(coalesce(r.setor, ''))   = lower(p->>'setor'))
     and (p->>'grupo'   is null or coalesce(r.grupo, 'individual') = p->>'grupo')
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

-- Envia uma resposta. Pelo convite: o local vem do grupo. Sem convite: país, estado, cidade e bairro são obrigatórios.
create or replace function public.enviar_resposta(
  p_itens int[], p_tcle text, p_grupo text default null,
  p_pais text default null, p_estado text default null, p_cidade text default null, p_bairro text default null)
returns json language plpgsql volatile security definer set search_path = public as $$
declare g public.grupos; r public.respostas;
begin
  if p_itens is null or array_length(p_itens, 1) is distinct from 30 or exists (select 1 from unnest(p_itens) v where v not between 0 and 2) then
    raise exception 'respostas_invalidas';
  end if;
  -- Item em branco (null) é permitido: no máximo 1 em cada dimensão.
  if exists (select 1 from generate_series(0, 5) d where public._nota(p_itens::smallint[], d) is null) then
    raise exception 'respostas_insuficientes';
  end if;
  if public._limpa(p_tcle, 10) is null then raise exception 'termo_nao_aceito'; end if;

  -- O local é sempre onde a pessoa MORA (com ou sem convite). O grupo só acrescenta grupo, setor e empresa.
  if public._limpa(p_pais, 40) is null or public._limpa(p_estado, 40) is null
     or public._limpa(p_cidade) is null or public._limpa(p_bairro) is null then
    raise exception 'local_incompleto';
  end if;
  if p_grupo is not null and p_grupo <> '' then
    select * into g from public.grupos where codigo = lower(p_grupo) and ativo;
    if not found then raise exception 'grupo_inexistente'; end if;
  end if;
  insert into public.respostas (grupo, pais, estado, cidade, bairro, setor, empresa, itens, tcle_versao)
  values (g.codigo, public._limpa(p_pais, 40), public._limpa(p_estado, 40), public._limpa(p_cidade), public._limpa(p_bairro),
          g.setor, g.empresa, p_itens::smallint[], public._limpa(p_tcle, 10))
  returning * into r;
  return json_build_object('id', r.id, 'token', r.token_retirada, 'grupo', r.grupo);
end $$;

-- Retira uma resposta da pesquisa (só quem tem o comprovante guardado no próprio celular).
create or replace function public.retirar_resposta(p_id uuid, p_token uuid)
returns boolean language plpgsql volatile security definer set search_path = public as $$
begin
  delete from public.respostas where id = p_id and token_retirada = p_token;
  return found;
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
           (select count(*) from public.respostas r where r.grupo = g.codigo),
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
    select r.grupo, r.criado_em, public._nota(r.itens, 0) as a, public._nota(r.itens, 1) as f, public._nota(r.itens, 2) as e, public._nota(r.itens, 3) as t, public._nota(r.itens, 4) as o, public._nota(r.itens, 5) as s
    from public.respostas r where public._filtra(r, coalesce(p, '{}'::jsonb)))
  select case when count(*) < 3 then json_build_object('n', count(*))
  else json_build_object(
    'n', count(*),
    'grupos', count(distinct coalesce(grupo, 'individual')),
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
  with x as (
    select public._nota(r.itens, 0) as a, public._nota(r.itens, 1) as f, public._nota(r.itens, 2) as e, public._nota(r.itens, 3) as t, public._nota(r.itens, 4) as o, public._nota(r.itens, 5) as s,
      case p_por
        when 'pais' then lower(r.pais) when 'estado' then lower(r.estado) when 'cidade' then lower(r.cidade)
        when 'bairro' then lower(coalesce(r.bairro, '')) when 'empresa' then lower(coalesce(r.empresa, ''))
        when 'setor' then lower(coalesce(r.setor, '')) when 'grupo' then coalesce(r.grupo, 'individual')
      end as chave,
      case p_por
        when 'pais' then r.pais when 'estado' then r.estado when 'cidade' then r.cidade
        when 'bairro' then r.bairro when 'empresa' then r.empresa when 'setor' then r.setor
        when 'grupo' then coalesce((select g.nome from public.grupos g where g.codigo = r.grupo), 'Individual (sem grupo)')
      end as nome
    from public.respostas r
    where p_por in ('pais','estado','cidade','bairro','empresa','setor','grupo')
      and public._filtra(r, coalesce(p, '{}'::jsonb))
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

-- Evolução mês a mês (interno). Médias só em meses com 3 ou mais respostas.
create or replace function public._evolucao(p jsonb default '{}'::jsonb)
returns table (mes text, n bigint, a numeric, f numeric, e numeric, t numeric, o numeric, s numeric)
language sql stable security definer set search_path = public as $$
  select to_char(date_trunc('month', r.criado_em at time zone 'America/Sao_Paulo'), 'YYYY-MM'), count(*),
    case when count(*) >= 3 then round(avg(public._nota(r.itens, 0)),2) end, case when count(*) >= 3 then round(avg(public._nota(r.itens, 1)),2) end,
    case when count(*) >= 3 then round(avg(public._nota(r.itens, 2)),2) end, case when count(*) >= 3 then round(avg(public._nota(r.itens, 3)),2) end,
    case when count(*) >= 3 then round(avg(public._nota(r.itens, 4)),2) end, case when count(*) >= 3 then round(avg(public._nota(r.itens, 5)),2) end
  from public.respostas r where public._filtra(r, coalesce(p, '{}'::jsonb))
  group by 1 order by 1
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
    'n', (select count(*) from public.respostas r where r.grupo = g.codigo))
    from public.grupos g where codigo = lower(p_codigo));
end $$;

-- Exportação para estatística: uma linha por resposta, com os 30 itens (em branco = null). Só administradores.
-- Sem identificação: não sai o id, nem o comprovante, nem a hora (só a data).
drop function if exists public.exportar_respostas(jsonb);
create or replace function public.exportar_respostas(p jsonb default '{}'::jsonb)
returns table (data date, grupo text, grupo_nome text, empresa text, setor text, pais text, estado text, cidade text, bairro text,
               tcle text, itens smallint[], a numeric, f numeric, e numeric, t numeric, o numeric, s numeric)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public._eh_admin() then raise exception 'nao_autorizado'; end if;
  return query
    select (r.criado_em at time zone 'America/Sao_Paulo')::date, r.grupo, g.nome, r.empresa, r.setor, r.pais, r.estado, r.cidade, r.bairro,
           r.tcle_versao, r.itens,
           public._nota(r.itens, 0), public._nota(r.itens, 1), public._nota(r.itens, 2), public._nota(r.itens, 3), public._nota(r.itens, 4), public._nota(r.itens, 5)
    from public.respostas r left join public.grupos g on g.codigo = r.grupo
    where public._filtra(r, coalesce(p, '{}'::jsonb))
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
revoke all on function public._limpa(text, int), public._nota(smallint[], int), public._filtra(public.respostas, jsonb), public._eh_admin(),
  public._resumo(jsonb), public._comparar(jsonb, text), public._gere_grupo(text), public._ve_grupo(text),
  public._gere_inst(text), public._tem_conta(text), public._slug(text), public._novo_codigo(text), public._evolucao(jsonb), public._pode_gerir_conta(text)
  from public, anon, authenticated;
revoke all on function public.grupo_info(text), public.enviar_resposta(int[], text, text, text, text, text, text),
  public.retirar_resposta(uuid, uuid), public.resumo(jsonb), public.comparar(jsonb, text),
  public.resumo_grupo(text), public.sou_admin(), public.meu_papel(), public.meus_grupos(),
  public.liberar_mapa(text, boolean), public.gestores_listar(), public.gestor_definir(text, text, boolean), public.grupo_criar(text, text, text, text, text, text, text, integer),
  public.grupo_editar(text, text, text, text, text, text, text, integer), public.grupo_ativar(text, boolean),
  public.gestores_inst_listar(), public.gestor_inst_definir(text, text, boolean),
  public.resumo_instituicao(text), public.comparar_instituicao(text, text),
  public.evolucao(text, text), public.grupo_detalhe(text), public.exportar_respostas(jsonb),
  public.conta_criar(text, text), public.conta_nova_senha(text, text) from public;
grant execute on function public.grupo_info(text), public.enviar_resposta(int[], text, text, text, text, text, text),
  public.retirar_resposta(uuid, uuid), public.resumo(jsonb), public.comparar(jsonb, text),
  public.resumo_grupo(text), public.sou_admin(), public.meu_papel(), public.meus_grupos(),
  public.liberar_mapa(text, boolean), public.gestores_listar(), public.gestor_definir(text, text, boolean), public.grupo_criar(text, text, text, text, text, text, text, integer),
  public.grupo_editar(text, text, text, text, text, text, text, integer), public.grupo_ativar(text, boolean),
  public.gestores_inst_listar(), public.gestor_inst_definir(text, text, boolean),
  public.resumo_instituicao(text), public.comparar_instituicao(text, text),
  public.evolucao(text, text), public.grupo_detalhe(text), public.exportar_respostas(jsonb),
  public.conta_criar(text, text), public.conta_nova_senha(text, text) to anon, authenticated;
