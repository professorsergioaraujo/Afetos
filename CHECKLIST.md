# Mapa AFETOS: checklist até a versão 1.0

Atualizado em 16/12/2026. **Concluído: 96% · Faltam: 4%**

O que conta como "versão 1.0": o app funcionando sozinho para palestras, empresas e universidades, com gestão pelo painel (sem depender de SQL nem do Claude para o dia a dia), dados protegidos e pronto para a pesquisa de validação.
Fica **fora** da 1.0, como fase seguinte: o produto para municípios (Mapa AFETOS Cidades) e a monetização.

Cada etapa tem um peso no total. A porcentagem de cada etapa é quanto dela já foi feito.

| # | Etapa | Peso | Feito | Conta no total |
|---|---|---|---|---|
| 1 | Fundação técnica | 15% | 100% | 15,0 |
| 2 | Autodiagnóstico e mapa individual | 15% | 100% | 15,0 |
| 3 | Grupos e eventos | 10% | 100% | 10,0 |
| 4 | Marca e identidade | 5% | 100% | 5,0 |
| 5 | Controle de acesso | 10% | 100% | 10,0 |
| 6 | Validação em campo | 10% | 70% | 7,0 |
| 7 | Operação e segurança | 10% | 100% | 10,0 |
| 8 | Autonomia de gestão | 10% | 100% | 10,0 |
| 9 | Análise e pesquisa | 10% | 100% | 10,0 |
| 10 | Governança e ética | 5% | 70% | 3,5 |
| | **Total** | **100%** | | **96%** |

---

## 1. Fundação técnica: 100% ✅
- [x] Site no GitHub Pages com deploy automático
- [x] Domínio afetos.felicidadenaoesorte.com.br com HTTPS
- [x] Banco Supabase com acesso só por funções seguras
- [x] Atualização automática do banco pelo GitHub (migrações)

## 2. Autodiagnóstico e mapa individual: 100% ✅
- [x] 30 afirmações, seis dimensões, mapa de radar
- [x] Termo de consentimento
- [x] Meu mapa: histórico no aparelho, comparação início × hoje, retirada da resposta
- [x] Lembrete de 90 dias no calendário
- [x] Localização obrigatória (país, estado, cidade, bairro)

## 3. Grupos e eventos: 100% ✅
- [x] Entrada no grupo só por link ou QR
- [x] Cartaz do QR para slide e impressão
- [x] Telão ao vivo
- [x] Padrão de grupos (UFS por turma, empresas por setor)

## 4. Marca e identidade: 100% ✅
- [x] Nome Mapa AFETOS e slogan "Felicidade não é sorte. É ciência."
- [x] Símbolo, ícone do celular e versão didática

## 5. Controle de acesso: 100% ✅
- [x] Participante vê só o próprio mapa
- [x] Gestor vê os grupos dele e libera ou fecha o mapa para os participantes
- [x] Administrador vê tudo e cadastra gestores
- [x] Login de administrador criado e confirmado
- [x] Cadastros abertos desligados
- [x] Primeiro uso real do painel (2 gestores cadastrados)
- [x] Conta de login de cada gestor criada pelo próprio painel (botão "Criar conta")

## 6. Validação em campo: 70%
- [x] Grupos criados (Família Feliz, HunteRH, UFS, SEAD, Veraxs)
- [x] Testes em empresas: HunteRH (5 respostas) e Veraxs Comercial (7 respostas); família com 1 resposta
- [x] IV Seminário de Felicidade, UFS (15/12, 19h): sucesso, 34 respostas na turma 2026.2
- [ ] Encontro da Rede de Gestão de Pessoas, SEAD: adiado para janeiro de 2027
- [ ] Envio às turmas anteriores da disciplina Felicidade (UFS 2024.1 a 2026.1): 16/12
- [x] 1º ajuste de campo: dados de grupo estavam abertos a todos → corrigido com o controle de acesso
- [ ] Ajustes a partir do que aparecer nos eventos da UFS e da SEAD

## 7. Operação e segurança: 100% ✅
- [x] Senha do banco guardada só no cofre do GitHub
- [x] **Evitar a pausa do Supabase gratuito**: rotina "Manter o banco ativo" no GitHub, a cada 3 dias (testada: banco e API responderam)
- [x] Backup semanal criptografado (domingos; guardado 90 dias em Actions → Backup semanal; abre com a senha do banco). 1º backup feito em 14/12/2026
- [x] Códigos de grupo difíceis de adivinhar: grupos novos recebem um final aleatório (ex.: ufs-felicidade-turma-2027-1-k7m2p)
- [x] Troca de senha pelo próprio app (Área do gestor → Trocar minha senha)
- [x] Contas de gestor criadas pelo painel, com senha temporária e mensagem pronta para enviar (testado no Supabase real)
- [x] Senha esquecida: "Nova senha" no painel (administrador ou gestor da instituição)
- [ ] Opcional: recuperação automática por e-mail (exige configurar um serviço de envio de e-mail no Supabase)
- [x] felicidadenaoesorte.com.br (com e sem www) redireciona para o app (cPanel, redirecionamento temporário 302; certificado válido até 13/03/2027, renovação automática)

## 8. Autonomia de gestão: 100% ✅
- [x] Criar, editar e desativar grupos pelo painel, sem SQL (com link e QR Code na hora)
- [x] Hierarquia: instituição → curso ou setor → turma ou equipe
- [x] Gestor de uma instituição inteira: vê o mapa da instituição, cria grupos nela e cadastra os gestores desses grupos
- [x] Lista de gestores mostra se a conta de login já foi criada
- [x] Botão "Área do gestor" visível no cabeçalho (vira "Painel" + "Sair" após o login)

## 9. Análise e pesquisa: 100% ✅
- [x] Mapa geral com filtros, comparação e exportação CSV
- [x] Mapa da instituição com comparação entre os seus grupos
- [x] Evolução no tempo (médias mês a mês e variação) por grupo e por instituição
- [x] Taxa de resposta por grupo (informando os participantes previstos)
- [x] Exportação para estatística, com os 30 itens de cada resposta anônima (alfa de Cronbach, análise fatorial)
- [x] Relatório do grupo e da instituição para imprimir ou salvar em PDF

## 10. Governança e ética: 70%
- [x] Termo de consentimento simplificado no app
- [x] Política de privacidade e termos de uso (LGPD) publicados no app, com regras para gestores (revisão por advogado recomendada)
- [x] Fonte hospedada no próprio app: nenhum dado de navegação vai para o Google
- [x] Modelo de termo de parceria com instituições (governanca/modelo-acordo-instituicao.md), para revisão jurídica
- [x] Roteiro para o Comitê de Ética (governanca/roteiro-cep.md)
- [ ] **Sérgio:** submeter o projeto ao CEP da UFS pela Plataforma Brasil
- [x] Minuta do registro de consentimento da pesquisa (RCLE) e tela no app, desligada até a aprovação
- [ ] Registro de consentimento (RCLE) versão 3.0, com os ajustes que o CEP pedir

---

## Estimativa de tempo
- **Etapas 5 a 9 (técnicas):** cerca de 30 a 40 horas de trabalho, em sessões. No seu ritmo, **3 a 4 semanas**.
- **Etapa 10 (ética e jurídico):** depende de prazos externos. A aprovação no CEP costuma levar **1 a 3 meses** e pode correr em paralelo.
- **Versão 1.0 técnica:** meados de janeiro de 2027. **Pronta para publicar pesquisa:** quando o CEP aprovar.
