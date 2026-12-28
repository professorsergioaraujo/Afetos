// Esvazia a fila de e-mails do Mapa AFETOS (tabela mensagens) pelo Gmail.
// Segredos da função: GMAIL_USUARIO (o endereço) e GMAIL_SENHA_APP (senha de app, e não a senha da conta).
// Pode ser chamada por qualquer um: não recebe nem devolve dados, só adianta o envio do que já está na fila.
// Usa a porta 465, porque o Supabase bloqueia a 25 e a 587.
import nodemailer from "npm:nodemailer@11.4.1";

const env = (k: string) => Deno.env.get(k) ?? "";
const rpc = async (fn: string, args: unknown) => {
  const chave = env("SUPABASE_SERVICE_ROLE_KEY");
  const r = await fetch(`${env("SUPABASE_URL")}/rest/v1/rpc/${fn}`, {
    method: "POST",
    headers: { apikey: chave, Authorization: `Bearer ${chave}`, "Content-Type": "application/json" },
    body: JSON.stringify(args),
  });
  if (!r.ok) throw new Error(`${fn}: ${r.status}`);
  const t = await r.text();
  return t ? JSON.parse(t) : null;
};

Deno.serve(async () => {
  if (!env("GMAIL_USUARIO") || !env("GMAIL_SENHA_APP")) return new Response("envio desligado", { status: 503 });
  const correio = nodemailer.createTransport({
    host: env("SMTP_SERVIDOR") || "smtp.gmail.com", port: +(env("SMTP_PORTA") || 465), secure: true, pool: true, maxConnections: 2,
    auth: { user: env("GMAIL_USUARIO"), pass: env("GMAIL_SENHA_APP") },
  });
  try {
    const fila: { id: number; para: string; assunto: string; corpo: string }[] = await rpc("fila_pegar", { p_max: 40 });
    await Promise.all(fila.map(async (m) => {
      let erro: string | null = null;
      try {
        await correio.sendMail({ from: { name: "Mapa AFETOS", address: env("GMAIL_USUARIO") }, to: m.para, subject: m.assunto, text: m.corpo });
      } catch (e) { erro = String((e as Error).message || e); }
      await rpc("fila_resultado", { p_id: m.id, p_erro: erro });
    }));
    return new Response("ok");
  } catch (e) {
    console.error(e);
    return new Response("falhou", { status: 500 });
  } finally { correio.close(); }
});
