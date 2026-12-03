import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/requisito.dart';
import 'auth_repository.dart'; // ApiException
import 'http_helper.dart';

/// Interface abstrata do repositório de requisitos para permitir testes mockados.
abstract class IRequisitoRepository {
  Future<List<Requisito>> listarRequisitos({
    required String token,
    required int projetoId,
    String? statusFiltro,
  });

  Future<Requisito> obterRequisito({
    required String token,
    required int requisitoId,
  });

  Future<Requisito> criarRequisito({
    required String token,
    required int projetoId,
    required String titulo,
    String? descricao,
    String? tipo,
    String? prioridade,
    String status = 'Rascunho',
    String? criterioAceitacao,
  });

  Future<Requisito> atualizarRequisito({
    required String token,
    required int requisitoId,
    required String titulo,
    String? descricao,
    String? tipo,
    String? prioridade,
    required String status,
    String? criterioAceitacao,
  });

  Future<void> deletarRequisito({
    required String token,
    required int requisitoId,
  });
}

/// Implementação concreta do Repositório de Requisitos.
/// REGRA ARQUITETURAL: Esta é a ÚNICA camada autorizada a fazer chamadas HTTP para `/requisitos` e `/projetos/{id}/requisitos`.
class RequisitoRepository implements IRequisitoRepository {
  final String baseUrl;
  final http.Client client;

  RequisitoRepository({
    required this.baseUrl,
    http.Client? client,
  }) : client = client ?? http.Client();

  @override
  Future<List<Requisito>> listarRequisitos({
    required String token,
    required int projetoId,
    String? statusFiltro,
  }) async {
    final queryParams = <String, String>{};
    if (statusFiltro != null && statusFiltro.trim().isNotEmpty) {
      queryParams['status'] = statusFiltro.trim();
    }

    final baseUri = Uri.parse('$baseUrl/projetos/$projetoId/requisitos');
    final uri = queryParams.isEmpty
        ? baseUri
        : baseUri.replace(queryParameters: queryParams);

    try {
      final response = await client.get(
        uri,
        headers: buildAuthHeaders(token),
      );

      final data = processApiResponse(response);
      if (data is List) {
        return data
            .map((item) => Requisito.fromJson(item as Map<String, dynamic>))
            .toList();
      } else if (data is Map<String, dynamic> && data['data'] is List) {
        return (data['data'] as List)
            .map((item) => Requisito.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return [];
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Falha ao conectar com o serviço de requisitos: ${e.toString()}');
    }
  }

  @override
  Future<Requisito> obterRequisito({
    required String token,
    required int requisitoId,
  }) async {
    final uri = Uri.parse('$baseUrl/requisitos/$requisitoId');
    try {
      final response = await client.get(
        uri,
        headers: buildAuthHeaders(token),
      );

      final data = processApiResponse(response);
      if (data is Map<String, dynamic>) {
        return Requisito.fromJson(data);
      }
      throw const ApiException('Formato de resposta inválido ao obter requisito.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Falha ao obter detalhes do requisito: ${e.toString()}');
    }
  }

  @override
  Future<Requisito> criarRequisito({
    required String token,
    required int projetoId,
    required String titulo,
    String? descricao,
    String? tipo,
    String? prioridade,
    String status = 'Rascunho',
    String? criterioAceitacao,
  }) async {
    final uri = Uri.parse('$baseUrl/projetos/$projetoId/requisitos');
    try {
      final response = await client.post(
        uri,
        headers: buildAuthHeaders(token),
        body: jsonEncode({
          'titulo': titulo,
          'descricao': descricao,
          'tipo': tipo,
          'prioridade': prioridade,
          'status': status,
          'criterio_aceitacao': criterioAceitacao,
        }),
      );

      final data = processApiResponse(response);
      if (data is Map<String, dynamic>) {
        return Requisito.fromJson(data);
      }
      throw const ApiException('Formato de resposta inválido ao criar requisito.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Falha ao criar requisito: ${e.toString()}');
    }
  }

  @override
  Future<Requisito> atualizarRequisito({
    required String token,
    required int requisitoId,
    required String titulo,
    String? descricao,
    String? tipo,
    String? prioridade,
    required String status,
    String? criterioAceitacao,
  }) async {
    final uri = Uri.parse('$baseUrl/requisitos/$requisitoId');
    try {
      final response = await client.put(
        uri,
        headers: buildAuthHeaders(token),
        body: jsonEncode({
          'titulo': titulo,
          'descricao': descricao,
          'tipo': tipo,
          'prioridade': prioridade,
          'status': status,
          'criterio_aceitacao': criterioAceitacao,
        }),
      );

      final data = processApiResponse(response);
      if (data is Map<String, dynamic>) {
        return Requisito.fromJson(data);
      }
      throw const ApiException('Formato de resposta inválido ao atualizar requisito.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Falha ao atualizar requisito: ${e.toString()}');
    }
  }

  @override
  Future<void> deletarRequisito({
    required String token,
    required int requisitoId,
  }) async {
    final uri = Uri.parse('$baseUrl/requisitos/$requisitoId');
    try {
      final response = await client.delete(
        uri,
        headers: buildAuthHeaders(token),
      );

      processApiResponse(response);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Falha ao excluir requisito: ${e.toString()}');
    }
  }
}
