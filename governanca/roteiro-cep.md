# Roteiro para o Comitê de Ética em Pesquisa (CEP)

*Versão 1.2 (28/12/2026). Este roteiro organiza o pedido, mas não substitui as orientações do CEP da UFS, que devem ser consultadas antes da submissão.*

## Ponto mais importante: o tempo dos dados

**O CEP não aprova pesquisas de forma retroativa.** Em regra, os dados usados num artigo precisam ser coletados **depois** da aprovação.

As respostas coletadas antes disso (família, HunteRH, Veraxs, turmas da UFS) podem seguir três caminhos:

1. **Estudo-piloto ou teste do aplicativo:** servem para ajustar o instrumento, mas não entram no artigo como resultado. É o caminho mais seguro.
2. **Banco de dados agregado e sem identificação:** a Resolução CNS nº 510/2016 (art. 1º, parágrafo único) dispensa de registro no sistema CEP/Conep algumas pesquisas com bancos de dados cujas informações são agregadas, sem possibilidade de identificar ninguém. Se o desenho usar só médias agregadas, pergunte ao CEP se esse enquadramento cabe.
3. **Análise item a item** (alfa de Cronbach, análise fatorial): usa as respostas individuais, mesmo sem nome nem e-mail. Provavelmente exige aprovação antes da coleta que entrar no artigo.

**Recomendação:** submeter o projeto o quanto antes e, depois da aprovação, abrir grupos novos para a coleta da pesquisa. O painel facilita isso: basta criar grupos com o ano no nome, como "Turma 2027.1".

## Normas que se aplicam

- **Resolução CNS nº 510/2016:** pesquisas em Ciências Humanas e Sociais, com procedimentos de risco mínimo. Provável enquadramento, por se tratar de questionário sobre bem-estar. A participação é sigilosa, e não anônima: o e-mail confirmado identifica cada participante.
- **Resolução CNS nº 466/2012:** norma geral de pesquisa com seres humanos.
- **Ofício Circular nº 2/2021/Conep/SECNS/MS:** orientações para pesquisas em ambiente virtual, como registro do consentimento on-line, cópia do termo ao participante e segurança dos dados.
- **Lei nº 14.874/2024 e Decreto nº 12.651/2025:** lei da pesquisa com seres humanos e seu regulamento. As resoluções do CNS continuam valendo no que não contrariarem as duas normas (art. 39 do decreto).
- **Despacho Inaep nº 8/2026:** o aceite eletrônico precisa ser descrito no protocolo e avaliado pelo CEP.
- **LGPD (Lei nº 13.709/2018):** tratamento de dados para fins de pesquisa.

## Documentos da submissão (Plataforma Brasil)

| Documento | Situação | Observação |
|---|---|---|
| Folha de rosto | A fazer | Gerada na Plataforma Brasil e assinada pelo responsável da instituição proponente (UFS) |
| Projeto detalhado | A fazer | Objetivos, método, amostra, análise (alfa de Cronbach, AFE/AFC), riscos, benefícios, cronograma e orçamento |
| Instrumento | Pronto | As 30 afirmações do Autodiagnóstico AFETOS. Anexar em PDF |
| RCLE (registro de consentimento) | Minuta pronta (`web/termo-pesquisa.js`) | Faltam os dados marcados. Anexar o texto exatamente como aparecerá no app |
| Cartas de anuência | A pedir | Uma por instituição onde houver coleta, como as empresas e os órgãos públicos |
| Orçamento | A fazer | Hospedagem gratuita. Custos do pesquisador |
| Cronograma | A fazer | **A coleta só pode começar depois da aprovação** |
| Currículo Lattes | Pronto | Do pesquisador e da equipe |

## O registro de consentimento (RCLE) no app

O projeto será submetido como pesquisa em Ciências Humanas e Sociais, ao CEP Humanidades da UFS. Por isso, o documento segue a Resolução CNS 510/2016 e o modelo de RCLE da UFS para ambiente virtual. Se o CEP preferir o nome TCLE, basta trocar o título: o conteúdo é o mesmo. O nome não resolve a questão da assinatura, que continua na pergunta ao CEP.

