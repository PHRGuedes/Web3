import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/requisito.dart';
import '../repositories/auth_repository.dart'; // ApiException
import '../services/requisito_service.dart';

/// Argumentos aceitos pela rota nomeada `AppRoutes.requisitoForm`.
class RequisitoFormArgs {
  final int projetoId;
  final Requisito? requisitoInicial;

  const RequisitoFormArgs({
    required this.projetoId,
    this.requisitoInicial,
  });
}

/// Tela única para Criação e Edição de Requisitos de um Projeto do sistema ReqFlow.
/// RESTRIÇÕES ARQUITETURAIS:
/// 1. A tela NUNCA faz chamadas HTTP diretamente nem manipula JSON ou status codes.
/// 2. Consome exclusivamente o `RequisitoService` via Provider (`context.read<RequisitoService>()`).
/// 3. Utiliza Form, TextFormField e DropdownButtonFormField com validator antes de enviar.
/// 4. Exibe mensagens da API (ex: RN02 e RN03) na tela e MANTÉM o formulário aberto em caso de recusa.
/// 5. Ao salvar com sucesso, fecha a tela com `Navigator.pop(context, true)` para atualizar a lista.
class RequisitoFormScreen extends StatefulWidget {
  final int? projetoIdInicial;
  final Requisito? requisitoInicial;

  const RequisitoFormScreen({
    super.key,
    this.projetoIdInicial,
    this.requisitoInicial,
  });

  @override
  State<RequisitoFormScreen> createState() => _RequisitoFormScreenState();
}

class _RequisitoFormScreenState extends State<RequisitoFormScreen> {
  static const List<String> _tiposDisponiveis = ['Funcional', 'Não-Funcional'];
  static const List<String> _prioridadesDisponiveis = ['Alta', 'Média', 'Baixa'];
  static const List<String> _statusDisponiveis = ['Rascunho', 'Aprovado', 'Rejeitado'];

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _tituloController = TextEditingController();
  final TextEditingController _descricaoController = TextEditingController();
  final TextEditingController _criterioController = TextEditingController();

  String? _tipoSelecionado;
  String? _prioridadeSelecionada;
  String _statusSelecionado = 'Rascunho';

  bool _isLoading = false;
  bool _initialized = false;
  int? _projetoId;
  int? _requisitoId;
  String? _apiErrorMessage;

  bool get _isEditing => _requisitoId != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;

      final routeArgs = ModalRoute.of(context)?.settings.arguments;
      Requisito? req = widget.requisitoInicial;
      int? projId = widget.projetoIdInicial;

      if (routeArgs is RequisitoFormArgs) {
        projId ??= routeArgs.projetoId;
        req ??= routeArgs.requisitoInicial;
      } else if (routeArgs is int) {
        projId ??= routeArgs;
      } else if (routeArgs is Requisito) {
        req ??= routeArgs;
        projId ??= routeArgs.projetoId;
      }

      _projetoId = projId ?? req?.projetoId;

