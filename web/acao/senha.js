// The same rules as lib/models/politica_de_senha.dart.
const COMUNS = new Set(
  ('senha minhasenha senhaforte mudar password passw qwerty qwertyuiop asdfgh abc abcd ' +
    'abcdef admin administrador iloveyou teamo welcome bemvindo brasil flamengo corinthians ' +
    'palmeiras saopaulo santos vasco cruzeiro gremio deus jesus familia teste login usuario ' +
    'letmein dragon monkey prateleira').split(' '),
);

const normalizar = (texto) =>
  texto.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '');

const TROCAS = { 0: 'o', 1: 'i', 3: 'e', 4: 'a', 5: 's', 7: 't' };

function imprevisivel(senha, email) {
  const texto = normalizar(senha)
    .replaceAll('@', 'a')
    .replaceAll('$', 's')
    .replace(/[013457](?=.*[a-z])/g, (d) => TROCAS[d]);
  const letras = texto.replace(/[^a-z]/g, '');
  // A symbol may stand for a letter or just separate the word from a number.
  const soLetras = normalizar(senha).replace(/[^a-z]/g, '');
  if (COMUNS.has(letras) || COMUNS.has(soLetras) || new Set(senha).size < 5) return false;
  if (!letras && '01234567890'.includes(senha)) return false;
  return !normalizar(email)
    .split(/[^a-z0-9]+/)
    .some((parte) => parte.length >= 4 && texto.includes(parte));
}

export const REQUISITOS = [
  ['10 caracteres ou mais', (s) => s.length >= 10],
  ['Uma letra maiúscula', (s) => /[A-Z]/.test(s)],
  ['Uma letra minúscula', (s) => /[a-z]/.test(s)],
  ['Um número', (s) => /[0-9]/.test(s)],
  ['Um símbolo, como ! @ # ?', (s) => /[\^$*.[\]{}()?"!@#%&/\\,><':;|_~+=\-`]/.test(s)],
  ['Sem senhas comuns, seu nome ou e-mail', (s, email) => s !== '' && imprevisivel(s, email)],
];
