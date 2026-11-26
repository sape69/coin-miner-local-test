
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'guild_name_migration_page.dart';
import 'package:flutter/services.dart';

// ============================================================
// 🐱 STELLURIINI - ADMIN DASHBOARD
// ============================================================
//
// Admin-oikeus tarkistetaan Firebase Custom Claimista.
// Varsinaiset tiedot haetaan palvelimelta.
// Firestorea ei lueta suoraan Flutter-sovelluksesta.
//
// Sisältää:
// - Käyttäjätilastot
// - Aktiiviset louhijat
// - Premium Plus -tilaukset
// - Guild Management
// - Referral Management
// - Guild Name Migration
//
// ============================================================

class AdminDashboardPage extends StatefulWidget {
  final String languageCode;

  const AdminDashboardPage({
    super.key,
    this.languageCode = 'fi',
  });

  @override
  State<AdminDashboardPage> createState() =>
      _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  // ==========================================================
  // 🎨 STELLA THEME
  // ==========================================================

  static const Color backgroundColor = Color(0xFF120B24);
  static const Color surfaceColor = Color(0xFF1A0E31);
  static const Color cardColor = Color(0xFF21113B);
  static const Color purpleColor = Color(0xFFB58CFF);
  static const Color pinkColor = Color(0xFFFFB7E8);
  static const Color goldColor = Color(0xFFFFD166);
  static const Color primaryTextColor = Color(0xFFF8F4FF);
  static const Color secondaryTextColor = Color(0xFFBDB4D1);
  static const Color greenColor = Color(0xFF65D6A0);
  static const Color redColor = Color(0xFFFF6B7A);

  // ==========================================================
  // 🔥 FIREBASE
  // ==========================================================

  final FirebaseAuth _auth = FirebaseAuth.instance;

  final FirebaseFunctions _functions =
      FirebaseFunctions.instanceFor(
    region: 'us-central1',
  );

  // ==========================================================
  // 📊 STATE
  // ==========================================================

  bool _loading = true;
  bool _authorized = false;

  String? _errorMessage;

  int _totalUsers = 0;
  int _activeMiners = 0;
  int _premiumPlusUsers = 0;
  int _endingSoon = 0;

  int _totalGuilds = 0;
  int _totalReferrals = 0;

  bool _guildsHasMore = false;
  bool _referralsHasMore = false;

  DateTime? _generatedAt;

  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _activeMinerList = [];
  List<Map<String, dynamic>> _guilds = [];
  List<Map<String, dynamic>> _referrals = [];

  // ==========================================================
  // 🌐 LANGUAGE
  // ==========================================================

  bool get _isFinnish =>
      widget.languageCode.toLowerCase().startsWith('fi');

  String _text(String fi, String en) {
    return _isFinnish ? fi : en;
  }

  // ==========================================================
  // INIT
  // ==========================================================

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  // ==========================================================
  // 🔐 ADMIN AUTHORIZATION
  // ==========================================================

  Future<bool> _checkAdminAccess() async {
    final User? user = _auth.currentUser;

    if (user == null) {
      return false;
    }

    final IdTokenResult tokenResult =
        await user.getIdTokenResult(true);

    return tokenResult.claims?['admin'] == true;
  }

  // ==========================================================
  // 📡 LOAD DASHBOARD
  // ==========================================================

  Future<void> _loadDashboard() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final bool isAdmin = await _checkAdminAccess();

      if (!mounted) return;

      if (!isAdmin) {
        setState(() {
          _authorized = false;
          _loading = false;
          _errorMessage = _text(
            'Sinulla ei ole ylläpitäjän oikeuksia.',
            'You do not have administrator access.',
          );
        });
        return;
      }

      _authorized = true;

      final HttpsCallable callable =
          _functions.httpsCallable(
        'getAdminDashboard',
        options: HttpsCallableOptions(
          timeout: const Duration(seconds: 120),
        ),
      );

      final HttpsCallableResult<dynamic> result =
          await callable.call(
        <String, dynamic>{
          'pageSize': 50,
        },
      );

      final Map<String, dynamic> data =
          Map<String, dynamic>.from(
        result.data as Map,
      );

      if (data['success'] != true) {
        throw Exception('Dashboard request failed.');
      }

      final Map<String, dynamic> guildManagement =
          _parseMap(data['guildManagement']);

