import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import '../../lib/models/projeto.dart';
import '../../lib/models/requisito.dart';
import '../../lib/repositories/auth_repository.dart';
import '../../lib/screens/projeto_detalhes_screen.dart';
import '../../lib/services/projeto_service.dart';
import '../../lib/services/requisito_service.dart';
import '../../lib/services/sessao_service.dart';

class MockProjetoService extends Mock implements ProjetoService {}
class MockRequisitoService extends Mock implements RequisitoService {}
class MockSessaoService extends Mock implements SessaoService {}

void main() {
  late MockProjetoService mockProjetoService;
  late MockRequisitoService mockRequisitoService;
  late MockSessaoService mockSessaoService;

  setUp(() {
    mockProjetoService = MockProjetoService();
    mockRequisitoService = MockRequisitoService();
    mockSessaoService = MockSessaoService();
    when(() => mockSessaoService.isAuthenticated).thenReturn(true);
    when(() => mockRequisitoService.listarRequisitos(any(), statusFiltro: any(named: 'statusFiltro')))
        .thenAnswer((_) async => []);
  });

  Widget createWidgetUnderTest({Object? arguments = 42, bool withRequisitoService = true}) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SessaoService>.value(value: mockSessaoService),
        Provider<ProjetoService>.value(value: mockProjetoService),
        if (withRequisitoService)
          Provider<RequisitoService>.value(value: mockRequisitoService),
      ],
      child: MaterialApp(
        routes: {
          '/projetos/form': (context) => const Scaffold(body: Text('Form Mock')),
          '/requisitos/form': (context) => const Scaffold(body: Text('Requisito Form Mock')),
        },
        onGenerateRoute: (settings) {
          return MaterialPageRoute(
            settings: RouteSettings(name: '/projetos/detalhes', arguments: arguments),
            builder: (_) => const ProjetoDetalhesScreen(),
          );
        },
      ),
    );
  }

  group('ProjetoDetalhesScreen Widget Tests', () {
    testWidgets('Exibe estado de carregando enquanto busca o projeto', (WidgetTester tester) async {
      final completer = Completer<Projeto>();
      when(() => mockProjetoService.obterProjeto(42))
          .thenAnswer((_) => completer.future);

      await tester.pumpWidget(createWidgetUnderTest(arguments: 42));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Carregando detalhes do projeto...'), findsOneWidget);
    });

    testWidgets('Exibe mensagem de erro e botão Tentar de novo ao falhar', (WidgetTester tester) async {
      when(() => mockProjetoService.obterProjeto(42))
          .thenThrow(const ApiException('Projeto não encontrado no sistema.', 404));

      await tester.pumpWidget(createWidgetUnderTest(arguments: 42));
      await tester.pumpAndSettle();

      expect(find.text('Falha ao buscar projeto'), findsOneWidget);
      expect(find.text('Projeto não encontrado no sistema.'), findsOneWidget);
      expect(find.text('Tentar de novo'), findsOneWidget);
    });

    testWidgets('Exibe dados detalhados do projeto quando obtido com sucesso', (WidgetTester tester) async {
      final projeto = Projeto(
        id: 42,
        nome: 'ReqFlow Engenharia de Requisitos',
        descricao: 'Sistema completo para gestão de requisitos e rastreabilidade ágil.',
        usuarioId: 7,
        createdAt: DateTime(2026, 10, 22, 14, 30),
      );

      when(() => mockProjetoService.obterProjeto(42)).thenAnswer((_) async => projeto);

      await tester.pumpWidget(createWidgetUnderTest(arguments: 42));
      await tester.pumpAndSettle();

      expect(find.text('ReqFlow Engenharia de Requisitos'), findsOneWidget);
      expect(find.text('Identificador: #42'), findsOneWidget);
      expect(find.text('Sistema completo para gestão de requisitos e rastreabilidade ágil.'), findsOneWidget);
      expect(find.text('Usuário #7'), findsOneWidget);
      expect(find.text('22/10/2026 às 14:30'), findsOneWidget);
    });

    testWidgets('Exibe aviso de argumento inválido se rota não receber int', (WidgetTester tester) async {
      await tester.pumpWidget(createWidgetUnderTest(arguments: null));
      await tester.pumpAndSettle();

      expect(find.text('Projeto não identificado'), findsOneWidget);
      expect(find.text('Voltar para Projetos'), findsOneWidget);
    });

    testWidgets('Excluir projeto abre diálogo de confirmação e confirma exclusão', (WidgetTester tester) async {
      final projeto = Projeto(
        id: 42,
        nome: 'Projeto para Deletar',
        descricao: 'Desc',
        usuarioId: 1,
        createdAt: DateTime(2026, 10, 22),
      );

      when(() => mockProjetoService.obterProjeto(42)).thenAnswer((_) async => projeto);
      when(() => mockProjetoService.deletarProjeto(42)).thenAnswer((_) async {});

      await tester.pumpWidget(createWidgetUnderTest(arguments: 42));
      await tester.pumpAndSettle();

      // Clica no botão de excluir no detalhe
      await tester.tap(find.byKey(const Key('btn_detalhes_excluir_projeto')));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Confirmar Exclusão'), findsOneWidget);
      expect(find.byKey(const Key('btn_cancelar_exclusao_detalhes')), findsOneWidget);
      expect(find.byKey(const Key('btn_confirmar_exclusao_detalhes')), findsOneWidget);

      // Confirma exclusão
      await tester.tap(find.byKey(const Key('btn_confirmar_exclusao_detalhes')));
      await tester.pumpAndSettle();

      verify(() => mockProjetoService.deletarProjeto(42)).called(1);
    });

    testWidgets('Editar projeto navega para formulário', (WidgetTester tester) async {
      final projeto = Projeto(
        id: 42,
        nome: 'Projeto para Editar',
        descricao: 'Desc',
        usuarioId: 1,
        createdAt: DateTime(2026, 10, 22),
      );

      when(() => mockProjetoService.obterProjeto(42)).thenAnswer((_) async => projeto);

      await tester.pumpWidget(createWidgetUnderTest(arguments: 42));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('btn_detalhes_editar_projeto')));
      await tester.pumpAndSettle();

      expect(find.text('Form Mock'), findsOneWidget);
    });

    testWidgets('Exibe lista de requisitos do projeto e abre diálogo para excluir requisito', (WidgetTester tester) async {
      final projeto = Projeto(
        id: 42,
        nome: 'Projeto ReqFlow',
        descricao: 'Desc',
        usuarioId: 1,
        createdAt: DateTime(2026, 12, 3),
      );
      final requisitos = [
        Requisito(
          id: 7,
          titulo: 'RF01 - Login JWT',
          descricao: 'Gerar token JWT',
          tipo: 'Funcional',
          prioridade: 'Alta',
          status: 'Rascunho',
          criterioAceitacao: 'Status 200 OK',
          projetoId: 42,
          createdAt: DateTime(2026, 12, 3),
          updatedAt: DateTime(2026, 12, 3),
        ),
      ];

      when(() => mockProjetoService.obterProjeto(42)).thenAnswer((_) async => projeto);
      when(() => mockRequisitoService.listarRequisitos(42, statusFiltro: null))
          .thenAnswer((_) async => requisitos);
      when(() => mockRequisitoService.deletarRequisito(7)).thenAnswer((_) async {});

      await tester.pumpWidget(createWidgetUnderTest(arguments: 42));
      await tester.pumpAndSettle();

      expect(find.text('Requisitos do Projeto'), findsOneWidget);
      expect(find.text('RF01 - Login JWT'), findsOneWidget);
      expect(find.byKey(const Key('btn_novo_requisito')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('btn_excluir_requisito_7')));
      await tester.tap(find.byKey(const Key('btn_excluir_requisito_7')));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.byKey(const Key('btn_confirmar_exclusao_requisito')));
      await tester.pumpAndSettle();

      verify(() => mockRequisitoService.deletarRequisito(7)).called(1);
    });
  });
}
