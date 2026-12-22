import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const FireworksApp());
}

class FireworksApp extends StatelessWidget {
  const FireworksApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fireworks',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: Colors.black,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFFD60A),
          onPrimary: Colors.black,
          secondary: Color(0xFFE63946),
          onSecondary: Colors.white,
          surface: Color(0xFF0F0F12),
          onSurface: Colors.white,
        ),
      ),
      home: const SorteioPage(),
    );
  }
}

class _Particle {
  double x, y, vx, vy, life, maxLife, radius;
  Color color;
  _Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.maxLife,
    required this.radius,
    required this.color,
  });
}

class _FireworksPainter extends CustomPainter {
  final List<_Particle> particles;
  _FireworksPainter(this.particles);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (final p in particles) {
      final alpha = (p.life / p.maxLife).clamp(0.0, 1.0);
      paint.color = p.color.withAlpha((alpha * 255).round());
      canvas.drawCircle(
        Offset(p.x, p.y),
        p.radius * (0.45 + 0.55 * alpha),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FireworksPainter oldDelegate) => true;
}

class SorteioPage extends StatefulWidget {
  const SorteioPage({super.key});

  @override
  State<SorteioPage> createState() => _SorteioPageState();
}

class _SorteioPageState extends State<SorteioPage>
    with SingleTickerProviderStateMixin {
  static const Color _kYellow = Color(0xFFFFD60A);
  static const Color _kRed = Color(0xFFE63946);
  static const Color _kWhite = Colors.white;
  static const Color _kPanelBg = Color(0xFF0F0F12);

  final TextEditingController _nomesCtrl = TextEditingController();
  final Random _rng = Random.secure();

  List<String> _listaOriginal = [];
  List<String> _pool = [];
  final List<String> _historico = [];
  String _destaque = 'Pronto para sortear';
  bool _removerSorteado = true;
  bool _sorteando = false;
  bool _mostrarConfig = true;
  bool _sorteioConcluido = false;
  bool _fullscreenAtivo = false;

  final List<_Particle> _particles = [];
  late final AnimationController _animCtrl;
  Timer? _burstTimer;
  Size _canvasSize = Size.zero;

  static const List<Color> _palette = [
    Color(0xFFFFD60A),
    Color(0xFFE63946),
    Color(0xFFFFFFFF),
    Color(0xFFFFBE0B),
    Color(0xFFFF2A3D),
  ];

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..addListener(_onFrame);
  }

