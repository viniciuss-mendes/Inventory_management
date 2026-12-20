import '../models/espaco.dart';
import 'formatos.dart';

/// Page that explains the invitation and opens the app.
const enderecoDoConvite =
    'https://viniciuss-mendes.github.io/Inventory_management/convite/';

/// The message that goes with an invitation. Opening the link is not enough to
/// join: the account must own the invited email.
({String assunto, String texto}) mensagemDeConvite(Convite convite) => (
      assunto: '${convite.autorNome} convidou você para ${convite.espacoNome}',
      texto: 'Oi! ${convite.autorNome} quer cuidar de '
          '"${convite.espacoNome}" com você no Prateleira.\n\n'
          '1. Abra $enderecoDoConvite\n'
          '2. Entre ou crie sua conta com o e-mail ${convite.email}\n'
          '3. Aceite o convite na primeira tela\n\n'
          'O convite vale até ${formatarData(convite.expiraEm)}.',
    );
