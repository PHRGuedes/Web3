import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/projeto.dart';
import '../models/requisito.dart';
import '../repositories/auth_repository.dart';
import '../routes.dart';
import '../services/projeto_service.dart';
import '../services/requisito_service.dart';
import 'requisito_form_screen.dart';

/// Tela de Detalhes do Projeto.
/// RESTRIÇÃO ARQUITETURAL:
/// 1. A tela NUNCA faz chamadas HTTP e NUNCA manipula JSON ou Status Codes.
/// 2. Consome exclusivamente o `ProjetoService`.
/// 3. Recebe o `projetoId` como argumento da rota nomeada (`ModalRoute.of(context)!.settings.arguments`).
/// 4. Utiliza `FutureBuilder` com tratamento de estados (Carregando, Erro c/ Retry e Dados).
class ProjetoDetalhesScreen extends StatefulWidget {
  const ProjetoDetalhesScreen({super.key});

  @override
  State<ProjetoDetalhesScreen> createState() => _ProjetoDetalhesScreenState();
}

class _ProjetoDetalhesScreenState extends State<ProjetoDetalhesScreen> {
  Future<Projeto>? _futureProjeto;
  Future<List<Requisito>>? _futureRequisitos;
  int? _projetoId;
  String? _filtroStatus;

  RequisitoService? _tryReadRequisitoService() {
    try {
      return Provider.of<RequisitoService>(context, listen: false);
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_futureProjeto == null) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is int) {
        _projetoId = args;
        _recarregar();
      }
    }
  }

  bool _teveAlteracao = false;

  void _recarregar() {
    if (_projetoId != null) {
      final projetoService = context.read<ProjetoService>();
      final reqService = _tryReadRequisitoService();
      setState(() {
        _futureProjeto = Future.sync(() => projetoService.obterProjeto(_projetoId!));
        if (reqService != null) {
          _futureRequisitos = Future.sync(
            () => reqService.listarRequisitos(
              _projetoId!,
              statusFiltro: _filtroStatus,
            ),
          );
        }
      });
    }
  }

  void _recarregarRequisitos([String? novoStatus]) {
    if (_projetoId == null) return;
    final reqService = _tryReadRequisitoService();
    if (reqService == null) return;
    setState(() {
      if (novoStatus != null) {
        _filtroStatus = novoStatus.isEmpty ? null : novoStatus;
      }
      _futureRequisitos = Future.sync(
        () => reqService.listarRequisitos(
          _projetoId!,
          statusFiltro: _filtroStatus,
        ),
      );
    });
  }

  Future<void> _abrirFormRequisito(int projetoId, {Requisito? requisito}) async {
    final atualizou = await Navigator.of(context).pushNamed(
      AppRoutes.requisitoForm,
      arguments: RequisitoFormArgs(
        projetoId: projetoId,
        requisitoInicial: requisito,
      ),
    );
    if (atualizou == true) {
      _recarregarRequisitos();
    }
  }

  Future<void> _excluirRequisito(Requisito requisito) async {
    final reqService = _tryReadRequisitoService();
    if (reqService == null) return;

    final confirmou = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Confirmar Exclusão'),
          content: Text(
            'Tem certeza que deseja excluir o requisito "${requisito.titulo}"? Esta ação não pode ser desfeita.',
          ),
          actions: [
            TextButton(
              key: const Key('btn_cancelar_exclusao_requisito'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              key: const Key('btn_confirmar_exclusao_requisito'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Excluir'),
            ),
          ],
        );
      },
    );

    if (confirmou == true && mounted) {
      try {
        await reqService.deletarRequisito(requisito.id);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Requisito excluído com sucesso!'),
            backgroundColor: Color(0xFF16A34A),
            behavior: SnackBarBehavior.floating,
          ),
        );
        _recarregarRequisitos();
      } on ApiException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: const Color(0xFFDC2626),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _editarProjeto(Projeto projeto) async {
    final atualizou = await Navigator.of(context).pushNamed(
      AppRoutes.projetoForm,
      arguments: projeto,
    );
    if (atualizou == true) {
      _teveAlteracao = true;
      _recarregar();
    }
  }

  Future<void> _excluirProjeto(Projeto projeto) async {
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Confirmar Exclusão'),
          content: Text('Tem certeza que deseja excluir o projeto "${projeto.nome}"? Esta ação não pode ser desfeita.'),
          actions: [
            TextButton(
              key: const Key('btn_cancelar_exclusao_detalhes'),
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              key: const Key('btn_confirmar_exclusao_detalhes'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Excluir'),
            ),
          ],
        );
      },
    );

    if (confirmou == true && mounted) {
      try {
        await context.read<ProjetoService>().deletarProjeto(projeto.id);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Projeto excluído com sucesso!'),
            backgroundColor: Color(0xFF16A34A),
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.of(context).pop(true);
      } on ApiException catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: const Color(0xFFDC2626),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        shadowColor: Colors.black.withValues(alpha: 0.05),
        iconTheme: const IconThemeData(color: Color(0xFF0F172A)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(_teveAlteracao),
        ),
        title: const Text(
          'Detalhes do Projeto',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: _projetoId == null
            ? _buildArgumentoInvalido()
            : FutureBuilder<Projeto>(
                future: _futureProjeto,
                builder: (context, snapshot) {
                  // Estado 1: Carregando
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(
                            color: Color(0xFF1E60ED),
                          ),
                          SizedBox(height: 16),
                          Text(
                            'Carregando detalhes do projeto...',
                            style: TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  // Estado 2: Erro com opção de Tentar Novamente
                  if (snapshot.hasError) {
                    final error = snapshot.error;
                    final mensagemErro = error is ApiException
                        ? error.message
                        : 'Não foi possível carregar os detalhes do projeto.';

                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 500),
                          padding: const EdgeInsets.all(28.0),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFFEE2E2)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEE2E2),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.error_outline_rounded,
                                  color: Color(0xFFDC2626),
                                  size: 32,
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Falha ao buscar projeto',
                                style: TextStyle(
                                  color: Color(0xFF0F172A),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                mensagemErro,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 13,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 24),
                              ElevatedButton.icon(
                                onPressed: _recarregar,
                                icon: const Icon(Icons.refresh_rounded, size: 18),
                                label: const Text('Tentar de novo'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF1E60ED),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  // Estado 3: Sucesso com dados preenchidos
                  final projeto = snapshot.data!;
                  return _buildConteudoProjeto(projeto);
                },
              ),
      ),
    );
  }

  Widget _buildArgumentoInvalido() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.warning_amber_rounded, size: 48, color: Color(0xFFD97706)),
            const SizedBox(height: 16),
            const Text(
              'Projeto não identificado',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'O identificador do projeto não foi fornecido na rota.',
              style: TextStyle(color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Voltar para Projetos'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConteudoProjeto(Projeto projeto) {
    final dataFormatada =
        '${projeto.createdAt.day.toString().padLeft(2, '0')}/${projeto.createdAt.month.toString().padLeft(2, '0')}/${projeto.createdAt.year} às ${projeto.createdAt.hour.toString().padLeft(2, '0')}:${projeto.createdAt.minute.toString().padLeft(2, '0')}';

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Card do Cabeçalho Principal
              Container(
                padding: const EdgeInsets.all(24.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.folder_open_rounded,
                            color: Color(0xFF1E60ED),
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                projeto.nome,
                                style: const TextStyle(
                                  color: Color(0xFF0F172A),
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Identificador: #${projeto.id}',
                                style: const TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          key: const Key('btn_detalhes_editar_projeto'),
                          icon: const Icon(Icons.edit_outlined, color: Color(0xFF1E60ED)),
                          tooltip: 'Editar Projeto',
                          onPressed: () => _editarProjeto(projeto),
                        ),
                        IconButton(
                          key: const Key('btn_detalhes_excluir_projeto'),
                          icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFDC2626)),
                          tooltip: 'Excluir Projeto',
                          onPressed: () => _excluirProjeto(projeto),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Divider(color: Color(0xFFF1F5F9)),
                    const SizedBox(height: 16),
                    const Text(
                      'Descrição do Projeto',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF475569),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      projeto.descricao != null && projeto.descricao!.trim().isNotEmpty
                          ? projeto.descricao!
                          : 'Nenhuma descrição fornecida para este projeto.',
                      style: TextStyle(
                        fontSize: 14,
                        color: projeto.descricao != null && projeto.descricao!.trim().isNotEmpty
                            ? const Color(0xFF334155)
                            : const Color(0xFF94A3B8),
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Metadados do Projeto
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    _buildMetaRow(
                      icon: Icons.calendar_today_rounded,
                      titulo: 'Data de Criação',
                      valor: dataFormatada,
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(color: Color(0xFFF1F5F9)),
                    ),
                    _buildMetaRow(
                      icon: Icons.person_outline_rounded,
                      titulo: 'ID do Autor',
                      valor: 'Usuário #${projeto.usuarioId}',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Módulo de Gerenciamento de Requisitos do Projeto
              _buildSecaoRequisitos(projeto),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSecaoRequisitos(Projeto projeto) {
    final reqService = _tryReadRequisitoService();
    if (reqService == null) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.checklist_rounded, color: Color(0xFF1E60ED), size: 24),
                  SizedBox(width: 10),
                  Text(
                    'Requisitos do Projeto',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              ElevatedButton.icon(
                key: const Key('btn_novo_requisito'),
                onPressed: () => _abrirFormRequisito(projeto.id),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E60ED),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.add, size: 18),
                label: const Text(
                  'Novo Requisito',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Filtros de Status via API (?status=)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildFiltroChip('Todos', ''),
                const SizedBox(width: 8),
                _buildFiltroChip('Rascunho', 'Rascunho'),
                const SizedBox(width: 8),
                _buildFiltroChip('Aprovado', 'Aprovado'),
                const SizedBox(width: 8),
                _buildFiltroChip('Rejeitado', 'Rejeitado'),
              ],
            ),
          ),

          const SizedBox(height: 16),
          const Divider(color: Color(0xFFF1F5F9)),
          const SizedBox(height: 12),

          FutureBuilder<List<Requisito>>(
            future: _futureRequisitos,
            builder: (context, snapshot) {
              // Estado 1: Carregando
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: Column(
                      children: [
                        CircularProgressIndicator(color: Color(0xFF1E60ED)),
                        SizedBox(height: 12),
                        Text(
                          'Carregando requisitos do projeto...',
                          style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                );
              }

              // Estado 2: Erro com Tentar de novo
              if (snapshot.hasError) {
                final err = snapshot.error;
                final msg = err is ApiException
                    ? err.message
                    : 'Falha ao carregar requisitos do projeto.';

                return Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFCA5A5)),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626), size: 32),
                      const SizedBox(height: 8),
                      Text(
                        msg,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => _recarregarRequisitos(),
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text('Tentar de novo'),
                      ),
                    ],
                  ),
                );
              }

              final requisitos = snapshot.data ?? [];

              // Estado 3: Lista Vazia
              if (requisitos.isEmpty) {
                final temFiltro = _filtroStatus != null && _filtroStatus!.isNotEmpty;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
                  child: Column(
                    children: [
                      const Icon(Icons.assignment_outlined, color: Color(0xFF94A3B8), size: 40),
                      const SizedBox(height: 10),
                      Text(
                        temFiltro
                            ? 'Nenhum requisito com status "$_filtroStatus".'
                            : 'Nenhum requisito cadastrado neste projeto',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF334155),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        temFiltro
                            ? 'Tente limpar o filtro ou cadastrar um novo requisito.'
                            : 'Clique em "Novo Requisito" para adicionar o primeiro requisito.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                );
              }

              // Estado 4: Lista Preenchida
              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: requisitos.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) =>
                    _buildRequisitoCard(projeto.id, requisitos[index]),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFiltroChip(String label, String statusValue) {
    final selecionado = (_filtroStatus ?? '') == statusValue;
    return ChoiceChip(
      key: Key('filtro_status_${statusValue.isEmpty ? "todos" : statusValue.toLowerCase()}'),
      label: Text(label),
      selected: selecionado,
      selectedColor: const Color(0xFFDBEAFE),
      labelStyle: TextStyle(
        color: selecionado ? const Color(0xFF1E40AF) : const Color(0xFF475569),
        fontWeight: selecionado ? FontWeight.w600 : FontWeight.w500,
        fontSize: 12.5,
      ),
      onSelected: (_) => _recarregarRequisitos(statusValue),
    );
  }

  Widget _buildRequisitoCard(int projetoId, Requisito req) {
    Color statusBg = const Color(0xFFF1F5F9);
    Color statusText = const Color(0xFF334155);
    if (req.status.toLowerCase() == 'aprovado') {
      statusBg = const Color(0xFFDCFCE7);
      statusText = const Color(0xFF166534);
    } else if (req.status.toLowerCase() == 'rejeitado') {
      statusBg = const Color(0xFFFEE2E2);
      statusText = const Color(0xFF991B1B);
    }

    return Container(
      key: Key('requisito_card_${req.id}'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      req.titulo,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _buildBadge(req.status, statusBg, statusText),
                        if (req.tipo != null && req.tipo!.trim().isNotEmpty)
                          _buildBadge(
                            req.tipo!,
                            const Color(0xFFEFF6FF),
                            const Color(0xFF1E40AF),
                          ),
                        if (req.prioridade != null && req.prioridade!.trim().isNotEmpty)
                          _buildBadge(
                            'Prioridade: ${req.prioridade!}',
                            const Color(0xFFFEF3C7),
                            const Color(0xFF92400E),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                key: Key('btn_editar_requisito_${req.id}'),
                tooltip: 'Editar Requisito',
                icon: const Icon(Icons.edit_outlined, size: 20, color: Color(0xFF1E60ED)),
                onPressed: () => _abrirFormRequisito(projetoId, requisito: req),
              ),
              IconButton(
                key: Key('btn_excluir_requisito_${req.id}'),
                tooltip: 'Excluir Requisito',
                icon: const Icon(Icons.delete_outline_rounded, size: 20, color: Color(0xFFDC2626)),
                onPressed: () => _excluirRequisito(req),
              ),
            ],
          ),
          if (req.descricao != null && req.descricao!.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              req.descricao!,
              style: const TextStyle(fontSize: 13, color: Color(0xFF334155), height: 1.4),
            ),
          ],
          if (req.criterioAceitacao != null && req.criterioAceitacao!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Critério: ${req.criterioAceitacao!}',
              style: const TextStyle(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: Color(0xFF475569),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBadge(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }

  Widget _buildMetaRow({
    required IconData icon,
    required String titulo,
    required String valor,
  }) {
    return Row(
      children: [
        Icon(icon, size: 20, color: const Color(0xFF64748B)),
        const SizedBox(width: 12),
        Text(
          titulo,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Color(0xFF64748B),
          ),
        ),
        const Spacer(),
        Text(
          valor,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF0F172A),
          ),
        ),
      ],
    );
  }
}
