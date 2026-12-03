import '../models/requisito.dart';
import '../repositories/auth_repository.dart'; // ApiException
import '../repositories/requisito_repository.dart';
import 'sessao_service.dart';

/// Serviço responsável pelas regras de negócio e orquestração de Requisitos.
/// REGRA ARQUITETURAL:
/// 1. Não faz chamadas HTTP diretas (delega para IRequisitoRepository).
/// 2. Valida o Token ativo da sessão.
/// 3. Em caso de erro 401 (Unauthorized), aciona a limpeza da sessão no SessaoService.
class RequisitoService {
  final IRequisitoRepository requisitoRepository;
  final SessaoService sessaoService;

  RequisitoService({
    required this.requisitoRepository,
    required this.sessaoService,
  });

  Future<T> _executarComToken<T>(Future<T> Function(String token) operacao) async {
    final token = sessaoService.token;
    if (token == null || token.isEmpty) {
      await sessaoService.tratarFugaSessao401();
      throw const ApiException('Sessão expirada. Faça login novamente.', 401);
    }

    try {
      return await operacao(token);
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await sessaoService.tratarFugaSessao401();
      }
      rethrow;
    }
  }

  String? _normalizarOpcional(String? valor) {
    if (valor == null) return null;
    final trimmed = valor.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Lista todos os requisitos de um projeto, opcionalmente filtrando por status na API.
  Future<List<Requisito>> listarRequisitos(
    int projetoId, {
    String? statusFiltro,
  }) async {
    if (projetoId <= 0) {
      throw const ApiException('Identificador de projeto inválido.');
    }

    return _executarComToken(
      (token) => requisitoRepository.listarRequisitos(
        token: token,
        projetoId: projetoId,
        statusFiltro: _normalizarOpcional(statusFiltro),
      ),
    );
  }

  /// Obtém detalhes de um requisito específico pelo ID.
  Future<Requisito> obterRequisito(int requisitoId) async {
    if (requisitoId <= 0) {
      throw const ApiException('Identificador de requisito inválido.');
    }

    return _executarComToken(
      (token) => requisitoRepository.obterRequisito(
        token: token,
        requisitoId: requisitoId,
      ),
    );
  }

  /// Cria um novo requisito vinculado a um projeto (POST).
  Future<Requisito> criarRequisito({
    required int projetoId,
    required String titulo,
    String? descricao,
    String? tipo,
    String? prioridade,
    String status = 'Rascunho',
    String? criterioAceitacao,
  }) async {
    if (projetoId <= 0) {
      throw const ApiException('Identificador de projeto inválido.');
    }

    final tituloLimpo = titulo.trim();
    if (tituloLimpo.isEmpty) {
      throw const ApiException('O título do requisito é obrigatório.');
    }

    return _executarComToken(
      (token) => requisitoRepository.criarRequisito(
        token: token,
        projetoId: projetoId,
        titulo: tituloLimpo,
        descricao: _normalizarOpcional(descricao),
        tipo: _normalizarOpcional(tipo),
        prioridade: _normalizarOpcional(prioridade),
        status: status.trim().isEmpty ? 'Rascunho' : status.trim(),
        criterioAceitacao: _normalizarOpcional(criterioAceitacao),
      ),
    );
  }

  /// Atualiza os dados de um requisito existente (PUT).
  Future<Requisito> atualizarRequisito({
    required int requisitoId,
    required String titulo,
    String? descricao,
    String? tipo,
    String? prioridade,
    required String status,
    String? criterioAceitacao,
  }) async {
    if (requisitoId <= 0) {
      throw const ApiException('Identificador de requisito inválido.');
    }

    final tituloLimpo = titulo.trim();
    if (tituloLimpo.isEmpty) {
      throw const ApiException('O título do requisito é obrigatório.');
    }

    return _executarComToken(
      (token) => requisitoRepository.atualizarRequisito(
        token: token,
        requisitoId: requisitoId,
        titulo: tituloLimpo,
        descricao: _normalizarOpcional(descricao),
        tipo: _normalizarOpcional(tipo),
        prioridade: _normalizarOpcional(prioridade),
        status: status.trim().isEmpty ? 'Rascunho' : status.trim(),
        criterioAceitacao: _normalizarOpcional(criterioAceitacao),
      ),
    );
  }

  /// Exclui um requisito através do seu identificador (DELETE).
  Future<void> deletarRequisito(int requisitoId) async {
    if (requisitoId <= 0) {
      throw const ApiException('Identificador de requisito inválido.');
    }

    return _executarComToken(
      (token) => requisitoRepository.deletarRequisito(
        token: token,
        requisitoId: requisitoId,
      ),
    );
  }
}
