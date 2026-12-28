// Responde ao questionário no site no ar, pelo grupo "teste", confere no banco e retira a resposta.
// Faz isso duas vezes: com as 30 respostas e com um item em branco.
// O e-mail do teste não passa pelo código: o passe é criado direto no banco. A chegada do código se confere à mão.
// Uso: SUPABASE_DB_URL=... node testar-envio.js <endereço do site> <bairro que identifica o teste>
// Chamado por .github/workflows/testar-envio.yml. Os registros são públicos: só mostra sim ou não.
const { chromium } = require("playwright-core");
const { execFileSync } = require("child_process");
const [site, bairro] = process.argv.slice(2);
const mostra = (nome, ok) => { console.log(`${nome}: ${ok}`); if (!ok) process.exitCode = 1; };
const sql = q => execFileSync("psql", [process.env.SUPABASE_DB_URL, "-X", "-q", "-t", "-A", "-c", q], { encoding: "utf8" }).trim();

const BRANCO = 7;   // posição do item deixado em branco na segunda vez (F3)

async function rodada(emBranco) {
  console.log(emBranco === null ? "== 30 respostas" : "== um item em branco");
  const navegador = await chromium.launch(process.env.CHROMIUM ? { executablePath: process.env.CHROMIUM } : { channel: "chrome" });
  try {
    const p = await navegador.newPage({ viewport: { width: 390, height: 844 } });
    p.setDefaultTimeout(20000);
    await p.goto(`${site}/?g=teste`);
    await p.waitForFunction(() => /convidado|não corresponde/.test(document.getElementById("gbanner").textContent));
    const grupoOk = /convidado/.test(await p.textContent("#gbanner"));
    mostra("grupo_de_teste_ativo", grupoOk);
    if (!grupoOk) return;   // sem o grupo, a resposta entraria como individual

    const email = `teste-${Date.now()}@teste.invalid`, passe = sql(`select public._novo_passe('${email}')`);
    await p.evaluate(([v, email]) => localStorage.setItem("afetos-passe", JSON.stringify({ v, email })), [passe, email]);
    await p.reload();
    await p.waitForFunction(() => /convidado/.test(document.getElementById("gbanner").textContent));
    await p.check("#ok-tcle");
    await p.click("#start");
    await p.waitForSelector("#quizcard:not([hidden])");
    await p.selectOption("#i-uf", "SE");
    await p.selectOption("#i-cid", "Aracaju");
    await p.fill("#i-bairro", bairro);
    // Resposta = posição no banco % 3, para conferir se cada uma foi para o lugar certo.
    for (let parte = 0; parte < 6; parte++) {
      const posicoes = await p.$$eval("#quiz button[data-v='0']", bs => bs.map(b => +b.dataset.i));
      for (const i of posicoes) if (i !== emBranco) await p.click(`#quiz button[data-i="${i}"][data-v="${i % 3}"]`);
      await p.click("#next");
      if (posicoes.includes(emBranco)) await p.click("#aviso button:has-text('Continuar sem responder')");
    }
    await p.waitForSelector("#v-minha-roda:not([hidden])");
    const id = await p.evaluate(() => JSON.parse(localStorage.getItem("afetos-hist")).pop().id);
    if (!/^[0-9a-f-]{36}$/.test(id || "")) throw new Error("sem id de resposta");

    const esperado = Array.from({ length: 30 }, (_, i) => i === emBranco ? "x" : i % 3).join(",");
    mostra("gravou_na_ordem_certa", sql(`select array_to_string(itens, ',', 'x') = '${esperado}' and exists (select 1 from public.respostas_grupos where resposta = r.id and grupo = 'teste') from public.respostas r where id = '${id}'`) === "t");

    // Esta combinação empata duas dimensões: responde às perguntas extras.
    const extras = p.locator("#me-extra .opts");
    mostra("fez_6_perguntas_extras", await extras.count() === 6);
    for (let i = 0; i < 6; i++) await extras.nth(i).locator("button").nth(1).click();
    await p.click("#ex-ok");
    mostra("relatorio_apareceu", (await p.textContent("#me-rel")).includes("Seu passo"));

    await p.click("button[data-wd]");
    await p.click("button[data-wd]");
    await p.waitForFunction(() => document.getElementById("wd-msg").textContent.startsWith("Pronto"));
    mostra("retirou_pelo_app", sql(`select count(*) from public.respostas where id = '${id}'`) === "0");
    mostra("apagou_o_email", sql(`select count(*) from public.pessoas where email = '${email}'`) === "0");
  } finally { await navegador.close(); }
}

(async () => { await rodada(null); await rodada(BRANCO); })().catch(e => { console.log("falhou:", e.message.split("\n")[0]); process.exit(1); });
