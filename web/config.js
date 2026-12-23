// Configuração do app AFETOS. Preencha com os dados do seu projeto Supabase
// (Project Settings > API). A chave "anon public" pode ficar aqui: ela é pública.
// NUNCA coloque aqui a chave "service_role" nem a senha do banco.
window.AFETOS_CONFIG = {
  url: "https://uundgdzrtzexrhtogqki.supabase.co",            // ex.: "https://abcdefghijk.supabase.co"
  key: "sb_publishable_KTBqQqxA3F_yUJXZAANs1g_LyG87zEP",            // chave "publishable" (sb_publishable_...) ou a antiga "anon public"
  site: "https://afetos.felicidadenaoesorte.com.br",
  responsavel: "Prof. Dr. Sérgio Luiz Elias de Araújo",
  contato: "ProfessorSergioAraujo@gmail.com",        // e-mail de contato da pesquisa, exibido no termo

  // Registro de consentimento da pesquisa (RCLE, para o CEP Humanidades da UFS). Só ligue depois da aprovação: governanca/roteiro-cep.md.
  pesquisa: {
    ativa: false,        // true mostra o RCLE de web/termo-pesquisa.js no lugar do termo do piloto
    versao: "3.0",       // gravada em cada resposta; precisa começar com 3
    grupos: [],          // códigos dos grupos da pesquisa, ex.: ["pesquisa-2027-1"]; os demais seguem no piloto
    pdf: ""              // endereço do PDF aprovado e assinado pelo pesquisador, ex.: "tcle-3.0.pdf"
  }
};
