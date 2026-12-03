import 'dart:convert';
import 'package:http/http.dart' as http;
import 'auth_repository.dart'; // ApiException

/// Constrói cabeçalhos JSON autenticados com JWT Bearer.
Map<String, String> buildAuthHeaders(String token) => {
      'Content-Type': 'application/json; charset=UTF-8',
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
    };

/// Processa respostas HTTP da API FastAPI e converte falhas em [ApiException]
/// preservando a mensagem exata retornada pelo servidor.
dynamic processApiResponse(http.Response response) {
  dynamic body;
  if (response.body.isNotEmpty) {
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      try {
        body = jsonDecode(response.body);
      } catch (_) {
        body = {'mensagem': response.body};
      }
    } catch (_) {
      body = {'mensagem': response.body};
    }
  }

  if (response.statusCode >= 200 && response.statusCode < 300) {
    return body;
  }

  String errorMessage = 'Erro ao processar requisição (${response.statusCode})';

  if (body is Map<String, dynamic>) {
    if (body.containsKey('detalhes') &&
        body['detalhes'] is List &&
        (body['detalhes'] as List).isNotEmpty) {
      final firstDet = (body['detalhes'] as List).first;
      if (firstDet is Map && firstDet.containsKey('mensagem')) {
        errorMessage = firstDet['mensagem'].toString();
      } else if (body.containsKey('mensagem')) {
        errorMessage = body['mensagem'].toString();
      }
    } else if (body.containsKey('mensagem')) {
      errorMessage = body['mensagem'].toString();
    } else if (body.containsKey('detail')) {
      final detail = body['detail'];
      if (detail is String) {
        errorMessage = detail;
      } else if (detail is List && detail.isNotEmpty) {
        final first = detail.first;
        if (first is Map && first.containsKey('msg')) {
          errorMessage = first['msg'].toString();
        } else {
          errorMessage = detail.toString();
        }
      }
    } else if (body.containsKey('erro')) {
      errorMessage = body['erro'].toString();
    }
  }

  throw ApiException(errorMessage, response.statusCode);
}
