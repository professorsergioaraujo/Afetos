// Esvazia a fila de e-mails do Mapa AFETOS (tabela mensagens) pelo Gmail.
// Segredos da função: GMAIL_USUARIO (o endereço) e GMAIL_SENHA_APP (senha de app, e não a senha da conta).
// Pode ser chamada por qualquer um: não recebe nem devolve dados, só adianta o envio do que já está na fila.
// Enquanto o banco não tiver a fila (antes de publicar), manda só um e-mail de teste para o próprio Gmail do aplicativo.
// Usa a porta 465, porque o Supabase bloqueia a 25 e a 587.
import nodemailer from "npm:nodemailer@11.4.1";

const env = (k: string) => Deno.env.get(k) ?? "";
const usuario = () => env("GMAIL_USUARIO").trim();
const senha = () => env("GMAIL_SENHA_APP").replace(/\s/g, "");   // o Google mostra a senha em 4 blocos
const texto = (t: string, status = 200) => new Response(t, { status, headers: { "Content-Type": "text/plain; charset=utf-8" } });

// Chave nova do Supabase (sb_secret_…) ou, se não houver, a antiga (um JWT, que também vai em Authorization).
function chave(): string {
  try {
    const nova = JSON.parse(env("SUPABASE_SECRET_KEYS")).default;
    if (nova) return nova;
  } catch { /* sem chaves novas */ }
  return env("SUPABASE_SERVICE_ROLE_KEY");
}

class SemFila extends Error {}

async function rpc(fn: string, args: unknown) {
  const k = chave();
  const r = await fetch(`${env("SUPABASE_URL")}/rest/v1/rpc/${fn}`, {
    method: "POST",
    headers: { apikey: k, "Content-Type": "application/json", ...(k.startsWith("eyJ") ? { Authorization: `Bearer ${k}` } : {}) },
    body: JSON.stringify(args),
  });
  if (r.status === 404) throw new SemFila(fn);
  if (!r.ok) throw new Error(`${fn}: ${r.status}`);
  const t = await r.text();
  return t ? JSON.parse(t) : null;
}

Deno.serve(async () => {
  const faltam = [!usuario() && "GMAIL_USUARIO", !senha() && "GMAIL_SENHA_APP"].filter(Boolean);
  if (faltam.length) return texto(`Envio desligado. Falta guardar: ${faltam.join(" e ")}.`, 503);
  const correio = nodemailer.createTransport({
    host: env("SMTP_SERVIDOR") || "smtp.gmail.com", port: +(env("SMTP_PORTA") || 465), secure: true, pool: true, maxConnections: 2,
    connectionTimeout: 15000, auth: { user: usuario(), pass: senha() },
  });
  const envia = (para: string, assunto: string, corpo: string) =>
    correio.sendMail({ from: { name: "Mapa AFETOS", address: usuario() }, to: para, subject: assunto, text: corpo });
  try {
    const fila: { id: number; para: string; assunto: string; corpo: string }[] = await rpc("fila_pegar", { p_max: 40 });
    await Promise.all(fila.map(async (m) => {
      let erro: string | null = null;
      try { await envia(m.para, m.assunto, m.corpo); } catch (e) { erro = String((e as Error).message || e); }
      await rpc("fila_resultado", { p_id: m.id, p_erro: erro });
    }));
    return texto("ok");
  } catch (e) {
    if (!(e instanceof SemFila)) {
      console.error(e);
      return texto("Falhou ao ler a fila de e-mails.", 500);
    }
    try {
      await envia(usuario(), "Teste do Mapa AFETOS", "Deu certo: o aplicativo consegue enviar e-mails por este Gmail.");
      return texto("Deu certo! O e-mail de teste foi enviado. Confira a caixa de entrada do Gmail do aplicativo.");
    } catch (e) {
      console.error(e);
      return (e as { code?: string }).code === "EAUTH"
        ? texto("O Gmail recusou o endereço ou a senha de app. Confira os dois valores guardados.", 502)
        : texto("Não foi possível falar com o Gmail agora. Tente de novo em alguns minutos.", 502);
    }
  } finally { correio.close(); }
});
