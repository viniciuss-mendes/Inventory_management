// Puts the barcode reader in web/leitor, so the demo loads nothing from other
// sites. Browsers with a reader of their own, such as Chrome on Android, do
// not even download it.
import {copyFile, mkdir, readFile, writeFile} from 'node:fs/promises';

const origem = new URL('node_modules/zxing-wasm/dist/', import.meta.url);
const destino = new URL('../../web/leitor/', import.meta.url);

await mkdir(destino, {recursive: true});
const leitor = await readFile(new URL('iife/reader/index.js', origem), 'utf8');
await writeFile(
  new URL('leitor.js', destino),
  `${leitor}
ZXingWASM.prepareZXingModule({
  overrides: {locateFile: (arquivo) => new URL('leitor/' + arquivo, document.baseURI).href},
});
`,
);
await copyFile(
  new URL('reader/zxing_reader.wasm', origem),
  new URL('zxing_reader.wasm', destino),
);
