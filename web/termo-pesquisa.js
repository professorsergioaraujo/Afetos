// Registro de Consentimento Livre e Esclarecido (RCLE) da pesquisa de validação, para o CEP Humanidades da UFS.
// Base: Resolução CNS 510/2016 e modelo de RCLE da UFS para ambiente virtual.
// Este arquivo é a única fonte do texto: o app mostra exatamente o que está aqui.
// DESLIGADO enquanto "pesquisa.ativa" for false em config.js. Como ligar: governanca/roteiro-cep.md.
// O que está entre [PREENCHER: ...] ou [CONFIRMAR: ...] precisa ser resolvido antes. Enquanto houver um
// desses marcadores, o app se recusa a ligar o registro e segue com o termo do piloto.
// O texto descreve o app com e-mail confirmado, lembretes e renovação (PR do mapa dinâmico): só pode ser ligado com essas funções no ar.
// Em cada bloco, "p" aparece sempre e "mais" abre em "Ler mais". O que pesa na decisão fica em "p".
// Depois da aprovação, qualquer mudança no texto exige emenda ao CEP e uma versão nova em config.js.
window.AFETOS_TERMO = {
  titulo: "Registro de Consentimento Livre e Esclarecido (RCLE) para pesquisa em ambiente virtual",
  tituloCurto: "Registro de consentimento",
  abertura: "Você está sendo convidado(a) para a pesquisa “Felicidade em seis dimensões: estudo do autodiagnóstico AFETOS com adultos no Brasil”. Leia as cinco partes abaixo e decida no fim.",
  itens: [
    { t: "A pesquisa",
      p: "Queremos saber se este questionário mede bem seis áreas da vida ligadas à felicidade. São 30 afirmações, 5 perguntas sobre satisfação com a vida e 3 de perfil. Leva [CONFIRMAR: de 7 a 8 minutos]. O responsável, Prof. Dr. Sérgio Luiz Elias de Araújo, é o autor do método e pode vir a ter ganhos com ele.",
      mais: [
        "O pesquisador é [PREENCHER: vínculo e unidade na UFS]. Equipe: [PREENCHER: nomes, ou “não há outros pesquisadores”]. Financiamento: [PREENCHER: fonte, ou “recursos próprios do pesquisador”].",
        "Você foi convidado(a) porque [CONFIRMAR: tem 18 anos ou mais e mora no Brasil]. As afirmações falam de amigos, família, espiritualidade, trabalho, descanso e saúde.",
        "O benefício direto é ver o seu mapa pessoal no fim. A pesquisa também pode melhorar a forma de medir o bem-estar. Os resultados gerais ficarão disponíveis em [CONFIRMAR: artigo científico e resumo no site do aplicativo, até março de 2028]." ] },
    { t: "Riscos",
      p: "Pensar na própria vida pode causar desconforto, tristeza ou cansaço. Se algo pesar, pare e fale com o pesquisador, ou ligue 188 (CVV, grátis, 24 horas). Nenhum sistema na internet é totalmente seguro, e os seus dados podem vazar. O resultado não é um diagnóstico.",
      mais: [
        "Para proteger você, o e-mail e o nome ficam separados das respostas. Só o pesquisador e a equipe podem ligar uma coisa à outra, e se comprometem a manter sigilo.",
        "O pesquisador oferecerá [PREENCHER: qual assistência e por quem]. Prefira responder em um lugar reservado." ] },
    { t: "Os seus dados",
      p: "A participação é sigilosa, mas não anônima. Guardamos o seu e-mail, um nome ou apelido, se você informar, a sua faixa etária, o gênero, a escolaridade, o lugar onde você mora, os seus grupos e as suas respostas, inclusive sobre saúde e espiritualidade. Gestores não veem quem respondeu, só a média, a menor e a maior nota. Em grupos pequenos, isso pode dar pistas sobre você.",
      mais: [
        "O e-mail é confirmado com um código. Ele serve para contar cada pessoa uma vez só, reconhecer você na volta e enviar lembretes. O nome ou apelido serve para o aplicativo cumprimentar você.",
        "Nas perguntas de perfil, você pode marcar “prefiro não responder”. Do lugar onde você mora, pedimos [CONFIRMAR: só o estado e a cidade, sem o bairro].",
        "Guardamos também o setor e a instituição dos grupos, a data e a hora do envio e a versão deste registro. As notas dos grupos só aparecem com 3 respostas ou mais.",
        "As respostas servem para esta pesquisa e para os mapas dos seus grupos e do lugar onde você mora.",
        "Os dados ficam em um serviço on-line com servidores nos Estados Unidos, que pode registrar o endereço IP dos acessos. As mensagens são enviadas pelo Gmail, do Google, e uma cópia delas fica na conta de envio.",
        "No aplicativo, cada resposta é apagada 365 dias depois do envio, e ficam só as médias dos grupos. O e-mail e o nome são apagados quando não restar nenhuma resposta sua. Para a pesquisa, o pesquisador guarda uma cópia das respostas, sem nome nem e-mail e com senha, e a destrói 5 anos depois do fim da pesquisa." ] },
    { t: "A sua liberdade",
      p: "Participar é voluntário, e recusar não traz nenhum prejuízo. Você pode parar quando quiser e deixar afirmações em branco. Com duas ou mais em branco na mesma área, a participação termina, sem prejuízo, e nenhuma resposta é guardada. Depois de enviar, você pode retirar a resposta ou apagar todos os seus dados.",
      mais: [
        "O mapa só pode ser calculado com um mínimo de respostas: 4 das 5 afirmações de cada área. Com uma em branco, a nota é proporcional às outras quatro. Com duas ou mais, o aplicativo avisa, e você decide se volta para responder ou encerra.",
        "Cada resposta conta no mapa por 180 dias. A partir de 91 dias, você pode responder de novo, se quiser. A resposta nova substitui a anterior no mapa, e a anterior continua guardada, até completar 365 dias, para mostrar a evolução. [CONFIRMAR: Na pesquisa, só entra a primeira resposta enviada depois deste consentimento.]",
        "Você receberá lembretes por e-mail e pode pará-los quando quiser. O gestor do grupo também recebe lembretes para convidar a equipe, sem saber quem respondeu.",
        "Para retirar a resposta mais recente ou apagar todos os dados, use a aba “Meu mapa”, neste aparelho ou em outro, confirmando o seu e-mail. Você também pode pedir ao pesquisador, que confirmará a retirada. As cópias de segurança são apagadas em até 90 dias.",
        "Da cópia da pesquisa, a retirada é possível até [CONFIRMAR: 30 de setembro de 2027]. Depois, ela não terá mais ligação com você." ] },
    { t: "Direitos e contatos",
      p: "Participar não custa nada e não é pago. Se houver dano por causa da pesquisa, você tem direito a assistência gratuita e a buscar indenização. Dúvidas: pesquisador, [PREENCHER: telefone], ou Comitê de Ética, CEP Humanidades da UFS, (79) 3194-7057.",
      mais: [
        "Se você tiver algum gasto por causa da pesquisa, será ressarcido(a). Aceitar este registro não retira nenhum direito seu.",
        "Pesquisador: Prof. Dr. Sérgio Luiz Elias de Araújo, e-mail [CONFIRMAR: e-mail para a pesquisa], endereço [PREENCHER: endereço profissional].",
        "O Comitê de Ética em Pesquisa (CEP) avalia as pesquisas para proteger quem participa. Esta foi aprovada pelo CEP Humanidades da Universidade Federal de Sergipe, Cidade Universitária Prof. José Aloísio de Campos, Avenida Marcelo Deda Chagas, s/n, Rosa Elze, São Cristóvão/SE, CEP 49107-230, e-mail cepchs@academico.ufs.br, segunda a sexta-feira, das 8h às 12h, CAAE [PREENCHER: número], parecer nº [PREENCHER: número e data].",
        "Guarde uma via deste registro: salve, imprima ou fotografe a tela. Para saber mais, leia a Cartilha dos Direitos dos Participantes de Pesquisa, da Conep." ] },
  ],
  aceite: "Li este registro, tenho 18 anos ou mais e concordo em participar da pesquisa e com o uso das minhas respostas, inclusive sobre saúde e espiritualidade.",
  pesquisador: "Declaro que me comprometo a cumprir o que está neste registro. Prof. Dr. Sérgio Luiz Elias de Araújo, pesquisador responsável. [PREENCHER: assinatura eletrônica do pesquisador e data]",
};
