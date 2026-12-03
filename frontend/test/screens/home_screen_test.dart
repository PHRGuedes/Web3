import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import '../../lib/models/projeto.dart';
import '../../lib/models/requisito.dart';
import '../../lib/models/usuario.dart';
import '../../lib/screens/home_screen.dart';
import '../../lib/services/projeto_service.dart';
import '../../lib/services/requisito_service.dart';
import '../../lib/services/sessao_service.dart';

class MockSessaoService extends Mock implements SessaoService {}
class MockProjetoService extends Mock implements ProjetoService {}
class MockRequisitoService extends Mock implements RequisitoService {}

void main() {
  late MockSessaoService mockSessao;
  late MockProjetoService mockProjeto;
  late MockRequisitoService mockRequisito;

  setUp(() {
    mockSessao = MockSessaoService();
    mockProjeto = MockProjetoService();
    mockRequisito = MockRequisitoService();

    when(() => mockSessao.isAuthenticated).thenReturn(true);
    when(() => mockSessao.usuario).thenReturn(
      const Usuario(id: 1, nome: 'Pedro', email: 'pedro@reqflow.com'),
    );
  });

  Widget buildHome() {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SessaoService>.value(value: mockSessao),
        Provider<ProjetoService>.value(value: mockProjeto),
        Provider<RequisitoService>.value(value: mockRequisito),
      ],
      child: const MaterialApp(home: HomeScreen()),
    );
  }

  group('HomeScreen Real Metrics Tests', () {
    testWidgets('Exibe contagens reais zeradas quando não há requisitos cadastrados', (tester) async {
      when(() => mockProjeto.listarProjetos()).thenAnswer((_) async => [
            Projeto(
              id: 1,
              nome: 'Projeto Vazio',
              usuarioId: 1,
              createdAt: DateTime(2026, 12, 3),
            ),
          ]);
      when(() => mockRequisito.listarRequisitos(1)).thenAnswer((_) async => []);

      await tester.pumpWidget(buildHome());
      await tester.pumpAndSettle();

      expect(find.text('Projetos'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('0'), findsNWidgets(3));
      expect(find.text('44'), findsNothing);
    });

    testWidgets('Soma projetos, total de requisitos, rascunhos e aprovados reais da API', (tester) async {
      when(() => mockProjeto.listarProjetos()).thenAnswer((_) async => [
            Projeto(id: 1, nome: 'P1', usuarioId: 1, createdAt: DateTime(2026, 12, 3)),
            Projeto(id: 2, nome: 'P2', usuarioId: 1, createdAt: DateTime(2026, 12, 3)),
          ]);
      when(() => mockRequisito.listarRequisitos(1)).thenAnswer((_) async => [
            Requisito(
              id: 10,
              titulo: 'RF01',
              status: 'Aprovado',
              projetoId: 1,
              createdAt: DateTime(2026, 12, 3),
              updatedAt: DateTime(2026, 12, 3),
            ),
            Requisito(
              id: 11,
              titulo: 'RF02',
              status: 'Rascunho',
              projetoId: 1,
              createdAt: DateTime(2026, 12, 3),
              updatedAt: DateTime(2026, 12, 3),
            ),
          ]);
      when(() => mockRequisito.listarRequisitos(2)).thenAnswer((_) async => [
            Requisito(
              id: 12,
              titulo: 'RF03',
              status: 'Rascunho',
              projetoId: 2,
              createdAt: DateTime(2026, 12, 3),
              updatedAt: DateTime(2026, 12, 3),
            ),
          ]);

      await tester.pumpWidget(buildHome());
      await tester.pumpAndSettle();

      // Projetos = 2, Total Requisitos = 3, Rascunhos = 2, Aprovados = 1
      expect(find.text('3'), findsOneWidget);
      expect(find.text('2'), findsNWidgets(2));
      expect(find.text('1'), findsOneWidget);
    });
  });
}
