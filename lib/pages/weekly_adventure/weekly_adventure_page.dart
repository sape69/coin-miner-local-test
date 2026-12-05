
import 'package:flutter/material.dart';

import '../../services/weekly_adventure_service.dart';

class WeeklyAdventurePage extends StatefulWidget {
  final String languageCode;

  const WeeklyAdventurePage({
    super.key,
    required this.languageCode,
  });

  @override
  State<WeeklyAdventurePage> createState() =>
      _WeeklyAdventurePageState();
}

class _WeeklyAdventurePageState
    extends State<WeeklyAdventurePage> {
  static const Color _background = Color(0xFF120B24);
  static const Color _surface = Color(0xFF21113B);
  static const Color _purple = Color(0xFFB58CFF);
  static const Color _pink = Color(0xFFFFB7E8);
  static const Color _gold = Color(0xFFFFD166);
  static const Color _text = Color(0xFFF8F4FF);
  static const Color _muted = Color(0xFFBDB4D1);

  final WeeklyAdventureService _service =
      WeeklyAdventureService();

  WeeklyAdventureData? _adventure;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAdventure();
  }

  Future<void> _loadAdventure() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final result = await _service.loadAdventure();

      if (!mounted) return;

      setState(() {
        _adventure = result;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  String _textFor(String key) {
    final language = widget.languageCode.toLowerCase();

    const translations = {
      'fi': {
        'subtitle': 'Lähde Stellan kanssa viikoittaiselle avaruusseikkailulle.',
        'progress': 'Viikon eteneminen',
        'discoveries': 'Viikon löydöt',
        'collection': 'Kosminen kokoelma',
        'locked': 'Lukittu',
        'found': 'Löydetty',
        'today': 'TÄNÄÄN',
        'activity': 'Käynnistä louhinta tai aktivoi Power Boost löytääksesi päivän vihjeen.',
        'complete': 'Seikkailu suoritettu!',
        'badge': 'Olet ansainnut The Lost Galaxy -merkin!',
        'reward': 'Kerää viikon seitsemän erikoisesinettä. Löydöt ja merkki jäävät kokoelmaasi pysyvästi.',
        'noReward': 'Seikkailu sisältää vain virtuaalisia keräilyesineitä. STL-palkintoja ei jaeta.',
        'retry': 'Yritä uudelleen',
        'loading': 'Ladataan seikkailua...',
        'error': 'Seikkailun lataaminen epäonnistui.',
        'day': 'Päivä',
        'days': 'löytöä',
        'week': 'Viikko alkaa',
      },
      'en': {
        'subtitle': 'Join Stella on a weekly journey through space.',
        'progress': 'Weekly progress',
        'discoveries': 'Weekly discoveries',
        'collection': 'Cosmic Collection',
        'locked': 'Locked',
        'found': 'Discovered',
        'today': 'TODAY',
        'activity': 'Start mining or activate a Power Boost to discover today’s clue.',
        'complete': 'Adventure completed!',
        'badge': 'You earned The Lost Galaxy badge!',
        'reward': 'Collect all seven special items. Your discoveries and badge remain permanently in your collection.',
        'noReward': 'This adventure contains virtual collectibles only. No STL rewards are distributed.',
        'retry': 'Try again',
        'loading': 'Loading adventure...',
        'error': 'Could not load the adventure.',
        'day': 'Day',
        'days': 'discoveries',
        'week': 'Week begins',
      },
      'de': {
        'subtitle': 'Begleite Stella auf ein wöchentliches Weltraumabenteuer.',
        'progress': 'Wochenfortschritt',
        'discoveries': 'Entdeckungen der Woche',
        'collection': 'Kosmische Sammlung',
        'locked': 'Gesperrt',
        'found': 'Entdeckt',
        'today': 'HEUTE',
        'activity': 'Starte das Mining oder aktiviere einen Power Boost, um den heutigen Hinweis zu finden.',
        'complete': 'Abenteuer abgeschlossen!',
        'badge': 'Du hast das Abzeichen The Lost Galaxy verdient!',
        'reward': 'Sammle alle sieben besonderen Gegenstände. Deine Funde und dein Abzeichen bleiben dauerhaft erhalten.',
        'noReward': 'Dieses Abenteuer enthält nur virtuelle Sammlerstücke. Es werden keine STL-Belohnungen ausgegeben.',
        'retry': 'Erneut versuchen',
        'loading': 'Abenteuer wird geladen...',
        'error': 'Das Abenteuer konnte nicht geladen werden.',
        'day': 'Tag',
        'days': 'Entdeckungen',
        'week': 'Woche beginnt',
      },
      'es': {
        'subtitle': 'Acompaña a Stella en una aventura espacial semanal.',
        'progress': 'Progreso semanal',
        'discoveries': 'Descubrimientos de la semana',
        'collection': 'Colección cósmica',
        'locked': 'Bloqueado',
        'found': 'Descubierto',
        'today': 'HOY',
        'activity': 'Inicia la minería o activa un Power Boost para descubrir la pista de hoy.',
        'complete': '¡Aventura completada!',
        'badge': '¡Has conseguido la insignia The Lost Galaxy!',
        'reward': 'Consigue los siete objetos especiales. Tus descubrimientos y tu insignia permanecerán en tu colección.',
        'noReward': 'Esta aventura contiene solo objetos virtuales. No se entregan recompensas STL.',
        'retry': 'Reintentar',
        'loading': 'Cargando aventura...',
        'error': 'No se pudo cargar la aventura.',
        'day': 'Día',
        'days': 'descubrimientos',
        'week': 'La semana comienza',
      },
      'fr': {
        'subtitle': 'Accompagne Stella dans une aventure spatiale chaque semaine.',
        'progress': 'Progression hebdomadaire',
        'discoveries': 'Découvertes de la semaine',
        'collection': 'Collection cosmique',
        'locked': 'Verrouillé',
        'found': 'Découvert',
        'today': 'AUJOURD’HUI',
        'activity': 'Lance le minage ou active un Power Boost pour découvrir l’indice du jour.',
        'complete': 'Aventure terminée !',
        'badge': 'Tu as gagné le badge The Lost Galaxy !',
        'reward': 'Découvre les sept objets spéciaux. Tes trouvailles et ton badge resteront dans ta collection.',
        'noReward': 'Cette aventure contient uniquement des objets virtuels. Aucun STL n’est distribué.',
        'retry': 'Réessayer',
        'loading': 'Chargement de l’aventure...',
        'error': 'Impossible de charger l’aventure.',
        'day': 'Jour',
        'days': 'découvertes',
        'week': 'Début de la semaine',
      },
      'zh': {
        'subtitle': '每周与 Stella 一起开启太空冒险。',
        'progress': '每周进度',
        'discoveries': '本周发现',
        'collection': '宇宙收藏',
        'locked': '未解锁',
        'found': '已发现',
        'today': '今天',
        'activity': '开始挖矿或激活 Power Boost，即可发现今天的线索。',
        'complete': '冒险完成！',
        'badge': '你获得了 The Lost Galaxy 徽章！',
        'reward': '收集全部七件特别物品。发现和徽章将永久保留在收藏中。',
        'noReward': '本冒险仅包含虚拟收藏品，不发放 STL 奖励。',
        'retry': '重试',
        'loading': '正在加载冒险...',
        'error': '无法加载冒险。',
        'day': '第',
        'days': '项发现',
        'week': '本周开始',
      },
      'vi': {
        'subtitle': 'Cùng Stella tham gia cuộc phiêu lưu không gian mỗi tuần.',
        'progress': 'Tiến trình tuần',
        'discoveries': 'Khám phá trong tuần',
        'collection': 'Bộ sưu tập vũ trụ',
        'locked': 'Đã khóa',
        'found': 'Đã khám phá',
        'today': 'HÔM NAY',
        'activity': 'Bắt đầu khai thác hoặc kích hoạt Power Boost để khám phá manh mối hôm nay.',
        'complete': 'Hoàn thành cuộc phiêu lưu!',
        'badge': 'Bạn đã nhận huy hiệu The Lost Galaxy!',
        'reward': 'Thu thập đủ bảy vật phẩm đặc biệt. Các khám phá và huy hiệu sẽ được lưu vĩnh viễn.',
        'noReward': 'Cuộc phiêu lưu chỉ có vật phẩm ảo. Không có phần thưởng STL.',
        'retry': 'Thử lại',
        'loading': 'Đang tải cuộc phiêu lưu...',
        'error': 'Không thể tải cuộc phiêu lưu.',
        'day': 'Ngày',
        'days': 'khám phá',
        'week': 'Tuần bắt đầu',
      },
      'ja': {
        'subtitle': 'Stellaと一緒に毎週の宇宙冒険に出かけよう。',
        'progress': '週間進行状況',
        'discoveries': '今週の発見',
        'collection': 'コズミックコレクション',
        'locked': '未解除',
        'found': '発見済み',
        'today': '今日',
        'activity': 'マイニングを開始するかPower Boostを有効にして、今日の手がかりを見つけよう。',
        'complete': '冒険クリア！',
        'badge': 'The Lost Galaxyバッジを獲得しました！',
        'reward': '7つの特別アイテムを集めよう。発見したアイテムとバッジは永久に保存されます。',
        'noReward': 'この冒険の報酬はバーチャルコレクションのみです。STL報酬はありません。',
        'retry': '再試行',
        'loading': '冒険を読み込み中...',
        'error': '冒険を読み込めませんでした。',
        'day': '日目',
        'days': '個の発見',
        'week': '週の開始',
      },
    };

    return translations[language]?[key] ??
        translations['en']![key] ??
        key;
  }

  String _dayName(int day) {
    const names = [
      'Maanantai',
      'Tiistai',
      'Keskiviikko',
      'Torstai',
      'Perjantai',
      'Lauantai',
      'Sunnuntai',
    ];

    return names[day - 1];
  }

  IconData _iconFor(String id) {
    switch (id) {
      case 'lost_galaxy_map':
        return Icons.map_outlined;
      case 'first_planet':
        return Icons.public;
      case 'lost_crystal':
        return Icons.diamond_outlined;
      case 'stardust_secret':
        return Icons.auto_awesome;
      case 'ancient_key':
        return Icons.key_outlined;
      case 'hidden_galaxy':
        return Icons.blur_circular;
      case 'galaxy_treasure':
        return Icons.stars_rounded;
      default:
        return Icons.star_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: _text,
        elevation: 0,
        title: const Text(
          "Stella's Weekly Adventure",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(
              color: _purple,
            ),
            const SizedBox(height: 16),
            Text(
              _textFor('loading'),
              style: const TextStyle(color: _muted),
            ),
          ],
        ),
      );
    }

    if (_error != null || _adventure == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                color: _pink,
                size: 52,
              ),
              const SizedBox(height: 16),
              Text(
                _textFor('error'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: _text,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: _loadAdventure,
                child: Text(_textFor('retry')),
              ),
            ],
          ),
        ),
      );
    }

    final adventure = _adventure!;

    return RefreshIndicator(
      color: _purple,
      backgroundColor: _surface,
      onRefresh: _loadAdventure,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _buildHero(adventure),
          const SizedBox(height: 18),
          _buildProgress(adventure),
          const SizedBox(height: 24),
          _buildSectionTitle(_textFor('discoveries')),
          const SizedBox(height: 12),
          ...adventure.discoveries.map(
            (discovery) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildDiscoveryCard(
                discovery,
                adventure.currentDay,
              ),
            ),
          ),
          const SizedBox(height: 18),
          _buildCollection(adventure),
          const SizedBox(height: 18),
          _buildInfoNote(),
        ],
      ),
    );
  }

  Widget _buildHero(WeeklyAdventureData adventure) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF38205B),
            Color(0xFF1A0E31),
            Color(0xFF24113D),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: _purple.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.auto_awesome,
            size: 42,
            color: _gold,
          ),
          const SizedBox(height: 12),
          const Text(
            'THE LOST GALAXY',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _text,
              fontSize: 23,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _textFor('subtitle'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _muted,
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${adventure.discoveredCount}/7 ${_textFor('days')}',
              style: const TextStyle(
                color: _gold,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgress(WeeklyAdventureData adventure) {
    final progress = adventure.progress.clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _purple.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _textFor('progress'),
                  style: const TextStyle(
                    color: _text,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              Text(
                '${(progress * 100).round()}%',
                style: const TextStyle(
                  color: _gold,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 11,
              backgroundColor: Colors.white12,
              valueColor: const AlwaysStoppedAnimation<Color>(
                _purple,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${adventure.discoveredCount} / 7',
            style: const TextStyle(
              color: _muted,
              fontSize: 13,
            ),
          ),
          if (adventure.completed) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _gold.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _gold.withValues(alpha: 0.4),
                ),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.emoji_events,
                    color: _gold,
                    size: 32,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _textFor('complete'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _gold,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _textFor('badge'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _text,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: _text,
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildDiscoveryCard(
    WeeklyAdventureDiscovery discovery,
    int currentDay,
  ) {
    final unlocked = discovery.unlocked;
    final isToday = discovery.day == currentDay;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: unlocked
              ? _purple.withValues(alpha: 0.55)
              : Colors.white12,
          width: unlocked ? 1.3 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: unlocked
                  ? _purple.withValues(alpha: 0.18)
                  : Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              unlocked
                  ? _iconFor(discovery.id)
                  : Icons.lock_outline,
              color: unlocked ? _gold : _muted,
              size: 25,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${_textFor('day')} ${discovery.day} · ${_dayName(discovery.day)}',
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (isToday && !unlocked)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _pink.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _textFor('today'),
                          style: const TextStyle(
                            color: _pink,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  unlocked
                      ? discovery.title
                      : '???',
                  style: TextStyle(
                    color: unlocked ? _text : _muted,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  unlocked
                      ? discovery.description
                      : _textFor('locked'),
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                if (unlocked) ...[
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      const Icon(
                        Icons.inventory_2_outlined,
                        size: 13,
                        color: _gold,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          discovery.itemName,
                          style: const TextStyle(
                            color: _gold,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (isToday && !unlocked) ...[
                  const SizedBox(height: 8),
                  Text(
                    _textFor('activity'),
                    style: const TextStyle(
                      color: _pink,
                      fontSize: 11,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            unlocked
                ? Icons.check_circle
                : Icons.lock_outline,
            color: unlocked ? _gold : _muted,
            size: 21,
          ),
        ],
      ),
    );
  }

  Widget _buildCollection(WeeklyAdventureData adventure) {
    final found = adventure.discoveries
        .where((item) => item.unlocked)
        .toList();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _pink.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.collections_bookmark_outlined,
                color: _pink,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  _textFor('collection'),
                  style: const TextStyle(
                    color: _text,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
              Text(
                '${found.length}/7',
                style: const TextStyle(
                  color: _gold,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (found.isEmpty)
            Text(
              _textFor('reward'),
              style: const TextStyle(
                color: _muted,
                fontSize: 13,
                height: 1.5,
              ),
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: found.map((item) {
                return Container(
                  width: 82,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: _purple.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: _purple.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _iconFor(item.id),
                        color: _gold,
                        size: 25,
                      ),
                      const SizedBox(height: 7),
                      Text(
                        item.itemName,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _text,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoNote() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline,
            color: _muted,
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _textFor('noReward'),
              style: const TextStyle(
                color: _muted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
