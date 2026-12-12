-- Atualização de 12/12/2026: o local passa a ser sempre onde a pessoa mora, mesmo com convite.
-- E cria o grupo da palestra de 16/12. Pode rodar mais de uma vez sem problema.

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

insert into public.grupos (codigo, nome, setor, empresa, cidade, estado, pais)
values ('sead-gp', 'Encontro da Rede de Gestão de Pessoas', 'Gestão de Pessoas', 'Governo de Sergipe – SEAD', 'Aracaju', 'SE', 'Brasil')
on conflict (codigo) do nothing;
