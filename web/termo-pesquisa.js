// Termo de Consentimento Livre e Esclarecido (TCLE) da pesquisa de validação, para o CEP.
// Este arquivo é a única fonte do texto: o app mostra exatamente o que está aqui.
// DESLIGADO enquanto "pesquisa.ativa" for false em config.js. Como ligar: governanca/roteiro-cep.md.
// O que está entre [PREENCHER: ...] ou [CONFIRMAR: ...] precisa ser resolvido antes. Enquanto houver um
// desses marcadores, o app se recusa a ligar o termo e segue com o termo do piloto.
// Depois da aprovação, qualquer mudança no texto exige emenda ao CEP e uma versão nova em config.js.
window.AFETOS_TERMO = {
  titulo: "Termo de Consentimento Livre e Esclarecido (TCLE) para pesquisa em ambiente virtual",
  abertura: [
    "Você está sendo convidado(a) a participar da pesquisa “[PREENCHER: título do projeto, igual ao da Plataforma Brasil]”. Este termo explica a pesquisa e os seus direitos. Leia com calma e marque cada item depois de ler.",
    "Marcar um item significa apenas que você o leu. A decisão de participar fica para o final. Se tiver dúvidas, fale com o pesquisador ou com o Comitê de Ética antes de decidir: os contatos estão no item 9.",
  ],
  itens: [
    { t: "A pesquisa e quem a realiza", p: [
      "O objetivo é verificar se o Autodiagnóstico AFETOS, um questionário sobre seis áreas da vida ligadas à felicidade, mede bem o que pretende medir. Isso é necessário para saber se ele pode ser usado com confiança.",
      "O pesquisador responsável é Sérgio Luiz Elias de Araújo, [PREENCHER: vínculo e unidade na UFS]. Equipe: [PREENCHER: nomes, ou “não há outros pesquisadores”]. Financiamento: [PREENCHER: fonte, ou “recursos próprios do pesquisador”].",
      "Você foi convidado(a) porque [PREENCHER: quem pode participar e por quê].",
      "O pesquisador é também o autor do método AFETOS e do aplicativo, e pode vir a ter ganhos com eles. Você tem o direito de saber disso antes de decidir." ] },
    { t: "O que você vai fazer", p: [
      "Você vai informar o país, o estado, a cidade e o bairro onde mora e responder a 30 afirmações, marcando quase nunca, às vezes ou quase sempre. Leva cerca de 5 minutos, pelo celular ou computador. O aplicativo sugere refazer o mapa depois de 90 dias. Isso é opcional, e este termo será apresentado de novo.",
      "As afirmações falam de amigos, família, espiritualidade, trabalho, descanso e lazer, e saúde (como sono, alimentação e relação com o corpo). No fim, o aplicativo mostra o seu mapa pessoal." ] },
    { t: "Riscos e cuidados", p: [
      "Pensar sobre a própria vida pode causar desconforto, tristeza, constrangimento ou cansaço. Você pode pular afirmações, fazer uma pausa ou parar quando quiser. O resultado não é um diagnóstico e não substitui um profissional de saúde.",
      "Se algo pesar, fale com o pesquisador, que vai oferecer [PREENCHER: qual assistência será oferecida e por quem]. O Centro de Valorização da Vida (CVV) também atende de graça, 24 horas, pelo telefone 188.",
      "Todo uso da internet traz algum risco de acesso indevido ou vazamento, que o pesquisador reduz, mas não consegue eliminar. Outra pessoa também pode ver a tela ou o histórico neste aparelho. Prefira responder em um lugar reservado." ] },
    { t: "Benefícios e resultados", p: [
      "Você recebe na hora o seu mapa pessoal, para a sua reflexão. Não há garantia de outro benefício direto. A pesquisa pode ajudar a melhorar a forma de medir o bem-estar.",
      "Os resultados gerais, sem identificar ninguém, serão publicados em trabalhos científicos e ficarão disponíveis em [PREENCHER: onde e quando o participante poderá ver os resultados]." ] },
    { t: "Os seus dados e o sigilo", p: [
      "São guardados: as suas respostas, o país, o estado, a cidade e o bairro, o grupo que convidou você (com o setor e a instituição dele, se houver), a data e a hora do envio e a versão deste termo. Não pedimos nome, CPF, e-mail ou telefone, e o banco de respostas não guarda o endereço IP.",
      "Mesmo sem o seu nome, a combinação de bairro, grupo e setor poderia, em grupos pequenos, dar pistas sobre quem respondeu. Por isso, só o pesquisador e a equipe têm acesso às respostas individuais. As respostas serão usadas somente nesta pesquisa e nas médias do seu grupo e do lugar onde você mora. Líderes e gestores veem apenas essas médias, e nunca com menos de 3 respostas.",
      "O aplicativo usa os serviços GitHub e Supabase, com servidores nos Estados Unidos. Por segurança, essas empresas podem registrar o endereço IP dos acessos por tempo limitado, sem ligação com as respostas. Ao fim da coleta, os dados da pesquisa serão guardados em equipamento do pesquisador, com senha, e apagados do serviço on-line. Serão mantidos por 5 anos após o fim da pesquisa e depois destruídos." ] },
    { t: "A sua liberdade de decidir", p: [
      "Participar é voluntário. Você pode recusar, parar antes de enviar ou deixar qualquer afirmação sem resposta, sem explicar o motivo: basta marcar “Prefiro não responder”.",
      "Cada uma das seis áreas tem 5 afirmações. Para calcular a nota de uma área, são necessárias pelo menos 4 respostas. Com uma afirmação em branco, a nota é calculada em proporção às outras quatro. Com duas ou mais em branco na mesma área, o aplicativo avisa e você pode voltar para responder. Se preferir não responder, a sua participação na pesquisa termina ali, sem nenhum prejuízo, e nenhuma resposta é enviada ou guardada pela pesquisa.",
      "Nada muda para você se não participar: nem no trabalho, nem nos estudos, nem em qualquer serviço que você use. Quem fez o convite não fica sabendo pelo aplicativo quem participou e quem não participou." ] },
    { t: "Como retirar o seu consentimento", p: [
      "Você pode retirar o consentimento depois de enviar, sem dar explicação e sem prejuízo. Abra a aba “Meu mapa” e toque em “Retirar minha resposta”. Em outro aparelho, use o código de retirada que aparece no seu comprovante, ou envie esse código por e-mail ao pesquisador, que fará a retirada e confirmará para você. A resposta é apagada do banco na hora, e das cópias de segurança em até 90 dias.",
      "Como não sabemos quem você é, só esse código permite encontrar a sua resposta. Guarde o comprovante. Sem o código, ou depois de [PREENCHER: data em que o banco será fechado para análise], não será possível localizar e excluir a sua resposta." ] },
    { t: "Custos, ressarcimento e indenização", p: [
      "Participar não custa nada, e não há pagamento. Se você tiver algum gasto por causa da pesquisa, será ressarcido(a) pelo pesquisador.",
      "Se sofrer algum dano por causa da pesquisa, você tem direito a assistência gratuita e a buscar indenização, conforme a lei. Aceitar este termo não retira nenhum dos seus direitos." ] },
    { t: "A sua via do termo e os contatos", p: [
      "Guarde uma via deste termo: use o botão “Salvar ou imprimir o termo”, ou fotografe a tela. Você pode pedir outra via ao pesquisador quando quiser.",
      "Pesquisador responsável: Sérgio Luiz Elias de Araújo. E-mail: [CONFIRMAR: e-mail do pesquisador para a pesquisa]. Telefone: [PREENCHER: telefone]. Endereço: [PREENCHER: endereço profissional].",
      "O Comitê de Ética em Pesquisa (CEP) é um grupo independente que avalia as pesquisas para proteger quem participa. Esta pesquisa foi aprovada pelo [CONFIRMAR: Comitê de Ética em Pesquisa das Áreas de Humanidades (CEP Humanidades) da Universidade Federal de Sergipe, Cidade Universitária Prof. José Aloísio de Campos, Avenida Marcelo Deda Chagas, s/n, Bairro Rosa Elze, São Cristóvão/SE, CEP 49107-230, e-mail cepchs@academico.ufs.br, telefone (79) 3194-7057, segunda a sexta-feira, das 8h às 12h], CAAE [PREENCHER: número], parecer nº [PREENCHER: número e data]. Procure o Comitê se tiver dúvidas ou queixas sobre os seus direitos. Para saber mais, leia a Cartilha dos Direitos dos Participantes de Pesquisa, da Comissão Nacional de Ética em Pesquisa (Conep)." ] },
  ],
  maioridade: "Declaro que tenho 18 anos ou mais.",
  aceite: "Li este termo, pude tirar as minhas dúvidas e concordo em participar da pesquisa.",
  pesquisador: "Declaro que me comprometo a cumprir todos os termos aqui descritos. Sérgio Luiz Elias de Araújo, pesquisador responsável. [PREENCHER: assinatura eletrônica do pesquisador e data]",
};
