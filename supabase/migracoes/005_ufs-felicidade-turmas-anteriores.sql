-- Turmas anteriores da disciplina Felicidade, UFS (padrão UFS: empresa 'UFS', setor = disciplina).
insert into public.grupos (codigo, nome, setor, empresa, cidade, estado, pais) values
  ('ufs-felicidade-2024-1', 'Felicidade 2024.1 · UFS', 'Disciplina Felicidade', 'UFS', 'São Cristóvão', 'SE', 'Brasil'),
  ('ufs-felicidade-2024-2', 'Felicidade 2024.2 · UFS', 'Disciplina Felicidade', 'UFS', 'São Cristóvão', 'SE', 'Brasil'),
  ('ufs-felicidade-2025-1', 'Felicidade 2025.1 · UFS', 'Disciplina Felicidade', 'UFS', 'São Cristóvão', 'SE', 'Brasil'),
  ('ufs-felicidade-2025-2', 'Felicidade 2025.2 · UFS', 'Disciplina Felicidade', 'UFS', 'São Cristóvão', 'SE', 'Brasil'),
  ('ufs-felicidade-2026-1', 'Felicidade 2026.1 · UFS', 'Disciplina Felicidade', 'UFS', 'São Cristóvão', 'SE', 'Brasil')
on conflict (codigo) do nothing;
