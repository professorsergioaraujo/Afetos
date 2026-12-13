-- Grupos para os testes antes da palestra de 16/12/2026.
insert into public.grupos (codigo, nome, setor, empresa, cidade, estado, pais) values
  ('familia', 'Família',  null, null,      'Aracaju', 'SE', 'Brasil'),
  ('hunterh', 'HunteRH',  null, 'HunteRH', 'Aracaju', 'SE', 'Brasil')
on conflict (codigo) do nothing;
