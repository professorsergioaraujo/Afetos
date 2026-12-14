-- Grupo da equipe Comercial da Veraxs.
insert into public.grupos (codigo, nome, setor, empresa, cidade, estado, pais)
values ('veraxs-comercial', 'Comercial · Veraxs', 'Comercial', 'Veraxs', 'Aracaju', 'SE', 'Brasil')
on conflict (codigo) do nothing;
