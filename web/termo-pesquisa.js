// Registro de Consentimento Livre e Esclarecido (RCLE) da pesquisa de validação, para o CEP Humanidades da UFS.
// Base: Resolução CNS 510/2016 e modelo de RCLE da UFS para ambiente virtual.
// Este arquivo é a única fonte do texto: o app mostra exatamente o que está aqui.
// DESLIGADO enquanto "pesquisa.ativa" for false em config.js. Como ligar: governanca/roteiro-cep.md.
// O que está entre [PREENCHER: ...] ou [CONFIRMAR: ...] precisa ser resolvido antes. Enquanto houver um
// desses marcadores, o app se recusa a ligar o registro e segue com o termo do piloto.
// Em cada bloco, "p" aparece sempre e "mais" abre em "Ler mais". O que pesa na decisão fica em "p".
// Depois da aprovação, qualquer mudança no texto exige emenda ao CEP e uma versão nova em config.js.
window.AFETOS_TERMO = {
  titulo: "Registro de Consentimento Livre e Esclarecido (RCLE) para pesquisa em ambiente virtual",
  tituloCurto: "Registro de consentimento",
  abertura: "Você está sendo convidado(a) para a pesquisa “[PREENCHER: título do projeto, igual ao da Plataforma Brasil]”. Leia as cinco partes abaixo e decida no fim.",
  itens: [
    { t: "A pesquisa",
      p: "Queremos saber se este questionário mede bem seis áreas da vida ligadas à felicidade. São 30 afirmações e leva cerca de 5 minutos. O responsável, Prof. Dr. Sérgio Luiz Elias de Araújo, é o autor do método e pode vir a ter ganhos com ele.",
      mais: [
        "O pesquisador é [PREENCHER: vínculo e unidade na UFS]. Equipe: [PREENCHER: nomes, ou “não há outros pesquisadores”]. Financiamento: [PREENCHER: fonte, ou “recursos próprios do pesquisador”].",
        "Você foi convidado(a) porque [PREENCHER: quem pode participar e por quê]. As afirmações falam de amigos, família, espiritualidade, trabalho, descanso e saúde.",
        "O benefício direto é ver o seu mapa pessoal no fim. A pesquisa também pode melhorar a forma de medir o bem-estar. Os resultados gerais ficarão disponíveis em [PREENCHER: onde e quando]." ] },
    { t: "Riscos",
      p: "Pensar na própria vida pode causar desconforto, tristeza ou cansaço. Se algo pesar, pare e fale com o pesquisador, ou ligue 188 (CVV, grátis, 24 horas). O resultado não é um diagnóstico.",
      mais: [
        "O pesquisador oferecerá [PREENCHER: qual assistência e por quem]. Prefira responder em um lugar reservado." ] },
    { t: "Os seus dados",
      p: "Não pedimos o seu nome. Guardamos as suas respostas, o lugar onde você mora e o seu grupo. Em grupos pequenos, isso pode dar pistas sobre você, e nenhum sistema na internet é totalmente seguro. Gestores veem só médias.",
      mais: [
        "Guardamos também o setor e a instituição do grupo, a data e a hora do envio e a versão deste registro. Só o pesquisador e a equipe veem respostas individuais. As médias aparecem com 3 respostas ou mais.",
        "As respostas servem para esta pesquisa e para as médias do seu grupo e do lugar onde você mora.",
        "Os dados ficam em um serviço on-line com servidores nos Estados Unidos, que pode registrar o endereço IP dos acessos, sem ligação com as respostas. No fim da coleta, vão para equipamento do pesquisador, com senha, e são apagados do serviço. São destruídos 5 anos depois do fim da pesquisa." ] },
    { t: "A sua liberdade",
      p: "Participar é voluntário, e recusar não traz nenhum prejuízo. Você pode parar quando quiser e deixar afirmações em branco. Com duas ou mais em branco na mesma área, não dá para calcular o mapa: a participação termina, sem prejuízo, e nada é guardado. Depois de enviar, você pode retirar a resposta.",
      mais: [
        "O mapa só pode ser calculado com um mínimo de respostas: 4 das 5 afirmações de cada área. Com uma em branco, a nota é proporcional às outras quatro. Com duas ou mais, o aplicativo avisa, e você decide se volta para responder ou encerra.",
        "Para retirar a resposta, use a aba “Meu mapa” neste aparelho. Em outro, use o código do comprovante, ou envie o código por e-mail ao pesquisador, que confirmará a retirada. As cópias de segurança são apagadas em até 90 dias.",
        "Guarde o comprovante: como não sabemos quem você é, sem o código não encontramos a sua resposta. A retirada é possível até [PREENCHER: data em que o banco será fechado para análise]." ] },
    { t: "Direitos e contatos",
      p: "Participar não custa nada e não é pago. Se houver dano por causa da pesquisa, você tem direito a assistência gratuita e a buscar indenização. Dúvidas: pesquisador, [PREENCHER: telefone], ou Comitê de Ética, CEP Humanidades da UFS, (79) 3194-7057.",
      mais: [
        "Se você tiver algum gasto por causa da pesquisa, será ressarcido(a). Aceitar este registro não retira nenhum direito seu.",
        "Pesquisador: Prof. Dr. Sérgio Luiz Elias de Araújo, e-mail [CONFIRMAR: e-mail para a pesquisa], endereço [PREENCHER: endereço profissional].",
        "O Comitê de Ética em Pesquisa (CEP) avalia as pesquisas para proteger quem participa. Esta foi aprovada pelo CEP Humanidades da Universidade Federal de Sergipe, Cidade Universitária Prof. José Aloísio de Campos, Avenida Marcelo Deda Chagas, s/n, Rosa Elze, São Cristóvão/SE, CEP 49107-230, e-mail cepchs@academico.ufs.br, segunda a sexta-feira, das 8h às 12h, CAAE [PREENCHER: número], parecer nº [PREENCHER: número e data].",
        "Guarde uma via deste registro: salve, imprima ou fotografe a tela. Para saber mais, leia a Cartilha dos Direitos dos Participantes de Pesquisa, da Conep." ] },
  ],
  aceite: "Li este registro, tenho 18 anos ou mais e concordo em participar da pesquisa.",
  pesquisador: "Declaro que me comprometo a cumprir o que está neste registro. Prof. Dr. Sérgio Luiz Elias de Araújo, pesquisador responsável. [PREENCHER: assinatura eletrônica do pesquisador e data]",
};
