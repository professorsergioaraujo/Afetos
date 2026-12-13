# AFETOS: aplicativo da pesquisa

Aplicativo do Autodiagnóstico AFETOS: as pessoas respondem sem criar conta, veem a própria roda e
alimentam o mapa da felicidade por grupo, bairro, cidade, estado e país.

## Estrutura

| Pasta ou arquivo | O que é |
|---|---|
| `web/index.html` | O aplicativo (questionário, minha roda, mapa geral, QR Code e telão) |
| `web/config.js` | Endereço e chave pública do Supabase, responsável e contato da pesquisa |
| `web/brasil.json` | Estados e municípios do Brasil (base do IBGE) |
| `web/qrcode.js` | Gerador de QR Code (licença MIT, Kazuhiko Arase) |
| `supabase/schema.sql` | Banco de dados: tabelas, regras de segurança e funções |

## Endereços do app

| Endereço | Para quê |
|---|---|
| `https://afetos.felicidadenaoesorte.com.br/` | Resposta sem convite (a pessoa informa país, estado, cidade e bairro) |
| `.../?g=CODIGO` | Convite de um grupo (é o endereço do QR Code) |
| `.../?qr=CODIGO` | Cartaz com o QR Code do grupo, para baixar em PNG |
| `.../?telao=CODIGO` | Telão do grupo para o projetor (atualiza a cada 5 segundos) |
| `.../?telao=geral` | Telão com todas as respostas |

## 1. Banco de dados (Supabase)

1. Em supabase.com, crie o projeto `afetos` na região **South America (São Paulo)**.
2. Abra **SQL Editor > New query**, cole todo o conteúdo de `supabase/schema.sql` e clique em **Run**.
3. Em **Project Settings > API**, copie a **Project URL** e a chave **anon public** para `web/config.js`.
   Nunca coloque no app nem envie a ninguém a chave **service_role** nem a senha do banco.

## 2. Criar um grupo

No Supabase, abra **Table Editor > grupos > Insert row** e preencha:

| Campo | Exemplo | Regra |
|---|---|---|
| `codigo` | `palestra-recife-dez26` | Só letras minúsculas sem acento, números e hífen (3 a 40) |
| `nome` | `Palestra Felicidade Não É Sorte` | Aparece para os participantes |
| `bairro`, `cidade`, `estado`, `pais` | `Boa Viagem`, `Recife`, `PE`, `Brasil` | Cidade, estado e país são obrigatórios. Use a sigla do estado |
| `setor`, `empresa` | opcionais | |

Para encerrar um grupo, mude `ativo` para `false`: o link deixa de aceitar respostas e os dados continuam no mapa.

Ou pelo SQL Editor:

```sql
insert into grupos (codigo, nome, bairro, cidade, estado, pais)
values ('palestra-recife-dez26', 'Palestra Felicidade Não É Sorte', 'Boa Viagem', 'Recife', 'PE', 'Brasil');
```

Depois, abra `https://afetos.felicidadenaoesorte.com.br/?qr=palestra-recife-dez26` para baixar o cartaz.

## 3. Publicação (GitHub Pages)

1. No GitHub, abra o repositório `afetos` > **Settings > Pages**.
2. Em **Build and deployment**, escolha **GitHub Actions**. O fluxo em `.github/workflows/pages.yml` publica a pasta `web`.
3. Em **Custom domain**, escreva `afetos.felicidadenaoesorte.com.br`, salve e, quando aparecer, marque **Enforce HTTPS**.

## 4. Domínio (HostMídia)

No cPanel da HostMídia, abra **Zone Editor** do domínio `felicidadenaoesorte.com.br` e adicione:

| Tipo | Nome | Valor |
|---|---|---|
| CNAME | `afetos` | `SEU-USUARIO.github.io` |

A mudança pode levar de minutos a algumas horas para valer.

## Privacidade

- O banco não guarda nome, e-mail, telefone nem IP junto com as respostas.
- Ninguém lê a tabela de respostas pela internet: o app só acessa funções que devolvem médias.
- Recortes com menos de 3 respostas não mostram notas.
- Cada pessoa pode retirar a própria resposta pela aba "Minha roda", no mesmo aparelho em que respondeu.
- Para ver as respostas completas (por exemplo, para a validação estatística), use o Table Editor do Supabase com a sua conta.

## Padrão de grupos da UFS

Para juntar todas as turmas da UFS no mapa, cada turma é um grupo com os mesmos campos fixos:

| Campo | Valor | Exemplo |
|---|---|---|
| codigo | `ufs-<disciplina>-<ano>-<período>`, com `-t1`, `-t2` se houver mais de uma turma no período | `ufs-felicidade-2026-2` |
| nome | `<Disciplina> <ano>.<período> · UFS` | `Felicidade 2026.2 · UFS` |
| empresa | sempre `UFS` (é o que junta as turmas) | `UFS` |
| setor | `Disciplina <nome da disciplina>` | `Disciplina Felicidade` |
| cidade / estado | `São Cristóvão` / `SE` (só pré-preenche; cada aluno informa onde mora) | |

No Mapa geral: filtro **Empresa = UFS** mostra todas as turmas juntas; comparar **por grupo** mostra cada turma; filtro **Setor** separa por disciplina.
