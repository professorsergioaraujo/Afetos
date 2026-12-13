-- Turma da disciplina Felicidade, UFS, período 2026.2.
-- Padrão UFS: empresa sempre 'UFS' (junta todas as turmas), setor = disciplina,
-- código ufs-<disciplina>-<ano>-<período>[-<turma>].
insert into public.grupos (codigo, nome, setor, empresa, cidade, estado, pais)
values ('ufs-felicidade-2026-2', 'Felicidade 2026.2 · UFS', 'Disciplina Felicidade', 'UFS', 'São Cristóvão', 'SE', 'Brasil')
on conflict (codigo) do nothing;
