import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../../lib/models/requisito.dart';
import '../../lib/repositories/auth_repository.dart';
import '../../lib/repositories/requisito_repository.dart';
import '../../lib/services/requisito_service.dart';
import '../../lib/services/sessao_service.dart';

class MockRequisitoRepository extends Mock implements IRequisitoRepository {}
class MockSessaoService extends Mock implements SessaoService {}

void main() {
  late MockRequisitoRepository mockRepo;
  late MockSessaoService mockSessao;
  late RequisitoService service;

  setUp(() {
    mockRepo = MockRequisitoRepository();
    mockSessao = MockSessaoService();
    service = RequisitoService(
      requisitoRepository: mockRepo,
      sessaoService: mockSessao,
    );
  });

  group('RequisitoService Unit Tests', () {
    test('listarRequisitos envia token e filtro de status ao repositório', () async {
      when(() => mockSessao.token).thenReturn('jwt_valido');
      when(() => mockRepo.listarRequisitos(
            token: 'jwt_valido',
            projetoId: 5,
            statusFiltro: 'Aprovado',
          )).thenAnswer((_) async => [
            Requisito(
              id: 1,
              titulo: 'RF01',
              status: 'Aprovado',
              projetoId: 5,
              createdAt: DateTime(2026, 12, 3),
              updatedAt: DateTime(2026, 12, 3),
            ),
          ]);

      final res = await service.listarRequisitos(5, statusFiltro: ' Aprovado ');

      expect(res.length, 1);
      expect(res.first.status, 'Aprovado');
      verify(() => mockRepo.listarRequisitos(
            token: 'jwt_valido',
            projetoId: 5,
            statusFiltro: 'Aprovado',
          )).called(1);
    });

    test('criarRequisito sem token aciona tratarFugaSessao401 e lança 401', () async {
      when(() => mockSessao.token).thenReturn(null);
      when(() => mockSessao.tratarFugaSessao401()).thenAnswer((_) async {});

      expect(
        () => service.criarRequisito(projetoId: 5, titulo: 'RF01'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );

      verify(() => mockSessao.tratarFugaSessao401()).called(1);
    });

    test('deletarRequisito aciona tratarFugaSessao401 se API responder 401', () async {
      when(() => mockSessao.token).thenReturn('jwt_expirado');
      when(() => mockSessao.tratarFugaSessao401()).thenAnswer((_) async {});
      when(() => mockRepo.deletarRequisito(token: 'jwt_expirado', requisitoId: 9))
          .thenThrow(const ApiException('Token inválido', 401));

      await expectLater(
        () => service.deletarRequisito(9),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 401)),
      );

      verify(() => mockSessao.tratarFugaSessao401()).called(1);
    });
  });
}
