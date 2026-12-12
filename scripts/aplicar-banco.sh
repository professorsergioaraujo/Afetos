#!/usr/bin/env bash
# Aplica o banco do AFETOS: primeiro o schema.sql (que pode rodar quantas vezes for preciso),
# depois cada arquivo de supabase/migracoes/ que ainda não foi aplicado, em ordem alfabética.
# Uso: SUPABASE_DB_URL="postgresql://..." scripts/aplicar-banco.sh
set -euo pipefail
: "${SUPABASE_DB_URL:?Defina SUPABASE_DB_URL}"
cd "$(dirname "$0")/.."
PSQL=(psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -q -X)

"${PSQL[@]}" <<'SQL'
create table if not exists public._migracoes (arquivo text primary key, aplicado_em timestamptz not null default now());
alter table public._migracoes enable row level security;
revoke all on public._migracoes from anon, authenticated;
SQL

echo "Aplicando supabase/schema.sql"
"${PSQL[@]}" -1 -f supabase/schema.sql

for f in supabase/migracoes/*.sql; do
  [ -e "$f" ] || continue
  nome=$(basename "$f")
  feito=$("${PSQL[@]}" -tA -c "select 1 from public._migracoes where arquivo = '$nome'")
  if [ "$feito" = "1" ]; then echo "Já aplicada: $nome"; continue; fi
  echo "Aplicando: $nome"
  "${PSQL[@]}" -1 -f "$f" -c "insert into public._migracoes (arquivo) values ('$nome')"
done
echo "Banco atualizado."
