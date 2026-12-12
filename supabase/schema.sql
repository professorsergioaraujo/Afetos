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
                           'bairro', bairro, 'cidade', cidade, 'estado', estado, 'pais', pais)
  from public.grupos where codigo = lower(p_codigo) and ativo
$$;

-- Envia uma resposta. Pelo convite: o local vem do grupo. Sem convite: país, estado, cidade e bairro são obrigatórios.
create or replace function public.enviar_resposta(
  p_itens int[], p_tcle text, p_grupo text default null,
  p_pais text default null, p_estado text default null, p_cidade text default null, p_bairro text default null)
returns json language plpgsql volatile security definer set search_path = public as $$
declare g public.grupos; r public.respostas;
begin
  if p_itens is null or array_length(p_itens, 1) <> 30 or exists (select 1 from unnest(p_itens) v where v is null or v not between 0 and 2) then
    raise exception 'respostas_invalidas';
  end if;
  if public._limpa(p_tcle, 10) is null then raise exception 'termo_nao_aceito'; end if;

  if p_grupo is not null and p_grupo <> '' then
    select * into g from public.grupos where codigo = lower(p_grupo) and ativo;
    if not found then raise exception 'grupo_inexistente'; end if;
    insert into public.respostas (grupo, pais, estado, cidade, bairro, setor, empresa, itens, tcle_versao)
    values (g.codigo, g.pais, g.estado, g.cidade, g.bairro, g.setor, g.empresa, p_itens::smallint[], public._limpa(p_tcle, 10))
    returning * into r;
  else
    if public._limpa(p_pais, 40) is null or public._limpa(p_estado, 40) is null
       or public._limpa(p_cidade) is null or public._limpa(p_bairro) is null then
      raise exception 'local_incompleto';
    end if;
    insert into public.respostas (grupo, pais, estado, cidade, bairro, itens, tcle_versao)
    values (null, public._limpa(p_pais, 40), public._limpa(p_estado, 40), public._limpa(p_cidade), public._limpa(p_bairro),
            p_itens::smallint[], public._limpa(p_tcle, 10))
    returning * into r;
  end if;
  return json_build_object('id', r.id, 'token', r.token_retirada, 'grupo', r.grupo);
end $$;

-- Retira uma resposta da pesquisa (só quem tem o comprovante guardado no próprio celular).
create or replace function public.retirar_resposta(p_id uuid, p_token uuid)
returns boolean language plpgsql volatile security definer set search_path = public as $$
begin
  delete from public.respostas where id = p_id and token_retirada = p_token;
  return found;
end $$;

-- Resumo de um recorte. As notas só aparecem com 3 ou mais respostas.
create or replace function public.resumo(p jsonb default '{}'::jsonb)
returns json language sql stable security definer set search_path = public as $$
  with x as (select * from public.respostas r where public._filtra(r, coalesce(p, '{}'::jsonb)))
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

-- Comparação por nível (pais, estado, cidade, bairro, empresa, setor, grupo). Médias só com 3 ou mais respostas.
create or replace function public.comparar(p jsonb default '{}'::jsonb, p_por text default 'grupo')
returns table (valor text, rotulo text, n bigint, a numeric, f numeric, e numeric, t numeric, o numeric, s numeric)
language sql stable security definer set search_path = public as $$
  with x as (
    select r.*,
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

-- Só as funções acima ficam disponíveis para o app.
revoke all on function public._limpa(text, int), public._filtra(public.respostas, jsonb) from public, anon, authenticated;
revoke all on function public.grupo_info(text), public.enviar_resposta(int[], text, text, text, text, text, text),
  public.retirar_resposta(uuid, uuid), public.resumo(jsonb), public.comparar(jsonb, text) from public;
grant execute on function public.grupo_info(text), public.enviar_resposta(int[], text, text, text, text, text, text),
  public.retirar_resposta(uuid, uuid), public.resumo(jsonb), public.comparar(jsonb, text) to anon, authenticated;
