# AFETOS: aplicativo da pesquisa

Aplicativo do Autodiagnóstico AFETOS: as pessoas respondem sem criar conta, veem a própria roda e
alimentam o mapa da felicidade por grupo, bairro, cidade, estado e país.

## Estrutura

| Pasta ou arquivo | O que é |
|---|---|
| `web/index.html` | O aplicativo (questionário, com a ordem misturada das 30 afirmações na constante `ORDEM`, minha roda, mapa geral, QR Code e telão) |
| `web/relatorio.js` | Relatório individual: os textos (30 planos, atenção, parabéns, conselhos, perguntas de desempate) e a regra de escolha |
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

## 2. Criar e organizar grupos (pelo painel, sem SQL)

Entre pela **Área do gestor** (canto superior direito) e abra o **Painel**.

- **+ Novo grupo**: informe a instituição ou empresa, o curso ou setor (opcional), o nome da turma, equipe ou evento, e a cidade e o estado. O código é gerado sozinho, com um final aleatório (ex.: `ufs-felicidade-turma-2027-1-k7m2p`). O link e o QR Code aparecem na hora.
- **Editar**: muda nome, setor e local. O código, o link e o QR Code nunca mudam.
- **Desativar**: o link deixa de aceitar respostas; as respostas já dadas ficam guardadas. Dá para reativar.
- **Hierarquia**: o painel agrupa por instituição → curso ou setor → turma ou equipe.

### Quem vê o quê

| Papel | Vê | Pode |
|---|---|---|
| Participante | Só o próprio mapa (e o do grupo, se o gestor liberar) | Responder |
| Gestor de grupo | Os grupos em que foi cadastrado | Liberar o mapa, abrir o telão, editar o grupo |
| Gestor de instituição | Todos os grupos da instituição e o mapa da instituição | Criar e desativar grupos, cadastrar gestores dos grupos |
| Administrador | Tudo, inclusive o mapa geral | Cadastrar gestores de instituição |

Contas de login, sem passar pelo Supabase:

1. Cadastre o gestor no painel (e-mail + grupo, ou e-mail + instituição).
2. Na lista, clique em **Criar conta**. O app gera uma senha temporária e um botão **Copiar mensagem para enviar** (endereço, e-mail e senha, pronta para o WhatsApp).
3. No primeiro acesso, o gestor troca a senha em **Área do gestor → Trocar minha senha**.

Esqueceu a senha? Use **Nova senha** na lista: a senha antiga deixa de funcionar e o app gera outra temporária. O administrador cuida de todos; o gestor de instituição cuida dos gestores de grupo da sua instituição.

A rotina **Testar contas de gestor** (GitHub → Actions) cria uma conta de teste, entra com ela, troca a senha e apaga tudo, para conferir que o caminho continua funcionando.

### Manter o banco ativo

O Supabase gratuito pausa depois de 7 dias sem uso. A rotina **Manter o banco ativo** (GitHub → Actions) consulta o banco a cada 3 dias. O GitHub desliga rotinas agendadas depois de 60 dias sem nenhuma alteração no repositório: se isso acontecer, abra Actions → Manter o banco ativo → *Enable workflow*.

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

- O e-mail confirmado fica numa tabela à parte (`pessoas`), ligada às respostas por um código interno. As respostas são sigilosas, não anônimas. O painel e as exportações nunca mostram o e-mail. Nome, telefone e IP não são guardados.
- Ninguém lê a tabela de respostas pela internet: o app só acessa funções que devolvem médias.
- Recortes com menos de 3 respostas não mostram notas.
- Cada pessoa pode sair de um grupo, retirar a resposta ou apagar o e-mail e tudo o que respondeu, pela aba "Meu mapa" ou, em outro aparelho, confirmando o e-mail.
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

## Mapa dinâmico

- O mapa atual usa só a resposta mais recente de cada pessoa, por até 180 dias. A nova resposta é aceita a partir de 91 dias e substitui a anterior. O gestor recebe um lembrete a cada 150 dias, e a pessoa, quando já pode renovar. Os prazos ficam em `_dias_trava`, `_dias_validade` e `_dias_gestor`, em `supabase/schema.sql`, e nos textos do app.
- As respostas substituídas ou vencidas aparecem só na evolução no tempo. As de antes do e-mail ficam na base como `teste`, também fora do mapa atual.
- Depois de 365 dias, a resposta é apagada, e ficam só as médias mensais (tabela `medias`). O e-mail e o nome saem quando não resta nenhuma resposta da pessoa. As respostas de teste seguem a mesma regra. Isso depende do `pg_cron` ativo. O prazo está em `_dias_guarda`.
- Para conferir as regras num banco local: `scripts/testar-mapa-dinamico.sql`.

### Ligar o envio pelo Gmail

1. Crie um Gmail só para o aplicativo, ative a verificação em duas etapas e gere uma senha de app. Trocar a senha da conta cancela a senha de app.
2. No Supabase, em Edge Functions > Secrets, guarde `GMAIL_USUARIO` e `GMAIL_SENHA_APP`. Nunca os coloque neste repositório.
3. Publique a função `supabase/functions/enviar-fila`, com a verificação de JWT desligada (nome da função: `enviar-fila`), e ative `pg_net` e `pg_cron` em Database > Extensions.

O Gmail comum envia 500 e-mails por dia. O app para em 450, dos quais até 150 lembretes (`_max_envios` e `_max_lembretes`).
