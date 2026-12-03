/// Modelo representativo da entidade Requisito do sistema ReqFlow.
/// REGRA ARQUITETURAL: Camada de modelo pura (DTO/Entidade), sem chamadas de rede ou lógica de UI.
class Requisito {
  final int id;
  final String titulo;
  final String? descricao;
  final String? tipo;
  final String? prioridade;
  final String status;
  final String? criterioAceitacao;
  final int projetoId;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Requisito({
    required this.id,
    required this.titulo,
    this.descricao,
    this.tipo,
    this.prioridade,
    required this.status,
    this.criterioAceitacao,
    required this.projetoId,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isAprovado => status.trim().toLowerCase() == 'aprovado';

  factory Requisito.fromJson(Map<String, dynamic> json) {
    return Requisito(
      id: json['id'] as int,
      titulo: json['titulo'] as String,
      descricao: json['descricao'] as String?,
      tipo: json['tipo'] as String?,
      prioridade: json['prioridade'] as String?,
      status: (json['status'] as String?) ?? 'Rascunho',
      criterioAceitacao: json['criterio_aceitacao'] as String?,
      projetoId: json['projeto_id'] as int,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(
        (json['updated_at'] as String?) ?? (json['created_at'] as String),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'titulo': titulo,
      'descricao': descricao,
      'tipo': tipo,
      'prioridade': prioridade,
      'status': status,
      'criterio_aceitacao': criterioAceitacao,
      'projeto_id': projetoId,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Requisito &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          titulo == other.titulo &&
          descricao == other.descricao &&
          tipo == other.tipo &&
          prioridade == other.prioridade &&
          status == other.status &&
          criterioAceitacao == other.criterioAceitacao &&
          projetoId == other.projetoId &&
          createdAt == other.createdAt &&
          updatedAt == other.updatedAt;

  @override
  int get hashCode =>
      id.hashCode ^
      titulo.hashCode ^
      descricao.hashCode ^
      tipo.hashCode ^
      prioridade.hashCode ^
      status.hashCode ^
      criterioAceitacao.hashCode ^
      projetoId.hashCode ^
      createdAt.hashCode ^
      updatedAt.hashCode;

  @override
  String toString() =>
      'Requisito(id: $id, titulo: $titulo, status: $status, projetoId: $projetoId)';
}
