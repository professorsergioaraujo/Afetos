// Relatório individual do Mapa AFETOS: textos aprovados pelo professor e regra de escolha.
// Tudo é fixo, sem IA. Para corrigir um texto, altere só o que está entre aspas.
// Letras: A Amigos, F Família, E Espiritualidade, T Trabalho, O Ócio criativo, S Saúde.
// O número é a posição da afirmação no questionário (S1 = primeira afirmação de Saúde).
window.AFETOS_RELATORIO = (() => {
const DIMS = ["A", "F", "E", "T", "O", "S"];
const ALTA = 8;            // de 8 a 10: parabéns
const BAIXA = 4;           // de 0 a 4
const MIN_RESPOSTAS = 4;   // de 5: abaixo disso não há nota, e o questionário se encerra
const MAX_EMPATE = 2;      // no máximo 2 dimensões vão para as perguntas de reserva (6 perguntas)
// Empate que persiste depois das perguntas de reserva. É um critério do método,
// não um resultado científico: o app não o apresenta como tal.
const ORDEM_DIMS = ["S", "F", "T", "A", "O", "E"];

const textos = {
  planos: {
    A1: {passo: "pense em alguém que já foi próximo e mande hoje uma mensagem: “lembrei de você, vamos tomar um café?”.",
      quando: "marque o encontro para os próximos 15 dias.",
      senao: "tente com uma segunda pessoa. Toda amizade começa com alguém dando o primeiro passo."},
    A2: {passo: "troque uma conversa por mensagens por uma ligação ou um encontro com um amigo.",
      quando: "uma vez por semana, sempre no mesmo dia, por exemplo no caminho de casa na quinta.",
      senao: "mande um áudio mais longo, contando de verdade como foi a sua semana."},
    A3: {passo: "faça uma lista com três amigos e chame um deles por semana, sem esperar que eles chamem.",
      quando: "toda segunda-feira, chame o da vez.",
      senao: "se alguém não responder, siga para o próximo nome da lista e tente de novo no mês seguinte."},
    A4: {passo: "com um amigo de quem você gosta, conte algo que normalmente guarda: uma dúvida, um medo ou um sonho.",
      quando: "no próximo encontro.",
      senao: "comece por algo pequeno e veja como a pessoa recebe."},
    A5: {passo: "combine com um amigo algo que se repita, como um café no primeiro sábado do mês ou uma caminhada às quartas.",
      quando: "marque a primeira data hoje e coloque na agenda.",
      senao: "remarque na mesma conversa, com nova data."},
    F1: {passo: "escolha uma pessoa, de sangue ou de coração, com quem você se sente bem, e ligue ou faça uma visita só para saber como ela está.",
      quando: "nesta semana, e depois a cada quinze dias.",
      senao: "um áudio carinhoso já é um começo."},
    F2: {passo: "depois de uma discussão, dê o primeiro passo: “fiquei pensando na nossa conversa, quero ficar bem com você”.",
      quando: "em até três dias depois do desentendimento.",
      senao: "escreva o que gostaria de dizer e envie quando sentir que é a hora."},
    F3: {passo: "uma refeição por semana com todo mundo junto e sem celular na mesa.",
      quando: "escolha o dia hoje, por exemplo o jantar de domingo.",
      senao: "dez minutos de conversa antes de dormir, só ouvindo."},
    F4: {passo: "escolha um jeito da sua família que você não quer repetir, como gritar, calar ou criticar, e decida o que vai fazer no lugar.",
      quando: "sempre que perceber o jeito antigo chegando, respire e conte até cinco antes de responder.",
      senao: "quando escapar, volte depois e diga: “não quero agir assim, me desculpe”."},
    F5: {passo: "escolha um limite pequeno e importante para você, como um horário, um assunto ou uma visita, e diga com carinho: “eu gosto muito de você e preciso de...”.",
      quando: "numa conversa calma, longe de uma briga.",
      senao: "comece pela pessoa da família com quem é mais fácil conversar."},
    E1: {passo: "ao acordar, antes de olhar o celular, reserve dois minutos para uma oração, se você tem fé, ou para pensar em quem você quer ajudar naquele dia.",
      quando: "todos os dias, logo ao acordar.",
      senao: "faça o mesmo no caminho para o trabalho ou para os estudos."},
    E2: {passo: "escolha uma prática e faça cinco minutos por dia: oração, meditação, leitura sagrada ou silêncio em contato com a natureza.",
      quando: "sempre no mesmo horário, ligado a algo que você já faz, como depois do café da manhã.",
      senao: "um minuto já conta. O importante é não pular o dia."},
    E3: {passo: "antes de dormir, anote três coisas boas do dia, por menores que sejam.",
      quando: "todas as noites, durante 30 dias.",
      senao: "diga as três em voz alta ou em oração."},
    E4: {passo: "quando algo fugir do seu controle, separe numa folha o que depende de você e o que não depende. Aja no primeiro e entregue o segundo, em oração se você tem fé.",
      quando: "na próxima preocupação que tirar o seu sono.",
      senao: "respire fundo três vezes e pergunte: “qual é o próximo passo que depende de mim?”."},
    E5: {passo: "complete por escrito a frase “eu quero que a minha vida sirva para...” e guarde num lugar onde possa ver.",
      quando: "neste fim de semana, num momento tranquilo.",
      senao: "pergunte a duas pessoas próximas o que elas veem de melhor em você."},
    T1: {passo: "no fim de cada dia, anote uma pessoa que foi ajudada pelo que você fez.",
      quando: "todos os dias, durante duas semanas.",
      senao: "uma vez por semana, pense em quem se beneficia do que você faz e, se puder, pergunte a essa pessoa."},
    T2: {passo: "reserve um bloco de uma hora, sem celular e sem notificações, para a tarefa de que você mais gosta.",
      quando: "duas vezes por semana, no seu horário de mais energia.",
      senao: "comece com 25 minutos."},
    T3: {passo: "escolha uma habilidade que importa para você e dedique 20 minutos por semana a aprendê-la: um vídeo, um curso, uma conversa com alguém que sabe.",
      quando: "sempre no mesmo dia da semana.",
      senao: "peça a alguém mais experiente uma dica sobre algo que você faz."},
    T4: {passo: "no fim da semana, escreva uma coisa que você fez bem e por que ela importou para alguém.",
      quando: "toda sexta-feira.",
      senao: "conte a alguém de casa algo bom que você fez."},
    T5: {passo: "defina um horário para encerrar o trabalho e um pequeno ritual de saída, como anotar as pendências de amanhã e fechar o computador.",
      quando: "todos os dias.",
      senao: "garanta ao menos dois dias por semana sem trabalho depois desse horário.",
      nota: "Se o cansaço for constante, converse com um profissional de saúde."},
    O1: {passo: "escolha um horário para encerrar o dia de trabalho, por exemplo às 20h, e marque a passagem com algo que faça a cabeça mudar de assunto: uma caminhada curta, um banho demorado, uma música.",
      quando: "em todos os dias de trabalho, desligando as notificações do trabalho nesse horário.",
      senao: "ao menos tire o aplicativo de mensagens do trabalho da tela inicial do celular depois desse horário."},
    O2: {passo: "uma vez por dia, pare por 30 segundos diante de algo bom, como um café, um abraço ou o pôr do sol, e aproveite sem pressa.",
      quando: "escolha um momento fixo, como o primeiro café do dia.",
      senao: "à noite, lembre qual foi o melhor momento do dia."},
    O3: {passo: "retome ou comece algo que você faz só porque gosta: tocar, desenhar, cozinhar, cuidar de plantas, dançar, jogar.",
      quando: "uma hora por semana, marcada na agenda.",
      senao: "15 minutos já valem."},
    O4: {passo: "reserve 15 minutos para ficar à toa: sentar na varanda, olhar o céu, deitar na rede.",
      quando: "no fim de semana, com horário marcado.",
      senao: "lembre que descansar também é cuidar de si, e continue.",
      senaoTit: "Se a culpa aparecer"},
    O5: {passo: "troque 30 minutos de tela por algo feito com as mãos, com o corpo ou ao ar livre.",
      quando: "três noites por semana.",
      senao: "deixe o celular em outro cômodo na primeira hora depois de chegar em casa."},
    S1: {passo: "caminhar 20 minutos, três vezes por semana.",
      quando: "escolha agora os dias e o horário, por exemplo segunda, quarta e sexta, às 18h30, e coloque na agenda.",
      senao: "dez minutos de alongamento em casa contam como feito. Se faltar um dia, retome no próximo dia marcado, sem compensar em dobro."},
    S2: {passo: "durma e acorde sempre no mesmo horário, inclusive no fim de semana, e desligue as telas 30 minutos antes de deitar.",
      quando: "todos os dias, durante 30 dias.",
      senao: "comece só pelo horário de acordar.",
      nota: "Se o sono ruim durar semanas, procure um profissional de saúde."},
    S3: {passo: "acrescente uma porção de fruta ou verdura por dia, sem tentar cortar tudo de uma vez.",
      quando: "no almoço.",
      senao: "deixe uma fruta à vista, na mesa ou na bolsa."},
    S4: {passo: "escolha uma forma de cuidar do corpo que te dê prazer: uma dança, um alongamento, um banho demorado, uma refeição feita com calma.",
      quando: "duas vezes por semana.",
      senao: "quando se pegar se cobrando, troque a cobrança pela pergunta “do que o meu corpo precisa hoje?”."},
    S5: {passo: "todas as noites, anote uma coisa que o seu corpo permitiu que você fizesse naquele dia: abraçar, caminhar, trabalhar, rir.",
      quando: "antes de dormir, durante 30 dias.",
      senao: "passe uma semana sem comentar defeitos do próprio corpo em voz alta.",
      nota: "Se a relação com o corpo pesar muito, um psicólogo pode ajudar."},
  },
  // Dimensões abaixo de 8 que não receberam a ação: só atenção, sem tarefa.
  atencao: {
    A: "Você tem pessoas com quem contar. Vale prestar atenção à frequência dos encontros: na correria, eles costumam ser os primeiros a ficar para depois.",
    F: "Sua família está presente na sua vida. Vale prestar atenção ao tempo de qualidade com os seus: na correria, ele costuma ser o primeiro a encolher.",
    E: "Você tem uma ligação com algo maior. Vale prestar atenção à regularidade: essa ligação se fortalece quando faz parte do dia a dia, e não só dos momentos difíceis.",
    T: "O que você faz tem valor. Vale prestar atenção ao equilíbrio entre o quanto você se dedica e o quanto descansa.",
    O: "Você reserva algum tempo para si. Vale prestar atenção à qualidade desse descanso: pergunte-se se o seu tempo livre te deixa mais leve ou com mais cansaço.",
    S: "Você já cuida de parte da sua saúde. Vale prestar atenção ao movimento, ao sono e à alimentação: pequenas mudanças nessas áreas mexem com o humor mais do que parece.",
  },
  // Notas de 0 a 4: o mesmo texto, sem a frase inicial, que afirma algo que a nota baixa desmente.
  atencaoBaixa: {
    A: "Vale prestar atenção à frequência dos encontros: na correria, eles costumam ser os primeiros a ficar para depois.",
    F: "Vale prestar atenção ao tempo de qualidade com os seus: na correria, ele costuma ser o primeiro a encolher.",
    E: "Vale prestar atenção à regularidade da sua ligação com algo maior: ela se fortalece quando faz parte do dia a dia, e não só dos momentos difíceis.",
    T: "Vale prestar atenção ao equilíbrio entre o quanto você se dedica e o quanto descansa.",
    O: "Vale prestar atenção à qualidade do seu descanso: pergunte-se se o seu tempo livre te deixa mais leve ou com mais cansaço.",
    S: "Vale prestar atenção ao movimento, ao sono e à alimentação: pequenas mudanças nessas áreas mexem com o humor mais do que parece.",
  },
  // Dimensões de 8 a 10: só elogio, sem tarefa.
  parabens: {
    A: "Suas amizades estão fortes. Ter com quem contar é um dos maiores presentes da vida, e você soube cultivar isso.",
    F: "Sua família, de sangue ou de escolha, é um porto seguro para você. Isso foi construído com tempo e muitos gestos de carinho.",
    E: "Você tem uma âncora. Sua fé, sua prática ou o seu propósito te dão direção e ajudam a atravessar os dias difíceis.",
    T: "O que você faz, pago ou não, te dá sentido, envolvimento e orgulho. Essa é uma das fontes mais fortes de felicidade.",
    O: "Você sabe parar e aproveitar a vida, e isso faz bem para todo o resto.",
    S: "Você cuida bem do seu corpo, e isso dá energia para todas as outras áreas da vida.",
  },
  // Frase de encerramento da dimensão de ação.
  conselhos: {
    A: "Toda amizade da sua vida, sem exceção, começou com alguém tendo a coragem de dar o primeiro passo.",
    F: "Você não escolheu o solo onde a sua história foi plantada. Ninguém escolhe. Mas você escolhe, todos os dias, o que rega, o que poda e o que planta de novo.",
    E: "A fé é a arte de dar o próximo passo no escuro, confiando no chão que você ainda não vê.",
    T: "Quando o suor tem sentido, o trabalho deixa de roubar a sua vida. Ele passa a fazer parte dela.",
    O: "Reaprenda a não fazer nada. Restaure a mente desligando do que pesa, saboreie o que já é bom e brinque sem pedir licença nem justificativa.",
    S: "O seu corpo é o único lugar em que você vai morar a vida inteira, e tratá-lo com afeto é a forma mais concreta, mais diária e mais fiel de se amar.",
  },
  // Perguntas de reserva: só aparecem no empate entre dimensões. Não mudam a nota.
  extras: {
    A: ["Quando algo bom ou ruim acontece comigo, tenho amigos com quem dividir logo.", "Sinto que faço parte de um grupo de amigos.", "Nos últimos três meses, encontrei amigos pessoalmente mais de uma vez."],
    F: ["Posso contar com alguém da minha família, de sangue ou de escolha, numa emergência.", "Em geral, me sinto bem depois de conversar com a minha família.", "Sinto que a minha família me conhece de verdade."],
    E: ["Nos momentos difíceis, encontro força em algo além de mim (fé, propósito, natureza, comunidade).", "Nas últimas semanas, tive momentos de paz interior.", "Sinto que a minha vida tem sentido, mesmo nos dias comuns."],
    T: ["Termino a maioria dos dias com energia para a minha vida fora do trabalho.", "Sinto que o que faço é reconhecido por alguém.", "Se pudesse escolher, continuaria fazendo, em boa parte, o que faço hoje."],
    O: ["Nas últimas semanas, tive pelo menos um momento de lazer que realmente me recarregou.", "Consigo passar algumas horas longe do celular sem sentir inquietação.", "Tenho na semana um tempo livre que é só meu."],
    S: ["Acordo com a sensação de ter descansado na maioria dos dias.", "Tenho energia para as atividades do dia a dia.", "Estou com as consultas e os exames de rotina em dia."],
  },
  // Empate entre afirmações da mesma dimensão: a primeira da lista vence.
  ordemItens: {
    A: [5, 3, 2, 1, 4],
    F: [3, 1, 2, 5, 4],
    E: [3, 2, 1, 5, 4],
    T: [5, 1, 2, 3, 4],
    O: [1, 5, 2, 3, 4],
    S: [1, 2, 3, 4, 5],
  },
};

// itens: as 30 respostas (0, 1, 2 ou null). Devolve as 6 notas, na ordem de DIMS.
// Com as 5 respostas, é a soma. Com 1 em branco, soma / pontos possíveis x 10. É a mesma conta de _nota, no banco.
function notas(itens) {
  return DIMS.map((_, d) => {
    const r = itens.slice(d * 5, d * 5 + 5).filter(x => x !== null);
    return r.length < MIN_RESPOSTAS ? null : r.reduce((a, b) => a + b, 0) * 10 / (2 * r.length);
  });
}

// notas: as 6 notas, na ordem de DIMS.
// Devolve as dimensões que precisam das perguntas de reserva, ou [] se não houver empate.
function empate(notas) {
  const menor = Math.min(...notas);
  if (menor >= ALTA) return [];
  const iguais = ORDEM_DIMS.filter(k => notas[DIMS.indexOf(k)] === menor);
  return iguais.length > 1 ? iguais.slice(0, MAX_EMPATE) : [];
}

// itens: as 30 respostas (0, 1, 2 ou null, em branco). extras: {S: [0, 1, 2], F: [...]}, ou nada.
// Devolve {k: dimensão, n: número da afirmação} ou null, quando tudo está em 8 ou mais.
// n é null se o registro não tiver as 30 respostas.
function foco(notas, itens, extras) {
  const menor = Math.min(...notas);
  if (menor >= ALTA) return null;
  const candidatas = empate(notas);
  let k = candidatas[0] || DIMS[notas.indexOf(menor)];
  if (candidatas.length && extras) {
    const soma = c => extras[c].reduce((a, b) => a + b, 0);
    // candidatas já está na ordem de reserva: em novo empate, a primeira permanece.
    k = candidatas.reduce((a, b) => soma(b) < soma(a) ? b : a);
  }
  if (!Array.isArray(itens) || itens.length !== 30) return {k, n: null};
  const resp = n => itens[DIMS.indexOf(k) * 5 + n - 1];
  // item em branco não conta como zero: fica fora da escolha.
  const n = textos.ordemItens[k].filter(i => resp(i) !== null).reduce((a, b) => resp(b) < resp(a) ? b : a);
  return {k, n};
}

return {ALTA, BAIXA, MIN_RESPOSTAS, textos, notas, empate, foco};
})();
