// Atualiza assets/data/municipios_ibge.json pela API do IBGE.
const { writeFileSync, mkdirSync } = require('node:fs');

const base = 'https://servicodados.ibge.gov.br/api/v1/localidades';

async function getJson(url) {
  const response = await fetch(url);
  if (!response.ok) throw new Error(`${url} -> HTTP ${response.status}`);
  return response.json();
}

(async () => {
  const states = (await getJson(`${base}/estados?orderBy=nome`))
    .map((s) => ({ uf: s.sigla, name: s.nome }));
  const cities = {};
  let total = 0;
  for (const { uf } of states) {
    const list = await getJson(`${base}/estados/${uf}/municipios?orderBy=nome`);
    cities[uf] = list.map((m) => m.nome).sort((a, b) => a.localeCompare(b, 'pt-BR'));
    total += cities[uf].length;
  }
  if (states.length !== 27 || total < 5500) {
    throw new Error(`Dados incompletos: ${states.length} UFs, ${total} municípios`);
  }
  mkdirSync('assets/data', { recursive: true });
  const data = {
    source: 'IBGE - API de Localidades (servicodados.ibge.gov.br/api/v1/localidades)',
    generatedAt: new Date().toISOString().slice(0, 10),
    total,
    states,
    cities,
  };
  writeFileSync('assets/data/municipios_ibge.json', `${JSON.stringify(data)}\n`);
  console.log(`OK: ${states.length} UFs, ${total} municípios`);
})().catch((error) => {
  console.error(error.message);
  process.exit(1);
});
