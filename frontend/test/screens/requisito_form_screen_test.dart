import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import '../../lib/models/requisito.dart';
import '../../lib/repositories/auth_repository.dart'; // ApiException
import '../../lib/screens/requisito_form_screen.dart';
import '../../lib/services/requisito_service.dart';
import '../../lib/services/sessao_service.dart';

class MockRequisitoService extends Mock implements RequisitoService {}
class MockSessaoService extends Mock implements SessaoService {}

void main() {
  late MockRequisitoService mockRequisitoService;
  late MockSessaoService mockSessaoService;

  setUp(() {
    mockRequisitoService = MockRequisitoService();
    mockSessaoService = MockSessaoService();
    when(() => mockSessaoService.isAuthenticated).thenReturn(true);
  });

  Widget createWidgetUnderTest({int projetoId = 10, Requisito? requisitoInicial}) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SessaoService>.value(value: mockSessaoService),
        Provider<RequisitoService>.value(value: mockRequisitoService),
      ],
      child: MaterialApp(
        home: RequisitoFormScreen(
          projetoIdInicial: projetoId,
          requisitoInicial: requisitoInicial,
        ),
      ),
    );
  }

  group('RequisitoFormScreen Widget Tests', () {
    testWidgets('Modo Criação: exibe campos vazios e botão Criar Requisito', (WidgetTester tester) async {
      await tester.pumpWidget(createWidgetUnderTest(projetoId: 10));
      await tester.pumpAndSettle();

      expect(find.text('Novo Requisito'), findsWidgets);
      expect(find.byKey(const Key('campo_titulo_requisito')), findsOneWidget);
      expect(find.byKey(const Key('campo_descricao_requisito')), findsOneWidget);
      expect(find.byKey(const Key('campo_criterio_requisito')), findsOneWidget);
      expect(find.text('Criar Requisito'), findsOneWidget);
    });

    testWidgets('Validação (validator): impede envio com título em branco', (WidgetTester tester) async {
      await tester.pumpWidget(createWidgetUnderTest(projetoId: 10));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('btn_salvar_requisito')));
      await tester.tap(find.byKey(const Key('btn_salvar_requisito')));
      await tester.pumpAndSettle();

      expect(find.text('O título do requisito é obrigatório.'), findsOneWidget);
      verifyNever(() => mockRequisitoService.criarRequisito(
            projetoId: any(named: 'projetoId'),
            titulo: any(named: 'titulo'),
            descricao: any(named: 'descricao'),
            tipo: any(named: 'tipo'),
            prioridade: any(named: 'prioridade'),
            status: any(named: 'status'),
            criterioAceitacao: any(named: 'criterioAceitacao'),
          ));
    });

    testWidgets('Criação (POST): envia dados válidos e exibe SnackBar de sucesso', (WidgetTester tester) async {
      final criado = Requisito(
        id: 1,
        titulo: 'RF01 - Login Seguro',
        descricao: 'Autenticar com JWT',
        tipo: 'Funcional',
        prioridade: 'Alta',
        status: 'Rascunho',
        criterioAceitacao: 'Token retornado em 200 OK',
        projetoId: 10,
        createdAt: DateTime(2026, 12, 3),
        updatedAt: DateTime(2026, 12, 3),
      );

      when(() => mockRequisitoService.criarRequisito(
            projetoId: 10,
            titulo: 'RF01 - Login Seguro',
            descricao: 'Autenticar com JWT',
            tipo: null,
            prioridade: null,
            status: 'Rascunho',
            criterioAceitacao: null,
          )).thenAnswer((_) async => criado);

      await tester.pumpWidget(createWidgetUnderTest(projetoId: 10));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('campo_titulo_requisito')), 'RF01 - Login Seguro');
      await tester.enterText(find.byKey(const Key('campo_descricao_requisito')), 'Autenticar com JWT');

      await tester.ensureVisible(find.byKey(const Key('btn_salvar_requisito')));
      await tester.tap(find.byKey(const Key('btn_salvar_requisito')));
      await tester.pump();

      expect(find.text('Requisito criado com sucesso!'), findsOneWidget);
      verify(() => mockRequisitoService.criarRequisito(
            projetoId: 10,
            titulo: 'RF01 - Login Seguro',
            descricao: 'Autenticar com JWT',
            tipo: null,
            prioridade: null,
            status: 'Rascunho',
            criterioAceitacao: null,
          )).called(1);
    });

    testWidgets('Recusa da API (422 RN03): mantém formulário aberto e exibe frase da API', (WidgetTester tester) async {
      const mensagemRn03 =
          'RN03: Bloqueio de Aprovação por Incompletude - O requisito não pode ser Aprovado pois os seguintes campos obrigatórios estão vazios/nulos: tipo, criterio_aceitacao.';

      when(() => mockRequisitoService.criarRequisito(
            projetoId: any(named: 'projetoId'),
            titulo: any(named: 'titulo'),
            descricao: any(named: 'descricao'),
            tipo: any(named: 'tipo'),
            prioridade: any(named: 'prioridade'),
            status: any(named: 'status'),
            criterioAceitacao: any(named: 'criterioAceitacao'),
          )).thenThrow(const ApiException(mensagemRn03, 422));

      await tester.pumpWidget(createWidgetUnderTest(projetoId: 10));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('campo_titulo_requisito')), 'RF02 - Cadastro');
      await tester.ensureVisible(find.byKey(const Key('btn_salvar_requisito')));
      await tester.tap(find.byKey(const Key('btn_salvar_requisito')));
      await tester.pumpAndSettle();

      // Formulário continua aberto com o texto preenchido
      expect(find.byType(RequisitoFormScreen), findsOneWidget);
      expect(find.text('RF02 - Cadastro'), findsOneWidget);
      expect(find.byKey(const Key('banner_erro_api_requisito')), findsOneWidget);
      expect(find.text(mensagemRn03), findsWidgets);
    });
  });
}