      final Map<String, dynamic> referralManagement =
          _parseMap(data['referralManagement']);

      if (!mounted) return;

      setState(() {
        _totalUsers = _toInt(data['totalUsers']);
        _activeMiners = _toInt(data['activeMiners']);
        _premiumPlusUsers = _toInt(data['premiumPlusUsers']);
        _endingSoon = _toInt(data['endingSoon']);

        _users = _parseList(data['users']);
        _activeMinerList = _parseList(data['activeMinerList']);

        _totalGuilds = _toInt(guildManagement['totalGuilds']);
        _guilds = _parseList(guildManagement['guilds']);
        _guildsHasMore = guildManagement['hasMore'] == true;

        _totalReferrals =
            _toInt(referralManagement['totalReferrals']);

        _referrals =
            _parseList(referralManagement['referrals']);

        _referralsHasMore =
            referralManagement['hasMore'] == true;

        _generatedAt = _parseDate(data['generatedAt']);

        _loading = false;
      });
    } on FirebaseFunctionsException catch (error) {
      if (!mounted) return;

      setState(() {
        _loading = false;

        if (error.code == 'permission-denied') {
          _authorized = false;
          _errorMessage = _text(
            'Palvelin hylkäsi ylläpitäjän oikeuden.',
            'The server denied administrator access.',
          );
        } else if (error.code == 'unauthenticated') {
          _errorMessage = _text(
            'Kirjaudu uudelleen sisään.',
            'Please sign in again.',
          );
        } else {
          _errorMessage = error.message ??
              _text(
                'Hallintatietojen hakeminen epäonnistui.',
                'Failed to load dashboard data.',
              );
        }
      });
    } catch (error) {
      debugPrint('Admin dashboard error: $error');

      if (!mounted) return;

      setState(() {
        _loading = false;
        _errorMessage = _text(
          'Hallintatietojen hakeminen epäonnistui.',
          'Failed to load dashboard data.',
        );
      });
    }
  }

  // ==========================================================
  // DATA HELPERS
  // ==========================================================

  Map<String, dynamic> _parseMap(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    return {};
  }

  List<Map<String, dynamic>> _parseList(dynamic value) {
    if (value is! List) {
      return [];
    }

    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  int _toInt(dynamic value) {
    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  DateTime? _parseDate(dynamic value) {
    if (value is! String || value.isEmpty) {
      return null;
    }

    return DateTime.tryParse(value);
  }

  String _formatDate(dynamic value) {
    final DateTime? date = _parseDate(value);

    if (date == null) {
      return '—';
    }

    final DateTime local = date.toLocal();

    final String day =
        local.day.toString().padLeft(2, '0');

    final String month =
        local.month.toString().padLeft(2, '0');

    final String hour =
        local.hour.toString().padLeft(2, '0');

    final String minute =
        local.minute.toString().padLeft(2, '0');

    return '$day.$month.${local.year} $hour:$minute';
  }

  String _formatNumber(dynamic value) {
    final double number = _toDouble(value);

    if (number == number.roundToDouble()) {
      return number.toInt().toString();
    }

    return number.toStringAsFixed(2);
  }

  String _tierName(dynamic value) {
    switch (value?.toString()) {
      case 'premium_plus':
        return 'Premium Plus';
      case 'premium':
        return 'Premium';
      default:
        return 'Free';
    }
  }

  String _premiumStatus(Map<String, dynamic> user) {
    final bool premium = user['premium'] == true;
    final bool verified = user['premiumVerified'] == true;

    if (!premium) {
      return _text('Ei tilausta', 'No subscription');
    }

    if (verified) {
      return _text(
        'Vahvistettu tilaus',
        'Verified subscription',
      );
    }

    return _text(
      'Ei vahvistettu',
      'Not verified',
    );
  }

  Color _premiumStatusColor(Map<String, dynamic> user) {
    final bool premium = user['premium'] == true;
    final bool verified = user['premiumVerified'] == true;

    if (premium && verified) return greenColor;
    if (premium) return pinkColor;

    return secondaryTextColor;
  }

  // ==========================================================
  // 📊 SUMMARY CARD
  // ==========================================================

  Widget _buildSummaryCard({
    required String title,
    required int value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: color.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 25),
          const SizedBox(height: 12),
          Text(
            value.toString(),
            style: const TextStyle(
              color: primaryTextColor,
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              color: secondaryTextColor,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // 📊 SUMMARY
  // ==========================================================

  Widget _buildSummary() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 11,
      mainAxisSpacing: 11,
      childAspectRatio: 1.48,
      children: [
        _buildSummaryCard(
          title: _text('Kaikki käyttäjät', 'Total users'),
          value: _totalUsers,
          icon: Icons.people_alt_rounded,
          color: purpleColor,
        ),
        _buildSummaryCard(
          title: _text('Aktiiviset louhijat', 'Active miners'),
          value: _activeMiners,
          icon: Icons.bolt_rounded,
          color: greenColor,
        ),
        _buildSummaryCard(
          title: 'Premium Plus',
          value: _premiumPlusUsers,
          icon: Icons.workspace_premium_rounded,
          color: goldColor,
        ),
        _buildSummaryCard(
          title: _text(
            'Päättyy tunnin sisällä',
            'Ending within one hour',
          ),
          value: _endingSoon,
          icon: Icons.timer_rounded,
          color: pinkColor,
        ),
        _buildSummaryCard(
          title: _text('Guildit', 'Guilds'),
          value: _totalGuilds,
          icon: Icons.groups_rounded,
          color: purpleColor,
        ),
        _buildSummaryCard(
          title: _text('Kutsusuhteet', 'Referrals'),
          value: _totalReferrals,
          icon: Icons.person_add_alt_1_rounded,
          color: pinkColor,
        ),
      ],
    );
  }

  // ==========================================================
  // 🛡️ GUILD NAME MIGRATION
  // ==========================================================

  Widget _buildGuildMigrationCard() {
    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: purpleColor.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.groups_rounded,
                color: purpleColor,
                size: 26,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _text(
                    'Guild-nimien alustus',
                    'Guild Name Migration',
                  ),
                  style: const TextStyle(
                    color: primaryTextColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _text(
              'Tarkista nimivaraukset ja suorita kertaluonteinen alustus.',
              'Review name reservations and run the one-time initialization.',
            ),
            style: const TextStyle(
              color: secondaryTextColor,
              fontSize: 12,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.settings_rounded),
              label: Text(
                _text(
                  'Avaa Migration-työkalu',
                  'Open Migration Tool',
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: purpleColor,
                foregroundColor: backgroundColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        const GuildNameMigrationPage(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // SECTION TITLE
  // ==========================================================

  Widget _buildSectionTitle(
    String title,
    IconData icon,
  ) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 23,
        bottom: 12,
      ),
      child: Row(
        children: [
          Icon(icon, color: purpleColor, size: 21),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: primaryTextColor,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // 👤 USER CARD
  // ==========================================================

  Widget _buildUserCard(
    Map<String, dynamic> user, {
    required bool showMiningStatus,
  }) {
    final bool miningActive = user['miningActive'] == true;
    final bool endingSoon = user['endingSoon'] == true;

    final String username =
        user['username']?.toString() ?? '—';

    final String displayName =
        user['displayName']?.toString().trim() ?? '';

    final bool showDisplayName =
        displayName.isNotEmpty && displayName != username;

    final String tier = _tierName(user['premiumTier']);

    final double hashRate = _toDouble(user['hashRate']);

    final String premiumStatus = _premiumStatus(user);

    final Color premiumColor =
        _premiumStatusColor(user);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: endingSoon
              ? pinkColor.withValues(alpha: 0.6)
              : purpleColor.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor:
                    purpleColor.withValues(alpha: 0.18),
                child: const Icon(
                  Icons.person_rounded,
                  color: purpleColor,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      username,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: primaryTextColor,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (showDisplayName) ...[
                      const SizedBox(height: 3),
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: secondaryTextColor,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      tier,
                      style: const TextStyle(
                        color: goldColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (showMiningStatus)
                _buildStatusBadge(
                  miningActive: miningActive,
                  endingSoon: endingSoon,
                ),
            ],
          ),
          const SizedBox(height: 13),
          Wrap(
            spacing: 15,
            runSpacing: 8,
            children: [
              _buildInfo(
                Icons.speed_rounded,
                '${_formatNumber(hashRate)} H/s',
              ),
              _buildInfo(
                Icons.account_balance_wallet_rounded,
                '${_formatNumber(user['miningBalance'])} STL',
              ),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Icon(
                Icons.workspace_premium_rounded,
                color: premiumColor,
                size: 15,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  premiumStatus,
                  style: TextStyle(
                    color: premiumColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (showMiningStatus) ...[
            const SizedBox(height: 11),
            _buildInfo(
              Icons.flag_rounded,
              '${_text('Päättyy', 'Ends')}: '
              '${_formatDate(user['miningEndsAt'])}',
            ),
          ],
          if (user['premiumExpiryTime'] != null) ...[
            const SizedBox(height: 8),
            _buildInfo(
              Icons.event_rounded,
              '${_text('Tilaus päättyy', 'Subscription ends')}: '
              '${_formatDate(user['premiumExpiryTime'])}',
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================================
  // MINING STATUS BADGE
  // ==========================================================

  Widget _buildStatusBadge({
    required bool miningActive,
    required bool endingSoon,
  }) {
    final Color color = endingSoon
        ? pinkColor
        : miningActive
            ? greenColor
            : secondaryTextColor;

    final String label = endingSoon
        ? _text('Päättyy pian', 'Ending soon')
        : miningActive
            ? _text('Louhii', 'Mining')
            : _text('Ei louhi', 'Inactive');

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ==========================================================
  // INFO ROW
  // ==========================================================

  Widget _buildInfo(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          color: secondaryTextColor,
          size: 15,
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            text,
            style: const TextStyle(
              color: secondaryTextColor,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================================
  // 🐱 GUILD MANAGEMENT
  // ==========================================================

  Widget _buildGuildManagement() {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: purpleColor.withValues(alpha: 0.3),
        ),
      ),
      child: ExpansionTile(
        iconColor: purpleColor,
        collapsedIconColor: purpleColor,
        tilePadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 5,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(
          12,
          0,
          12,
          12,
        ),
        leading: const Icon(
          Icons.groups_rounded,
          color: purpleColor,
          size: 27,
        ),
        title: Text(
          _text('Guild Management', 'Guild Management'),
          style: const TextStyle(
            color: primaryTextColor,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        subtitle: Text(
          '$_totalGuilds ${_text('Guildia', 'guilds')}',
          style: const TextStyle(
            color: secondaryTextColor,
            fontSize: 12,
          ),
        ),
        children: [
          if (_guilds.isEmpty)
            _buildEmptyMessage(
              _text(
                'Guildien tietoja ei löytynyt.',
                'No guilds found.',
              ),
            )
          else
            ..._guilds.map(_buildGuildCard),

          if (_guildsHasMore)
            _buildLimitNotice(
              _text(
                'Näytetään ensimmäiset 50 Guildia. Lisää Guildien sivutusta voidaan lisätä myöhemmin.',
                'Showing the first 50 guilds. Additional guild pagination can be added later.',
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildGuildCard(Map<String, dynamic> guild) {
    final List<Map<String, dynamic>> members =
        _parseList(guild['members']);

    final String name =
        guild['name']?.toString() ?? 'Guild';

    final String leader =
        guild['leaderUsername']?.toString() ?? '—';

    final String inviteCode =
        guild['inviteCode']?.toString() ?? '';

    final int memberCount =
        _toInt(guild['memberCount']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: purpleColor.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.shield_rounded,
                color: purpleColor,
                size: 23,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    color: primaryTextColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
              Text(
                '$memberCount/20',
                style: const TextStyle(
                  color: goldColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildInfo(
            Icons.person_rounded,
            '${_text('Johtaja', 'Leader')}: $leader',
          ),
          const SizedBox(height: 8),
          _buildInfo(
            Icons.calendar_today_rounded,
            '${_text('Luotu', 'Created')}: '
            '${_formatDate(guild['createdAt'])}',
          ),
          if (inviteCode.isNotEmpty) ...[
            const SizedBox(height: 9),
            Row(
              children: [
                const Icon(
                  Icons.vpn_key_rounded,
                  color: goldColor,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${_text('Kutsukoodi', 'Invite code')}: $inviteCode',
                    style: const TextStyle(
                      color: goldColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: _text('Kopioi', 'Copy'),
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    _copyInviteCode(inviteCode);
                  },
                  icon: const Icon(
                    Icons.copy_rounded,
                    color: purpleColor,
                    size: 18,
                  ),
                ),
              ],
            ),
          ],
          const Divider(
            color: secondaryTextColor,
            height: 22,
          ),
          Text(
            _text('Jäsenet', 'Members'),
            style: const TextStyle(
              color: primaryTextColor,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          if (members.isEmpty)
            Text(
              _text(
                'Jäsentietoja ei löytynyt.',
                'No member information found.',
              ),
              style: const TextStyle(
                color: secondaryTextColor,
                fontSize: 12,
              ),
            )
          else
            ...members.map(_buildGuildMemberRow),
        ],
      ),
    );
  }

  Widget _buildGuildMemberRow(Map<String, dynamic> member) {
    final String username =
        member['username']?.toString() ?? '—';

    final String role =
        member['role']?.toString() ?? 'member';

    final bool isLeader = role == 'leader';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(
            isLeader
                ? Icons.workspace_premium_rounded
                : Icons.person_outline_rounded,
            color: isLeader ? goldColor : secondaryTextColor,
            size: 19,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              username,
              style: const TextStyle(
                color: primaryTextColor,
                fontSize: 12,
              ),
            ),
          ),
          Text(
            isLeader
                ? _text('Johtaja', 'Leader')
                : _text('Jäsen', 'Member'),
            style: TextStyle(
              color: isLeader ? goldColor : secondaryTextColor,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // 🔗 REFERRAL MANAGEMENT
  // ==========================================================

  Widget _buildReferralManagement() {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: pinkColor.withValues(alpha: 0.3),
        ),
      ),
      child: ExpansionTile(
        iconColor: pinkColor,
        collapsedIconColor: pinkColor,
        tilePadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 5,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(
          12,
          0,
          12,
          12,
        ),
        leading: const Icon(
          Icons.person_add_alt_1_rounded,
          color: pinkColor,
          size: 27,
        ),
        title: Text(
          _text('Referral Management', 'Referral Management'),
          style: const TextStyle(
            color: primaryTextColor,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        subtitle: Text(
          '$_totalReferrals ${_text('kutsusuhdetta', 'referrals')}',
          style: const TextStyle(
            color: secondaryTextColor,
            fontSize: 12,
          ),
        ),
        children: [
          if (_referrals.isEmpty)
            _buildEmptyMessage(
              _text(
                'Kutsusuhteita ei löytynyt.',
                'No referral relationships found.',
              ),
            )
          else
            ..._referrals.map(_buildReferralCard),

          if (_referralsHasMore)
            _buildLimitNotice(
              _text(
                'Näytetään ensimmäiset 100 kutsusuhdetta.',
                'Showing the first 100 referral relationships.',
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildReferralCard(Map<String, dynamic> referral) {
    final String referrer =
        referral['referrerUsername']?.toString() ?? '—';

    final String referred =
        referral['referredUsername']?.toString() ?? '—';

    final String referralCode =
        referral['referralCode']?.toString() ?? '';

    final double bonus =
        _toDouble(referral['referralBonusTotal']);

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: pinkColor.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.link_rounded,
                color: pinkColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  referrer,
                  style: const TextStyle(
                    color: primaryTextColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(
              left: 9,
              top: 5,
              bottom: 5,
            ),
            child: Row(
              children: [
                Container(
                  width: 2,
                  height: 20,
                  color: pinkColor.withValues(alpha: 0.5),
                ),
                const SizedBox(width: 10),
                const Icon(
                  Icons.arrow_downward_rounded,
                  color: pinkColor,
                  size: 17,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    referred,
                    style: const TextStyle(
                      color: secondaryTextColor,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(
            color: secondaryTextColor,
            height: 18,
          ),
          Wrap(
            spacing: 14,
            runSpacing: 8,
            children: [
              _buildInfo(
                Icons.calendar_today_rounded,
                _formatDate(referral['createdAt']),
              ),
              _buildInfo(
                Icons.account_balance_wallet_rounded,
                '${_formatNumber(bonus)} STL',
              ),
            ],
          ),
          if (referralCode.isNotEmpty) ...[
            const SizedBox(height: 9),
            _buildInfo(
              Icons.vpn_key_rounded,
              '${_text('Koodi', 'Code')}: $referralCode',
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================================
  // COPY INVITE CODE
  // ==========================================================

  void _copyInviteCode(String code) {
    // Clipboard is provided by Flutter services.
    // Import is kept local to this action.
    _copyText(code);
  }

  Future<void> _copyText(String value) async {
    await Clipboard.setData(
      ClipboardData(text: value),
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _text(
            'Kutsukoodi kopioitu.',
            'Invite code copied.',
          ),
        ),
        backgroundColor: surfaceColor,
      ),
    );
  }

  // ==========================================================
  // LIMIT NOTICE
  // ==========================================================

  Widget _buildLimitNotice(String message) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: goldColor,
            size: 17,
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: secondaryTextColor,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // 🚫 ERROR VIEW
  // ==========================================================

  Widget _buildError() {
    final bool denied = !_authorized;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              denied
                  ? Icons.lock_rounded
                  : Icons.error_outline_rounded,
              color: denied ? goldColor : redColor,
              size: 48,
            ),
            const SizedBox(height: 15),
            Text(
              _errorMessage ??
                  _text(
                    'Tietojen hakeminen epäonnistui.',
                    'Could not load data.',
                  ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: primaryTextColor,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _loadDashboard,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(
                _text('Yritä uudelleen', 'Try again'),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: purpleColor,
                foregroundColor: backgroundColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // 🏠 BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        foregroundColor: primaryTextColor,
        elevation: 0,
        title: Text(
          _text(
            'Stelluriini Hallinta',
            'Stelluriini Admin',
          ),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: _text('Päivitä', 'Refresh'),
            onPressed: _loading ? null : _loadDashboard,
            icon: const Icon(
              Icons.refresh_rounded,
              color: purpleColor,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(
                  color: purpleColor,
                ),
              )
            : _errorMessage != null
                ? _buildError()
                : RefreshIndicator(
                    color: purpleColor,
                    backgroundColor: cardColor,
                    onRefresh: _loadDashboard,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        16,
                        12,
                        16,
                        30,
                      ),
                      children: [
                        _buildAdminHeader(),
                        _buildGuildMigrationCard(),
                        const SizedBox(height: 18),
                        _buildSummary(),

                        _buildSectionTitle(
                          _text(
                            'Guild Management',
                            'Guild Management',
                          ),
                          Icons.groups_rounded,
                        ),
                        _buildGuildManagement(),

                        _buildSectionTitle(
                          _text(
                            'Referral Management',
                            'Referral Management',
                          ),
                          Icons.person_add_alt_1_rounded,
                        ),
                        _buildReferralManagement(),

                        _buildSectionTitle(
                          _text(
                            'Aktiiviset louhijat',
                            'Active miners',
                          ),
                          Icons.bolt_rounded,
                        ),
                        if (_activeMinerList.isEmpty)
                          _buildEmptyMessage(
                            _text(
                              'Aktiivisia louhijoita ei löytynyt.',
                              'No active miners found.',
                            ),
                          )
                        else
                          ..._activeMinerList.map(
                            (user) => _buildUserCard(
                              user,
                              showMiningStatus: true,
                            ),
                          ),

                        _buildSectionTitle(
                          _text(
                            'Käyttäjät (50 uusinta)',
                            'Users (latest 50)',
                          ),
                          Icons.people_alt_rounded,
                        ),
                        if (_users.isEmpty)
                          _buildEmptyMessage(
                            _text(
                              'Käyttäjiä ei löytynyt.',
                              'No users found.',
                            ),
                          )
                        else
                          ..._users.map(
                            (user) => _buildUserCard(
                              user,
                              showMiningStatus: true,
                            ),
                          ),

                        if (_generatedAt != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              '${_text('Päivitetty', 'Updated')}: '
                              '${_formatDate(_generatedAt!.toIso8601String())}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: secondaryTextColor,
                                fontSize: 11,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
      ),
    );
  }

  // ==========================================================
  // ADMIN HEADER
  // ==========================================================

  Widget _buildAdminHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: goldColor.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.shield_rounded,
            color: goldColor,
            size: 27,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _text(
                    'Ylläpitäjän näkymä',
                    'Administrator dashboard',
                  ),
                  style: const TextStyle(
                    color: primaryTextColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _text(
                    'Palvelimelta haetut tiedot',
                    'Data retrieved from server',
                  ),
                  style: const TextStyle(
                    color: secondaryTextColor,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // EMPTY MESSAGE
  // ==========================================================

  Widget _buildEmptyMessage(String message) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: secondaryTextColor,
          fontSize: 13,
        ),
      ),
    );
  }
}
