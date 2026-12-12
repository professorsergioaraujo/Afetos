-- Grupo da palestra de 16/12/2026 e um grupo só para testes.
insert into public.grupos (codigo, nome, setor, empresa, cidade, estado, pais) values
  ('sead-gp', 'Encontro da Rede de Gestão de Pessoas', 'Gestão de Pessoas', 'Governo de Sergipe – SEAD', 'Aracaju', 'SE', 'Brasil'),
  ('teste',   'Grupo de teste',                        'Testes',            'AFETOS',                    'Aracaju', 'SE', 'Brasil')
on conflict (codigo) do nothing;
