import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/projeto.dart';
import 'auth_repository.dart'; // Reutiliza ApiException
import 'http_helper.dart';

/// Interface abstrata do repositório de projetos para permitir testes unitários mockados.
abstract class IProjetoRepository {
  Future<List<Projeto>> listarProjetos({required String token, String? searchNome});
  Future<Projeto> obterProjeto({required String token, required int projetoId});
  Future<Projeto> criarProjeto({
    required String token,
    required String nome,
    String? descricao,
  });
  Future<Projeto> atualizarProjeto({
    required String token,
    required int projetoId,
    required String nome,
    String? descricao,
  });
  Future<void> deletarProjeto({
    required String token,
    required int projetoId,
  });
}

/// Implementação concreta do Repositório de Projetos.
/// REGRA ARQUITETURAL: Esta é a ÚNICA camada autorizada a fazer chamadas HTTP para o recurso `/projetos`.
class ProjetoRepository implements IProjetoRepository {
  final String baseUrl;
  final http.Client client;

  ProjetoRepository({
    required this.baseUrl,
    http.Client? client,
  }) : client = client ?? http.Client();

  @override
  Future<List<Projeto>> listarProjetos({required String token, String? searchNome}) async {
    final queryParams = <String, String>{};
    if (searchNome != null && searchNome.trim().isNotEmpty) {
      queryParams['nome'] = searchNome.trim();
    }

    final baseUri = Uri.parse('$baseUrl/projetos/');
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
            .map((item) => Projeto.fromJson(item as Map<String, dynamic>))
            .toList();
      } else if (data is Map<String, dynamic> && data['data'] is List) {
        return (data['data'] as List)
            .map((item) => Projeto.fromJson(item as Map<String, dynamic>))
            .toList();
      }
      return [];
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Falha ao conectar com o serviço de projetos: ${e.toString()}');
    }
  }

  @override
  Future<Projeto> obterProjeto({required String token, required int projetoId}) async {
    final uri = Uri.parse('$baseUrl/projetos/$projetoId');
    try {
      final response = await client.get(
        uri,
        headers: buildAuthHeaders(token),
      );

      final data = processApiResponse(response);
      if (data is Map<String, dynamic>) {
        return Projeto.fromJson(data);
      }
      throw const ApiException('Formato de resposta inválido ao obter projeto.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Falha ao obter detalhes do projeto: ${e.toString()}');
    }
  }

  @override
  Future<Projeto> criarProjeto({
    required String token,
    required String nome,
    String? descricao,
  }) async {
    final uri = Uri.parse('$baseUrl/projetos/');
    try {
      final response = await client.post(
        uri,
        headers: buildAuthHeaders(token),
        body: jsonEncode({
          'nome': nome,
          'descricao': descricao,
        }),
      );

      final data = processApiResponse(response);
      if (data is Map<String, dynamic>) {
        return Projeto.fromJson(data);
      }
      throw const ApiException('Formato de resposta inválido ao criar projeto.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Falha ao criar projeto: ${e.toString()}');
    }
  }

  @override
  Future<Projeto> atualizarProjeto({
    required String token,
    required int projetoId,
    required String nome,
    String? descricao,
  }) async {
    final uri = Uri.parse('$baseUrl/projetos/$projetoId');
    try {
      final response = await client.patch(
        uri,
        headers: buildAuthHeaders(token),
        body: jsonEncode({
          'nome': nome,
          'descricao': descricao,
        }),
      );

      final data = processApiResponse(response);
      if (data is Map<String, dynamic>) {
        return Projeto.fromJson(data);
      }
      throw const ApiException('Formato de resposta inválido ao atualizar projeto.');
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Falha ao atualizar projeto: ${e.toString()}');
    }
  }

  @override
  Future<void> deletarProjeto({
    required String token,
    required int projetoId,
  }) async {
    final uri = Uri.parse('$baseUrl/projetos/$projetoId');
    try {
      final response = await client.delete(
        uri,
        headers: buildAuthHeaders(token),
      );

      processApiResponse(response);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException('Falha ao excluir projeto: ${e.toString()}');
    }
  }
}
