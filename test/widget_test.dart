import 'package:flutter_test/flutter_test.dart';

import 'package:estoque_pedidos_app/main.dart';
import 'package:estoque_pedidos_app/views/auth/tela_acesso_page.dart';

void main() {
  testWidgets('App abre na tela de acesso quando não há sessão', (tester) async {
    await tester.pumpWidget(const EstoquePedidosApp());

    // Sem usuário logado, o AuthGate mostra a TelaAcessoPage.
    expect(find.byType(TelaAcessoPage), findsOneWidget);
    expect(find.text('Entrar'), findsWidgets);
  });
}
