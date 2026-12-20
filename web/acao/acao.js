// Finishes what started in an email: confirming the address or choosing a new
// password. Firebase opens it as ?mode=...&oobCode=...&apiKey=...
import { REQUISITOS } from './senha.js';

const API = 'https://identitytoolkit.googleapis.com/v1/';
const PROJETO = document.getElementById('programa').dataset.projeto;
const $ = (id) => document.getElementById(id);

const parametros = new URLSearchParams(location.search);
const modo = parametros.get('mode');
const codigo = parametros.get('oobCode');
const chave = parametros.get('apiKey');
// Shows the page with nothing behind it: acao/#exemplo or acao/#exemplo-senha.
const exemplo = location.hash.startsWith('#exemplo');
// The code works once, and has no reason to stay in the history.
if (codigo) history.replaceState(null, '', location.pathname);

function mostrar(titulo, texto, { destaque = '', app = false, dica = true } = {}) {
  $('titulo').textContent = titulo;
  const [antes, depois = ''] = texto.split('{}');
  const forte = document.createElement('strong');
  forte.textContent = destaque;
  $('texto').replaceChildren(antes, forte, depois);
  $('confirmar').hidden = true;
  $('nova-senha').hidden = true;
  $('depois').hidden = !app;
  $('dica').hidden = !dica;
  document.title = `${titulo} · Prateleira`;
}

async function pedir(caminho, corpo) {
  if (exemplo) {
    await new Promise((pronto) => setTimeout(pronto, 600));
    return { email: 'voce@example.com' };
  }
  const resposta = await fetch(`${API}${caminho}?key=${encodeURIComponent(chave)}`, {
    method: corpo ? 'POST' : 'GET',
    headers: corpo ? { 'Content-Type': 'application/json' } : {},
    body: corpo && JSON.stringify(corpo),
  });
  const dados = await resposta.json();
  if (!resposta.ok) throw new Error(dados.error?.message ?? 'UNKNOWN');
  return dados;
}

/// Without this, a link made by someone else could collect a new password.
async function conferirProjeto() {
  if (exemplo) return;
  const { projectId } = await pedir('projects');
  if (projectId !== PROJETO) throw new Error('INVALID_OOB_CODE');
}

function falhar(erro) {
  if (/OOB_CODE/.test(erro.message)) {
    mostrar(
      'Este link não vale mais',
      modo === 'resetPassword'
        ? 'Ele já foi usado ou venceu. No app, toque em “Esqueci minha senha” para receber outro.'
        : 'Ele já foi usado ou venceu. Se você já confirmou, é só abrir o app. Senão, peça outro link nele.',
      { app: true, dica: false },
    );
  } else if (/USER_/.test(erro.message)) {
    mostrar('Conta não encontrada', 'Esta conta foi desativada ou excluída.');
  } else {
    mostrar(
      'Não deu para continuar',
      'Verifique sua conexão e abra o link do e-mail de novo.',
    );
  }
}

function confirmarEmail() {
  mostrar(
    'Falta um toque',
    'Confirme que este e-mail é seu para começar a usar o Prateleira. Se você não criou esta conta, feche esta página.',
  );
  // A button, because programs that check links in emails would otherwise
  // confirm addresses on their own.
  const botao = $('confirmar');
  botao.hidden = false;
  botao.onclick = async () => {
    botao.disabled = true;
    botao.textContent = 'Confirmando…';
    try {
      await conferirProjeto();
      const { email } = await pedir('accounts:update', { oobCode: codigo });
      mostrar('E-mail confirmado', 'Pronto, {} é seu. Sua conta já pode ser usada.', {
        destaque: email,
        app: true,
      });
    } catch (erro) {
      falhar(erro);
    }
  };
}

async function trocarSenha() {
  await conferirProjeto();
  const { email } = await pedir('accounts:resetPassword', { oobCode: codigo });
  mostrar('Crie uma nova senha', 'Ela vai valer para {}.', { destaque: email });
  const formulario = $('nova-senha');
  const linhas = REQUISITOS.map(([rotulo]) => {
    const linha = document.createElement('li');
    linha.textContent = rotulo;
    return linha;
  });
  $('requisitos').replaceChildren(...linhas);
  const atualizar = () =>
    REQUISITOS.filter(([, regra], i) => {
      const cumprido = regra($('senha').value, email);
      linhas[i].className = cumprido ? 'cumprido' : '';
      return !cumprido;
    }).length;
  $('senha').oninput = atualizar;
  formulario.hidden = false;
  formulario.onsubmit = async (evento) => {
    evento.preventDefault();
    const iguais = $('senha').value === $('repetida').value;
    $('erro').textContent = atualizar()
      ? 'A senha ainda não cumpre a lista.'
      : iguais ? '' : 'As senhas devem ser iguais.';
    if ($('erro').textContent) return;
    const botao = formulario.querySelector('button');
    botao.disabled = true;
    try {
      await pedir('accounts:resetPassword', { oobCode: codigo, newPassword: $('senha').value });
      mostrar('Senha trocada', 'Entre no app com a senha nova.', { app: true, dica: false });
    } catch (erro) {
      botao.disabled = false;
      if (/PASSWORD/.test(erro.message)) $('erro').textContent = 'Escolha uma senha mais forte.';
      else falhar(erro);
    }
  };
}

if (exemplo) {
  if (location.hash === '#exemplo-senha') trocarSenha();
  else confirmarEmail();
} else if (!codigo || !chave) {
  falhar(new Error('INVALID_OOB_CODE'));
} else if (modo === 'verifyEmail' || modo === 'verifyAndChangeEmail') {
  confirmarEmail();
} else if (modo === 'resetPassword') {
  trocarSenha().catch(falhar);
} else {
  falhar(new Error('INVALID_OOB_CODE'));
}