      if (req != null) {
        _requisitoId = req.id;
        _tituloController.text = req.titulo;
        _descricaoController.text = req.descricao ?? '';
        _criterioController.text = req.criterioAceitacao ?? '';
        _tipoSelecionado = _tiposDisponiveis.contains(req.tipo) ? req.tipo : null;
        _prioridadeSelecionada =
            _prioridadesDisponiveis.contains(req.prioridade) ? req.prioridade : null;
        _statusSelecionado =
            _statusDisponiveis.contains(req.status) ? req.status : 'Rascunho';
      }
    }
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _descricaoController.dispose();
    _criterioController.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    setState(() {
      _apiErrorMessage = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_projetoId == null) {
      setState(() {
        _apiErrorMessage = 'Projeto não identificado para vincular o requisito.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final titulo = _tituloController.text.trim();
    final descricao = _descricaoController.text.trim();
    final criterio = _criterioController.text.trim();

    try {
      final service = context.read<RequisitoService>();

      if (_isEditing) {
        await service.atualizarRequisito(
          requisitoId: _requisitoId!,
          titulo: titulo,
          descricao: descricao.isEmpty ? null : descricao,
          tipo: _tipoSelecionado,
          prioridade: _prioridadeSelecionada,
          status: _statusSelecionado,
          criterioAceitacao: criterio.isEmpty ? null : criterio,
        );
      } else {
        await service.criarRequisito(
          projetoId: _projetoId!,
          titulo: titulo,
          descricao: descricao.isEmpty ? null : descricao,
          tipo: _tipoSelecionado,
          prioridade: _prioridadeSelecionada,
          status: _statusSelecionado,
          criterioAceitacao: criterio.isEmpty ? null : criterio,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Requisito atualizado com sucesso!'
                : 'Requisito criado com sucesso!',
          ),
          backgroundColor: const Color(0xFF16A34A),
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _apiErrorMessage = e.message;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _apiErrorMessage = 'Ocorreu um erro inesperado: ${e.toString()}';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_apiErrorMessage!),
          backgroundColor: const Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tituloTela = _isEditing ? 'Editar Requisito' : 'Novo Requisito';
    final textoBotao = _isEditing ? 'Salvar Alterações' : 'Criar Requisito';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        shadowColor: Colors.black.withValues(alpha: 0.05),
        iconTheme: const IconThemeData(color: Color(0xFF0F172A)),
        title: Text(
          tituloTela,
          style: const TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Container(
                padding: const EdgeInsets.all(28.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              _isEditing ? Icons.edit_note_rounded : Icons.playlist_add_rounded,
                              color: const Color(0xFF1E60ED),
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tituloTela,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _isEditing
                                      ? 'Atualize as especificações do requisito #$_requisitoId'
                                      : 'Cadastre um requisito funcional ou não-funcional para o projeto',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),
                      const Divider(color: Color(0xFFF1F5F9)),
                      const SizedBox(height: 20),

                      if (_apiErrorMessage != null) ...[
                        Container(
                          key: const Key('banner_erro_api_requisito'),
                          padding: const EdgeInsets.all(14),
                          margin: const EdgeInsets.only(bottom: 20),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFFCA5A5)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: Color(0xFFDC2626),
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _apiErrorMessage!,
                                  style: const TextStyle(
                                    color: Color(0xFF991B1B),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // Título
                      const Text(
                        'Título do Requisito *',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF334155),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        key: const Key('campo_titulo_requisito'),
                        controller: _tituloController,
                        enabled: !_isLoading,
                        maxLength: 150,
                        decoration: const InputDecoration(
                          hintText: 'Ex: RF01 - Autenticação com JWT',
                          prefixIcon: Icon(Icons.title_rounded, color: Color(0xFF64748B)),
                        ),
                        validator: (value) {
                          final texto = value?.trim() ?? '';
                          if (texto.isEmpty) {
                            return 'O título do requisito é obrigatório.';
                          }
                          if (texto.length < 2) {
                            return 'O título deve ter pelo menos 2 caracteres.';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      // Tipo e Prioridade lado a lado em telas largas ou empilhados
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Tipo',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF334155),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  key: const Key('campo_tipo_requisito'),
                                  initialValue: _tipoSelecionado,
                                  decoration: const InputDecoration(
                                    hintText: 'Selecione',
                                  ),
                                  items: [
                                    const DropdownMenuItem<String>(
                                      value: null,
                                      child: Text('Não definido'),
                                    ),
                                    ..._tiposDisponiveis.map(
                                      (tipo) => DropdownMenuItem<String>(
                                        value: tipo,
                                        child: Text(tipo),
                                      ),
                                    ),
                                  ],
                                  onChanged: _isLoading
                                      ? null
                                      : (val) => setState(() => _tipoSelecionado = val),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Prioridade',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF334155),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  key: const Key('campo_prioridade_requisito'),
                                  initialValue: _prioridadeSelecionada,
                                  decoration: const InputDecoration(
                                    hintText: 'Selecione',
                                  ),
                                  items: [
                                    const DropdownMenuItem<String>(
                                      value: null,
                                      child: Text('Não definida'),
                                    ),
                                    ..._prioridadesDisponiveis.map(
                                      (p) => DropdownMenuItem<String>(
                                        value: p,
                                        child: Text(p),
                                      ),
                                    ),
                                  ],
                                  onChanged: _isLoading
                                      ? null
                                      : (val) => setState(() => _prioridadeSelecionada = val),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Status
                      const Text(
                        'Status',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF334155),
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        key: const Key('campo_status_requisito'),
                        initialValue: _statusSelecionado,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.flag_outlined, color: Color(0xFF64748B)),
                        ),
                        items: _statusDisponiveis
                            .map(
                              (s) => DropdownMenuItem<String>(
                                value: s,
                                child: Text(s),
                              ),
                            )
                            .toList(),
                        onChanged: _isLoading
                            ? null
                            : (val) {
                                if (val != null) {
                                  setState(() => _statusSelecionado = val);
                                }
                              },
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Obs.: Para salvar como "Aprovado", todos os campos (tipo, prioridade, descrição e critério) devem estar preenchidos (RN03).',
                        style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                      ),

                      const SizedBox(height: 18),

                      // Descrição
                      const Text(
                        'Descrição',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF334155),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        key: const Key('campo_descricao_requisito'),
                        controller: _descricaoController,
                        enabled: !_isLoading,
                        maxLines: 3,
                        maxLength: 2000,
                        decoration: const InputDecoration(
                          hintText: 'Descreva o comportamento esperado para este requisito...',
                          alignLabelWithHint: true,
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Critério de Aceitação
                      const Text(
                        'Critério de Aceitação',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF334155),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        key: const Key('campo_criterio_requisito'),
                        controller: _criterioController,
                        enabled: !_isLoading,
                        maxLines: 3,
                        maxLength: 2000,
                        decoration: const InputDecoration(
                          hintText: 'Ex: Dado um usuário válido, quando informar senha correta, deve receber JWT 200 OK...',
                          alignLabelWithHint: true,
                        ),
                      ),

                      const SizedBox(height: 24),

                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              key: const Key('btn_cancelar_requisito'),
                              onPressed: _isLoading ? null : () => Navigator.of(context).pop(false),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                foregroundColor: const Color(0xFF475569),
                                side: const BorderSide(color: Color(0xFFCBD5E1)),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: const Text(
                                'Cancelar',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton.icon(
                              key: const Key('btn_salvar_requisito'),
                              onPressed: _isLoading ? null : _salvar,
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                backgroundColor: const Color(0xFF1E60ED),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: _isLoading
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.save_rounded, size: 20),
                              label: Text(
                                _isLoading ? 'Salvando...' : textoBotao,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
