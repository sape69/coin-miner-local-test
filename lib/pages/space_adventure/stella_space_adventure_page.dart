import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A lightweight arcade mini-game built with Flutter only.
class StellaSpaceAdventurePage extends StatefulWidget {
  final String languageCode;

  const StellaSpaceAdventurePage({
    super.key,
    required this.languageCode,
  });

  @override
  State<StellaSpaceAdventurePage> createState() =>
      _StellaSpaceAdventurePageState();
}

class _StellaSpaceAdventurePageState extends State<StellaSpaceAdventurePage>
    with SingleTickerProviderStateMixin {
  static const Color _background = Color(0xFF120B24);
  static const Color _purple = Color(0xFFB58CFF);
  static const Color _pink = Color(0xFFFFB7E8);
  static const Color _gold = Color(0xFFFFD166);

  late final AnimationController _ticker;
  final Stopwatch _clock = Stopwatch();
  final math.Random _random = math.Random();
  final List<_SpaceObject> _objects = <_SpaceObject>[];

  double _playerY = 0.5;
  double _elapsed = 0;
  double _spawnTimer = 0;
  double _lastTick = 0;
  double? _lastPointerY;
  int _score = 0;
  int _stars = 0;
  bool _playing = false;
  bool _gameOver = false;

  bool get _isFinnish => widget.languageCode.toLowerCase().startsWith('fi');

  String _text(String fi, String en) => _isFinnish ? fi : en;

  @override
  void initState() {
    super.initState();
    _ticker = AnimationController(
      vsync: this,
      duration: const Duration(days: 1),
    )..addListener(_onTick);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.stop();
    super.dispose();
  }

  void _startGame() {
    setState(() {
      _objects.clear();
      _playerY = 0.5;
      _elapsed = 0;
      _spawnTimer = 0;
      _lastTick = 0;
      _lastPointerY = null;
      _score = 0;
      _stars = 0;
      _gameOver = false;
      _playing = true;
    });

    _clock
      ..reset()
      ..start();
    _ticker.repeat();
  }

  void _onTick() {
    if (!_playing || !mounted) return;

    final double now = _clock.elapsedMicroseconds / 1000000.0;
    final double dt =
        (_lastTick == 0 ? 0 : now - _lastTick).clamp(0.0, 0.05).toDouble();
    _lastTick = now;
    if (dt <= 0) return;

    _elapsed += dt;
    _spawnTimer += dt;

    final double speed = 0.34 + math.min(_elapsed * 0.006, 0.20).toDouble();
    final double spawnInterval =
        math.max(0.62, 1.15 - _elapsed * 0.008).toDouble();

    if (_spawnTimer >= spawnInterval) {
      _spawnTimer = 0;
      _spawnObjects();
    }

    for (final _SpaceObject object in _objects) {
      object.x -= speed * dt;
    }

    _checkCollisions();
    _objects.removeWhere((object) => object.x < -0.15);

    if (_playing && mounted) {
      setState(() {
        _score = (_elapsed * 10).floor() + _stars * 25;
      });
    }
  }

  void _spawnObjects() {
    final double y = 0.12 + _random.nextDouble() * 0.76;
    final bool isStar = _random.nextDouble() < 0.58;

    _objects.add(_SpaceObject(
      x: 1.12,
      y: y,
      isStar: isStar,
      size: isStar ? 0.035 : 0.055 + _random.nextDouble() * 0.025,
    ));

    if (_random.nextDouble() < 0.28) {
      _objects.add(_SpaceObject(
        x: 1.30,
        y: (y + (_random.nextBool() ? 0.28 : -0.28))
            .clamp(0.12, 0.88)
            .toDouble(),
        isStar: true,
        size: 0.035,
      ));
    }
  }

  void _checkCollisions() {
    const double playerX = 0.19;
    const double playerRadius = 0.075;

    for (final _SpaceObject object in _objects) {
      if (object.collected || (object.x - playerX).abs() > 0.075) {
        continue;
      }

      final double distance = (object.y - _playerY).abs();

      if (object.isStar && distance < playerRadius + object.size) {
        object.collected = true;
        _stars++;
      } else if (!object.isStar &&
          distance < playerRadius + object.size * 0.72) {
        _finishGame();
        return;
      }
    }
  }

  void _finishGame() {
    if (!_playing) return;

    _clock.stop();
    _ticker.stop();
    _lastPointerY = null;

    setState(() {
      _playing = false;
      _gameOver = true;
    });
  }

  // A new touch only establishes a reference point. Stella does not jump
  // to the finger's absolute screen position.
  void _onPointerDown(Offset position) {
    if (!_playing) return;
    _lastPointerY = position.dy;
  }

  // Move Stella by the finger's movement since the previous pointer event.
  // Releasing and touching elsewhere therefore never causes a sudden jump.
  void _onPointerMove(Offset position, Size size) {
    if (!_playing || size.height <= 0) return;

    final double? previousY = _lastPointerY;
    _lastPointerY = position.dy;

    if (previousY == null) return;

    final double deltaY = position.dy - previousY;
    if (deltaY == 0) return;

    final double nextY =
        (_playerY + deltaY / size.height).clamp(0.10, 0.90).toDouble();

    if (nextY == _playerY) return;

    setState(() {
      _playerY = nextY;
    });
  }

  void _onPointerEnd() {
    _lastPointerY = null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          _text("Stellan tähtilento", "Stella's Star Flight"),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
          child: Column(
            children: [
              _buildScoreBar(),
              const SizedBox(height: 12),
              Expanded(child: _buildGameArea()),
              const SizedBox(height: 12),
              _buildInstructions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScoreBar() {
    return Row(
      children: [
        _scoreChip(
          Icons.stars_rounded,
          _text('Pisteet', 'Score'),
          '$_score',
          _gold,
        ),
        const SizedBox(width: 8),
        _scoreChip(
          Icons.auto_awesome_rounded,
          _text('Tähdet', 'Stars'),
          '$_stars',
          _pink,
        ),
        const Spacer(),
        Text(
          _elapsed.toStringAsFixed(0) + ' s',
          style: const TextStyle(
            color: Color(0xFFBDB4D1),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _scoreChip(
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFF21113B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 6),
          Text(
            '$label  $value',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGameArea() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final Size size = Size(constraints.maxWidth, constraints.maxHeight);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanDown: (details) => _onPointerDown(details.localPosition),
          onPanUpdate: (details) =>
              _onPointerMove(details.localPosition, size),
          onPanEnd: (_) => _onPointerEnd(),
          onPanCancel: _onPointerEnd,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: _SpacePainter(
                    objects: _objects,
                    elapsed: _elapsed,
                    playing: _playing,
                  ),
                ),
                Positioned(
                  left: size.width * 0.075,
                  top: size.height * _playerY - 35,
                  child: SizedBox(
                    width: 70,
                    height: 70,
                    child: Image.asset(
                      'assets/images/stella_mining.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.pets_rounded,
                        size: 48,
                        color: _pink,
                      ),
                    ),
                  ),
                ),
                if (!_playing) _buildOverlay(),
                Positioned(
                  right: 12,
                  top: 12,
                  child: _gameStatusPill(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _gameStatusPill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _purple.withValues(alpha: 0.35)),
      ),
      child: Text(
        _text('KERÄÄ TÄHTIÄ', 'COLLECT STARS'),
        style: const TextStyle(
          color: _gold,
          fontSize: 10,
          letterSpacing: 1.1,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildOverlay() {
    return Container(
      color: const Color(0xCC120B24),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _gameOver
                ? Icons.emoji_events_rounded
                : Icons.rocket_launch_rounded,
            size: 58,
            color: _gold,
          ),
          const SizedBox(height: 14),
          Text(
            _gameOver
                ? _text('Lento päättyi!', 'Flight complete!')
                : _text('Lähdetään lentoon!', 'Ready for takeoff?'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 25,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            _gameOver
                ? _text(
                    'Keräsit $_stars tähteä ja sait $_score pistettä.',
                    'You collected $_stars stars and scored $_score points.',
                  )
                : _text(
                    'Auta Stellaa keräämään tähtiä ja väistämään asteroideja.',
                    'Help Stella collect stars and dodge asteroids.',
                  ),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFD8CDEB),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: _startGame,
            style: FilledButton.styleFrom(
              backgroundColor: _purple,
              foregroundColor: _background,
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 14,
              ),
            ),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(
              _gameOver
                  ? _text('Pelaa uudelleen', 'Play again')
                  : _text('Aloita lento', 'Start flight'),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructions() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF21113B),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _purple.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          const Icon(Icons.touch_app_rounded, color: _pink, size: 25),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              _text(
                'Liikuta Stellaa sormella ylös ja alas. Kerää kultaiset tähdet ja väistä asteroidit!',
                'Move Stella up and down with your finger. Collect golden stars and dodge asteroids!',
              ),
              style: const TextStyle(
                color: Color(0xFFE5DDF1),
                height: 1.35,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SpaceObject {
  double x;
  final double y;
  final bool isStar;
  final double size;
  bool collected = false;

  _SpaceObject({
    required this.x,
    required this.y,
    required this.isStar,
    required this.size,
  });
}

class _SpacePainter extends CustomPainter {
  final List<_SpaceObject> objects;
  final double elapsed;
  final bool playing;

  const _SpacePainter({
    required this.objects,
    required this.elapsed,
    required this.playing,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Rect bounds = Offset.zero & size;
    final Paint background = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF21113B),
          Color(0xFF120B24),
          Color(0xFF35165A),
        ],
      ).createShader(bounds);

    canvas.drawRect(bounds, background);

    final Paint nebula = Paint()
      ..color = const Color(0xFFB58CFF).withValues(alpha: 0.08)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 34);

    canvas.drawCircle(
      Offset(size.width * 0.72, size.height * 0.28),
      size.width * 0.28,
      nebula,
    );
    canvas.drawCircle(
      Offset(size.width * 0.45, size.height * 0.78),
      size.width * 0.22,
      nebula,
    );

    _drawBackgroundStars(canvas, size);

    for (final _SpaceObject object in objects) {
      if (object.collected) continue;

      final Offset center = Offset(
        object.x * size.width,
        object.y * size.height,
      );

      if (object.isStar) {
        _drawStar(canvas, center, object.size * size.width);
      } else {
        _drawAsteroid(canvas, center, object.size * size.width);
      }
    }

    final Paint lane = Paint()
      ..color = const Color(0xFFB58CFF).withValues(alpha: 0.12)
      ..strokeWidth = 1;

    canvas.drawLine(
      Offset(size.width * 0.02, size.height * 0.08),
      Offset(size.width * 0.98, size.height * 0.08),
      lane,
    );
    canvas.drawLine(
      Offset(size.width * 0.02, size.height * 0.92),
      Offset(size.width * 0.98, size.height * 0.92),
      lane,
    );
  }

  void _drawBackgroundStars(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = const Color(0xFFFFE6A6).withValues(alpha: 0.65);

    for (int i = 0; i < 38; i++) {
      final double x =
          (i * 73.0 + elapsed * (playing ? 25 : 0)) % size.width;
      final double y = (i * 47.0) % size.height;

      canvas.drawCircle(
        Offset(x, y),
        i % 5 == 0 ? 1.8 : 1.0,
        paint,
      );
    }
  }

  void _drawStar(Canvas canvas, Offset center, double radius) {
    final Paint glow = Paint()
      ..color = const Color(0xFFFFD166).withValues(alpha: 0.22)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9);

    canvas.drawCircle(center, radius * 1.8, glow);

    final Path path = Path();
    for (int i = 0; i < 10; i++) {
      final double angle = -math.pi / 2 + i * math.pi / 5;
      final double r = i.isEven ? radius : radius * 0.43;
      final Offset point = Offset(
        center.dx + math.cos(angle) * r,
        center.dy + math.sin(angle) * r,
      );

      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }

    path.close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFFFD166));
  }

  void _drawAsteroid(Canvas canvas, Offset center, double radius) {
    final Paint shadow = Paint()
      ..color = const Color(0xFF090611).withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);

    canvas.drawCircle(center.translate(2, 4), radius, shadow);

    final Paint rock = Paint()
      ..shader = const RadialGradient(
        colors: [
          Color(0xFFB9A6C8),
          Color(0xFF75617F),
          Color(0xFF40334F),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    final Path shape = Path()
      ..moveTo(center.dx - radius * 0.85, center.dy - radius * 0.15)
      ..lineTo(center.dx - radius * 0.42, center.dy - radius * 0.86)
      ..lineTo(center.dx + radius * 0.34, center.dy - radius * 0.78)
      ..lineTo(center.dx + radius * 0.88, center.dy - radius * 0.18)
      ..lineTo(center.dx + radius * 0.62, center.dy + radius * 0.62)
      ..lineTo(center.dx - radius * 0.12, center.dy + radius * 0.88)
      ..lineTo(center.dx - radius * 0.82, center.dy + radius * 0.48)
      ..close();

    canvas.drawPath(shape, rock);
    canvas.drawCircle(
      center.translate(-radius * 0.22, -radius * 0.12),
      radius * 0.15,
      Paint()..color = const Color(0xFF35283F).withValues(alpha: 0.65),
    );
    canvas.drawCircle(
      center.translate(radius * 0.34, radius * 0.28),
      radius * 0.10,
      Paint()..color = const Color(0xFF35283F).withValues(alpha: 0.55),
    );
  }

  @override
  bool shouldRepaint(covariant _SpacePainter oldDelegate) => true;
}