  Future<void> _alternarFullscreen() async {
    final next = !_fullscreenAtivo;
    try {
      await SystemChrome.setEnabledSystemUIMode(
        next ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      );
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _fullscreenAtivo = next;
      if (next) {
        _mostrarConfig = false;
      }
    });
  }

  void _onFrame() {
    if (_particles.isEmpty) {
      if (_animCtrl.isAnimating) {
        _animCtrl.stop();
      }
      return;
    }

    const dt = 1 / 60;
    const gravity = 155.0;
    for (int i = _particles.length - 1; i >= 0; i--) {
      final p = _particles[i];
      p.life -= dt;
      if (p.life <= 0) {
        _particles.removeAt(i);
        continue;
      }
      p.vy += gravity * dt;
      p.vx *= 0.986;
      p.vy *= 0.986;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
    }

    if (mounted) {
      setState(() {});
    }
  }

  void _spawnBurst() {
    if (_canvasSize == Size.zero) return;
    final center = Offset(
      _canvasSize.width * (0.14 + _rng.nextDouble() * 0.72),
      _canvasSize.height * (0.14 + _rng.nextDouble() * 0.44),
    );
    final baseColor = _palette[_rng.nextInt(_palette.length)];
    final count = 85 + _rng.nextInt(40);
    for (int i = 0; i < count; i++) {
      final angle = _rng.nextDouble() * pi * 2;
      final speed = 110 + _rng.nextDouble() * 360;
      final maxLife = 1.6 + _rng.nextDouble() * 1.4;
      _particles.add(
        _Particle(
          x: center.dx,
          y: center.dy,
          vx: cos(angle) * speed,
          vy: sin(angle) * speed,
          life: maxLife,
          maxLife: maxLife,
          radius: 2.4 + _rng.nextDouble() * 3.8,
          color: i % 5 == 0 ? _kWhite : baseColor,
        ),
      );
    }

    if (!_animCtrl.isAnimating) {
      _animCtrl.repeat();
    }
  }

  void _dispararFogos() {
    _burstTimer?.cancel();
    int bursts = 0;
    _spawnBurst();
    _spawnBurst();
    _burstTimer = Timer.periodic(const Duration(milliseconds: 300), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      bursts++;
      _spawnBurst();
      if (bursts % 3 == 0) {
        _spawnBurst();
      }
      if (bursts >= 14) {
        t.cancel();
      }
    });
  }

  void _carregarLista() {
    final linhas = _nomesCtrl.text
        .split(RegExp(r'\r?\n'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (linhas.isEmpty && _listaOriginal.isNotEmpty && !_sorteioConcluido) {
      setState(() {
        _pool = List.from(_listaOriginal);
        _nomesCtrl.text = _listaOriginal.join('\n');
        _historico.clear();
        _sorteioConcluido = false;
        _destaque = '${_pool.length} nomes restaurados';
      });
      return;
    }

    setState(() {
      _listaOriginal = List.from(linhas);
      _pool = List.from(linhas);
      _historico.clear();
      _sorteioConcluido = false;
      _destaque = linhas.isEmpty
          ? 'Cole pelo menos 1 nome'
          : '${linhas.length} nomes carregados';
    });
  }

  void _criarNovoSorteio() {
    _burstTimer?.cancel();
    _particles.clear();
    _animCtrl.stop();
    setState(() {
      _listaOriginal.clear();
      _pool.clear();
      _historico.clear();
      _nomesCtrl.clear();
      _sorteioConcluido = false;
      _sorteando = false;
      _mostrarConfig = true;
      _destaque = 'Pronto para sortear';
    });
  }

  Future<void> _sortear() async {
    if (_sorteando || _sorteioConcluido) return;
    if (_pool.isEmpty) {
      _carregarLista();
      if (_pool.isEmpty) return;
    }

    setState(() => _sorteando = true);

    final ciclos = min(18, max(8, _pool.length * 2));
    for (int i = 0; i < ciclos; i++) {
      final candidato = _pool[_rng.nextInt(_pool.length)];
      setState(() => _destaque = candidato);
      await Future.delayed(Duration(milliseconds: 45 + (i * 8)));
    }

    final idx = _rng.nextInt(_pool.length);
    final vencedor = _pool[idx];
    bool zerouAgora = false;

    if (_removerSorteado) {
      _pool.removeAt(idx);
      _nomesCtrl.text = _pool.join('\n');
      if (_pool.isEmpty) {
        _nomesCtrl.clear();
        zerouAgora = true;
      }
    }

    setState(() {
      _destaque = vencedor;
      _historico.insert(0, vencedor);
      _sorteando = false;
      _sorteioConcluido = zerouAgora;
    });

    _dispararFogos();
  }

  @override
  void dispose() {
    _burstTimer?.cancel();
    _animCtrl.dispose();
    _nomesCtrl.dispose();
    super.dispose();
  }

  Widget _buildPremiadosCard(int index, {bool compact = false}) {
    final isLatest = index == 0;
    final ordem = _historico.length - index;
    return Padding(
      padding: EdgeInsets.only(bottom: compact ? 6 : 8),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 14,
          vertical: compact ? 9 : 14,
        ),
        decoration: BoxDecoration(
          color: isLatest ? _kRed.withAlpha(64) : Colors.white.withAlpha(14),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isLatest ? _kYellow : Colors.white12,
            width: isLatest ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: compact ? 28 : 38,
              height: compact ? 28 : 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isLatest ? _kYellow : _kRed,
                shape: BoxShape.circle,
              ),
              child: Text(
                '#$ordem',
                style: TextStyle(
                  fontSize: compact ? 11 : 14,
                  fontWeight: FontWeight.w900,
                  color: isLatest ? Colors.black : _kWhite,
                ),
              ),
            ),
            SizedBox(width: compact ? 10 : 14),
            Expanded(
              child: Text(
                _historico[index],
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _kWhite,
                  fontSize:
                      compact ? (isLatest ? 17 : 15) : (isLatest ? 24 : 20),
                  height: 1.15,
                  fontWeight: isLatest ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPainelCompactoPremiados() {
    return Material(
      color: _kPanelBg,
      child: Container(
        width: 280,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border(
            right: BorderSide(color: _kYellow.withAlpha(64)),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.emoji_events, color: _kYellow, size: 19),
                    SizedBox(width: 6),
                    Text(
                      'Premiados',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _kYellow,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: _kRed.withAlpha(52),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _kRed.withAlpha(154)),
                  ),
                  child: Text(
                    'Restantes: ${_pool.length}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: _kWhite,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: _historico.isEmpty
                  ? const Center(
                      child: Text(
                        'Nenhum premiado ainda',
                        style: TextStyle(color: Colors.white38, fontSize: 13),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _historico.length,
                      itemBuilder: (context, i) =>
                          _buildPremiadosCard(i, compact: true),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.f11): _alternarFullscreen,
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (_fullscreenAtivo) _alternarFullscreen();
        },
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: LayoutBuilder(
            builder: (context, constraints) {
              _canvasSize = Size(constraints.maxWidth, constraints.maxHeight);
              return Stack(
                children: [
                  Row(
                    children: [
                      if (_mostrarConfig)
                        Material(
                          color: _kPanelBg,
                          child: Container(
                            width: 380,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              border: Border(
                                right: BorderSide(
                                  color: _kYellow.withAlpha(64),
                                ),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Row(
                                  children: [
                                    Icon(Icons.group, color: _kYellow, size: 20),
                                    SizedBox(width: 8),
                                    Text(
                                      'Participantes (1 por linha)',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: _kWhite,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Expanded(
                                  flex: 2,
                                  child: TextField(
                                    controller: _nomesCtrl,
                                    maxLines: null,
                                    expands: true,
                                    textAlignVertical: TextAlignVertical.top,
                                    style: const TextStyle(
                                      color: _kWhite,
                                      fontSize: 16,
                                    ),
                                    decoration: InputDecoration(
                                      filled: true,
                                      fillColor: Colors.black,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                        borderSide: const BorderSide(
                                          color: Colors.white24,
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                        borderSide: const BorderSide(
                                          color: Colors.white24,
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                        borderSide: const BorderSide(
                                          color: _kYellow,
                                          width: 1.5,
                                        ),
                                      ),
                                      hintText:
                                          'Participante 1\nParticipante 2\nParticipante 3',
                                      hintStyle: const TextStyle(
                                        color: Colors.white38,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                FilledButton(
                                  onPressed: _carregarLista,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: _kRed,
                                    foregroundColor: _kWhite,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: const Text(
                                    'Carregar / Resetar lista',
                                    style: TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: const Text(
                                    'Remover após sortear',
                                    style: TextStyle(color: _kWhite),
                                  ),
                                  value: _removerSorteado,
                                  onChanged: (v) =>
                                      setState(() => _removerSorteado = v),
                                ),
                                const Divider(color: Colors.white24),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Row(
                                      children: [
                                        Icon(
                                          Icons.emoji_events,
                                          color: _kYellow,
                                          size: 20,
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          'Premiados',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: _kYellow,
                                            fontSize: 15,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _kRed.withAlpha(52),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: _kRed.withAlpha(154),
                                        ),
                                      ),
                                      child: Text(
                                        '${_historico.length} • Restantes: ${_pool.length}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: _kWhite,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Expanded(
                                  flex: 3,
                                  child: _historico.isEmpty
                                      ? const Center(
                                          child: Text(
                                            'Nenhum premiado ainda',
                                            style: TextStyle(
                                              color: Colors.white38,
                                              fontSize: 14,
                                            ),
                                          ),
                                        )
                                      : ListView.builder(
                                          itemCount: _historico.length,
                                          itemBuilder: (context, i) =>
                                              _buildPremiadosCard(i),
                                        ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        _buildPainelCompactoPremiados(),
                      Expanded(
                        child: Container(
                          color: Colors.black,
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      IconButton.filled(
                                        tooltip:
                                            'Ocultar/mostrar painel do operador',
                                        style: IconButton.styleFrom(
                                          backgroundColor:
                                              Colors.white.withAlpha(26),
                                          foregroundColor: _kYellow,
                                        ),
                                        onPressed: () => setState(
                                          () => _mostrarConfig = !_mostrarConfig,
                                        ),
                                        icon: Icon(
                                          _mostrarConfig
                                              ? Icons.view_sidebar_outlined
                                              : Icons.settings,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      IconButton.filled(
                                        tooltip:
                                            'Modo apresentação / tela cheia (F11 / Esc)',
                                        style: IconButton.styleFrom(
                                          backgroundColor:
                                              Colors.white.withAlpha(26),
                                          foregroundColor: _kYellow,
                                        ),
                                        onPressed: _alternarFullscreen,
                                        icon: Icon(
                                          _fullscreenAtivo
                                              ? Icons.fullscreen_exit
                                              : Icons.fullscreen,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withAlpha(20),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: _kYellow.withAlpha(102),
                                      ),
                                    ),
                                    child: Text(
                                      'Restantes: ${_pool.length}',
                                      style: const TextStyle(
                                        color: _kYellow,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Expanded(
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: AnimatedSwitcher(
                                        duration:
                                            const Duration(milliseconds: 180),
                                        child: Text(
                                          _destaque,
                                          key: ValueKey(_destaque),
                                          maxLines: 2,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 72,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1.4,
                                            color: _sorteando
                                                ? _kYellow
                                                : _kWhite,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                height: 66,
                                width: _sorteioConcluido ? 350 : 290,
                                child: _sorteioConcluido
                                    ? FilledButton(
                                        onPressed: _criarNovoSorteio,
                                        style: FilledButton.styleFrom(
                                          backgroundColor: _kRed,
                                          foregroundColor: _kWhite,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                        ),
                                        child: const Text(
                                          'CRIAR NOVO SORTEIO',
                                          style: TextStyle(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.8,
                                          ),
                                        ),
                                      )
                                    : FilledButton(
                                        onPressed: _sorteando ? null : _sortear,
                                        style: FilledButton.styleFrom(
                                          backgroundColor: _kYellow,
                                          foregroundColor: Colors.black,
                                          disabledBackgroundColor: _kRed,
                                          disabledForegroundColor: _kWhite,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                          ),
                                        ),
                                        child: Text(
                                          _sorteando
                                              ? 'SORTEANDO...'
                                              : 'SORTEAR',
                                          style: const TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1.2,
                                          ),
                                        ),
                                      ),
                              ),
                              const SizedBox(height: 12),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_particles.isNotEmpty)
                    IgnorePointer(
                      child: CustomPaint(
                        size: _canvasSize,
                        painter: _FireworksPainter(_particles),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
