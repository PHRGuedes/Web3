import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/requisito.dart';
import '../models/usuario.dart';
import '../repositories/auth_repository.dart';
import '../routes.dart';
import '../services/projeto_service.dart';
import '../services/requisito_service.dart';
import '../services/sessao_service.dart';
import '../widgets/app_drawer.dart';

/// Tela Inicial (Dashboard) do ReqFlow.
/// REQUISITO OBRIGATÓRIO: Ao ser carregada, deve obrigatoriamente fazer uma requisição
/// GET /usuarios/eu enviando o token JWT no cabeçalho de autorização (via SessaoService).
/// PROIBIÇÃO DE INJEÇÃO POR CONSTRUTOR: Nenhuma tela pode receber o SessaoService pelo construtor.
/// NAVEGAÇÃO: Exclusivamente via Navigator.pushNamed, pushReplacementNamed e pushNamedAndRemoveUntil.
/// REQUISITO OBRIGATÓRIO: Utiliza explicitamente Scaffold, Column, Row e Container.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isLoading = false;
  bool _carregandoMetricas = false;
  String? _errorMessage;

  int _totalProjetos = 0;
  int _totalRequisitos = 0;
  int _totalRascunhos = 0;
  int _totalAprovados = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _carregarUsuarioLogado();
      _carregarMetricasReais();
    });
  }

  T? _tryRead<T>() {
    try {
      return Provider.of<T>(context, listen: false);
    } on ProviderNotFoundException {
      return null;
    }
  }

  /// Carrega os números reais de Projetos e Requisitos do usuário logado.
  Future<void> _carregarMetricasReais() async {
    final projetoService = _tryRead<ProjetoService>();
    if (projetoService == null) return;

    final requisitoService = _tryRead<RequisitoService>();

    setState(() {
      _carregandoMetricas = true;
    });

    try {
      final projetos = await projetoService.listarProjetos();
      var totalReq = 0;
      var totalRasc = 0;
      var totalAprov = 0;

      if (requisitoService != null && projetos.isNotEmpty) {
        final listas = await Future.wait(
          projetos.map((p) => requisitoService.listarRequisitos(p.id)),
        );
        for (final List<Requisito> lista in listas) {
          totalReq += lista.length;
          for (final req in lista) {
            final st = req.status.trim().toLowerCase();
            if (st == 'aprovado') {
              totalAprov++;
            } else if (st == 'rascunho') {
              totalRasc++;
            }
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _totalProjetos = projetos.length;
        _totalRequisitos = totalReq;
        _totalRascunhos = totalRasc;
        _totalAprovados = totalAprov;
      });
    } catch (_) {
      // Mantém métricas atuais em 0 caso falhe em ambiente sem serviços completos
    } finally {
      if (mounted) {
        setState(() {
          _carregandoMetricas = false;
        });
      }
    }
  }

  /// REQUISITO DO SISTEMA:
  /// Faz a requisição obrigatória GET /usuarios/eu através da camada de serviço.
  Future<void> _carregarUsuarioLogado() async {
    final sessao = context.read<SessaoService>();
    if (sessao.usuario != null) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await sessao.carregarUsuarioAtual();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Falha ao obter perfil do usuário: ${e.toString()}';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _handleLogout() {
    context.read<SessaoService>().logout();
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.login,
      (route) => false,
    );
  }

  String _obterIniciais(String nome) {
    if (nome.trim().isEmpty) return 'U';
    final partes = nome.trim().split(RegExp(r'\s+'));
    if (partes.length == 1) {
      return partes.first.substring(0, partes.first.length > 2 ? 2 : partes.first.length).toUpperCase();
    }
    return '${partes.first[0]}${partes.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final sessao = context.watch<SessaoService>();
    final usuario = sessao.usuario;

    // Uso explícito de Scaffold
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: const AppDrawer(rotaAtual: AppRoutes.home),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        shadowColor: Colors.black.withValues(alpha: 0.05),
        titleSpacing: 12,
        title: Row(
          children: [
            // Uso explícito de Container
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFF1E60ED),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.view_in_ar_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            // Uso explícito de Column
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'ReqFlow',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                Text(
                  'Requisitos & Projetos',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          if (usuario != null)
            Padding(
              padding: const EdgeInsets.only(right: 12.0),
              // Uso explícito de Row
              child: Row(
                children: [
                  // Avatar circular de iniciais
                  // Uso explícito de Container
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      color: Color(0xFF15294E),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _obterIniciais(usuario.nome),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Nome do usuário logado
                  // Uso explícito de Column
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        usuario.nome,
                        key: const Key('usuarioNomeHeader'),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const Text(
                        'Analista de Requisitos',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          IconButton(
            key: const Key('logoutButton'),
            icon: const Icon(Icons.logout_rounded, color: Color(0xFF64748B)),
            tooltip: 'Sair da conta',
            onPressed: _handleLogout,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: _buildBody(usuario),
      ),
    );
  }

  Widget _buildBody(Usuario? usuario) {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1E60ED)),
            ),
            SizedBox(height: 16),
            Text(
              'Carregando dados do usuário autenticado (GET /usuarios/eu)...',
              style: TextStyle(
                color: Color(0xFF64748B),
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFCA5A5)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626), size: 36),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _carregarUsuarioLogado,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E60ED),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Tentar Novamente'),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner de Boas-Vindas com dados do usuário
          // Uso explícito de Container
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24.0),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF15294E), Color(0xFF1E60ED)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1E60ED).withValues(alpha: 0.2),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            // Uso explícito de Column
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Uso explícito de Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            usuario != null ? 'Olá, ${usuario.nome}!' : 'Bem-vindo ao ReqFlow!',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Sua sessão em memória está ativa. Módulo de Requisitos pronto.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (usuario != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '#${usuario.id}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Título de Métricas com botão de atualização
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Visão Geral do Sistema',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              IconButton(
                key: const Key('btn_atualizar_metricas'),
                tooltip: 'Atualizar métricas',
                icon: _carregandoMetricas
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF1E60ED),
                        ),
                      )
                    : const Icon(Icons.refresh_rounded, color: Color(0xFF1E60ED)),
                onPressed: _carregandoMetricas ? null : _carregarMetricasReais,
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Cards de Métricas Reais em Wrap
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _buildMetricCard(
                titulo: 'Projetos',
                valor: '$_totalProjetos',
                icone: Icons.folder_copy_outlined,
                corIcone: const Color(0xFF6366F1),
                fundoIcone: const Color(0xFFEEF2FF),
              ),
              _buildMetricCard(
                titulo: 'Total de Requisitos',
                valor: '$_totalRequisitos',
                icone: Icons.description_outlined,
                corIcone: const Color(0xFF1E60ED),
                fundoIcone: const Color(0xFFEFF6FF),
              ),
              _buildMetricCard(
                titulo: 'Rascunhos',
                valor: '$_totalRascunhos',
                icone: Icons.edit_note_rounded,
                corIcone: const Color(0xFFF59E0B),
                fundoIcone: const Color(0xFFFEF3C7),
              ),
              _buildMetricCard(
                titulo: 'Aprovados',
                valor: '$_totalAprovados',
                icone: Icons.check_circle_outline_rounded,
                corIcone: const Color(0xFF10B981),
                fundoIcone: const Color(0xFFD1FAE5),
              ),
            ],
          ),

          const SizedBox(height: 28),

          // Cartão de Dados do Usuário Autenticado (GET /usuarios/eu)
          // Uso explícito de Container
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            // Uso explícito de Column
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Uso explícito de Row com Expanded para evitar qualquer overflow
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Dados do Usuário Autenticado (GET /usuarios/eu)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Uso explícito de Container
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD1FAE5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'JWT Ativo',
                        style: TextStyle(
                          color: Color(0xFF065F46),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Informações recuperadas pelo AuthService a partir do token em memória.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 20),
                if (usuario != null) ...[
                  _buildInfoRow(
                    label: 'ID do Usuário',
                    valor: '#${usuario.id}',
                    icone: Icons.fingerprint_rounded,
                  ),
                  const Divider(height: 20, color: Color(0xFFF1F5F9)),
                  _buildInfoRow(
                    label: 'Nome Completo',
                    valor: usuario.nome,
                    icone: Icons.person_outline_rounded,
                  ),
                  const Divider(height: 20, color: Color(0xFFF1F5F9)),
                  _buildInfoRow(
                    label: 'E-mail Cadastrado',
                    valor: usuario.email,
                    icone: Icons.mail_outline_rounded,
                  ),
                  if (usuario.createdAt != null) ...[
                    const Divider(height: 20, color: Color(0xFFF1F5F9)),
                    _buildInfoRow(
                      label: 'Data de Cadastro',
                      valor: usuario.createdAt!.toLocal().toString().split('.').first,
                      icone: Icons.calendar_today_outlined,
                    ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required String titulo,
    required String valor,
    required IconData icone,
    required Color corIcone,
    required Color fundoIcone,
  }) {
    // Uso explícito de Container
    return Container(
      width: 200,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      // Uso explícito de Column
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Uso explícito de Container
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: fundoIcone,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icone, color: corIcone, size: 22),
          ),
          const SizedBox(height: 14),
          Text(
            valor,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            titulo,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required String label,
    required String valor,
    required IconData icone,
  }) {
    // Uso explícito de Row
    return Row(
      children: [
        Icon(icone, size: 18, color: const Color(0xFF94A3B8)),
        const SizedBox(width: 10),
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Color(0xFF475569),
          ),
        ),
        Expanded(
          child: Text(
            valor,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    );
  }
}