O texto está em `web/termo-pesquisa.js` e a tela já existe, **desligada**. Enquanto isso, o app usa o termo do piloto (versão 2.2), que não autoriza uso em pesquisa.

### Antes de submeter
- [ ] Preencher ou confirmar no texto tudo o que está entre `[PREENCHER: ...]` e `[CONFIRMAR: ...]`. O CAAE e o parecer só existem depois da submissão.
- [ ] Perguntar ao CEP se o aceite por caixa, ligado a um e-mail confirmado com código, à versão, à data e à hora, vale como assinatura.
- [ ] Declarar no projeto o tratamento de dados sensíveis (saúde e espiritualidade), a guarda do e-mail e do nome ou apelido e o limite da amostra: quem não tem e-mail precisa criar um.
- [x] Prazo de guarda no app (decisão de 28/12/2026): cada resposta é apagada 365 dias depois do envio, e ficam só as médias dos grupos. A cópia da pesquisa, sem nome nem e-mail, fica por 5 anos após o fim da pesquisa, qualquer que seja o prazo do app.
- [ ] Descrever no projeto o mecanismo do aceite, conforme o documento de apoio.

### Para ligar, depois da aprovação
0. Confirmar que o app no ar já tem o que o texto descreve: e-mail confirmado, nome ou apelido, renovação a partir de 91 dias, validade de 180 dias, lembretes que a pessoa pode parar, exclusão de todos os dados pelo e-mail e o prazo de guarda. Nos grupos da pesquisa, também as 5 perguntas da Escala de Satisfação com a Vida, as 3 de perfil, as perguntas sobre a importância das seis áreas (sentido, ordem e uma aberta opcional) e "prefiro não responder" no perfil e no bairro. Sem isso, o registro prometeria o que o app não faz.
1. Deixar `web/termo-pesquisa.js` **idêntico** ao texto aprovado, sem nenhum marcador. Com marcador, o app não liga o registro.
2. Pôr em `web/` o PDF aprovado e assinado pelo pesquisador e informar o nome do arquivo em `pesquisa.pdf`, em `web/config.js`.
3. Criar no painel os grupos da pesquisa e pôr os códigos em `pesquisa.grupos`. Com a lista vazia, o registro vale para **todos** os que entrarem no site.
4. Atualizar `web/privacidade.html` (finalidade, base legal, e-mail, prazo de guarda e retirada).
5. Mudar `pesquisa.ativa` para `true` e publicar.
6. Rodar a rotina "Testar envio" e uma participação completa num celular, com retirada da resposta.

### Como funciona
- Cinco partes curtas, cada uma com "Ler mais". O que pesa na decisão fica sempre à vista. No fim, uma única caixa reúne leitura, maioridade e concordância, e nunca vem marcada. Recusar não exige marcar nada.
- "Salvar ou imprimir o registro completo" junta o texto curto e os detalhes. É esse o texto que vai ao CEP.
- As perguntas só aparecem depois do aceite, que vale para uma participação e por 24 horas.
- Uma afirmação em branco por área dá nota proporcional. Com duas ou mais, o app avisa e, se a pessoa não quiser responder, agradece, encerra e não guarda nada. Na exportação, o item sai em branco.
- O banco guarda a versão do registro e a data e a hora do envio. A data e a hora do aceite ficam no comprovante do participante.
- Hoje, a tela ainda usa um código no comprovante para retirar a resposta em outro aparelho. Com o e-mail confirmado, a retirada passa a ser por ele, e o código sai.

## O que o app já oferece para a pesquisa

- Registro da versão do termo aceita em cada resposta.
- Sigilo: hoje, sem nome, e-mail, telefone ou IP no banco. Com o mapa dinâmico, o e-mail e o nome ou apelido ficam separados das respostas. Recortes com menos de 3 respostas não mostram notas.
- Retirada da resposta pelo próprio participante.
- Exportação das respostas individuais com os 30 itens, para análise estatística (só o administrador).
- Backup semanal criptografado.
- Política de privacidade e termos de uso publicados.
