import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import 'home_bloc.dart';

const _green = Color(0xFF008B35);
const _forest = Color(0xFF005638);
const _ink = Color(0xFF101565);
const _cream = Color(0xFFFFFBF6);
const _display = TextStyle(fontWeight: FontWeight.w900, letterSpacing: -.45);

const _liveRefreshInterval = Duration(minutes: 1);

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final Timer _liveRefresh;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refreshLiveIfVisible);
    _liveRefresh = Timer.periodic(
      _liveRefreshInterval,
      (_) => _refreshLiveIfVisible(),
    );
  }

  void _refreshLiveIfVisible() {
    if (_isCurrentScreen(context)) {
      context.read<HomeBloc>().add(const HomeStarted());
    }
  }

  @override
  void dispose() {
    _liveRefresh.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final feed = context.read<HomeBloc>();
    void openScoring() => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const OfflineScoringEntryPage()),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: _cream,
        body: DefaultTextStyle.merge(
          style: const TextStyle(fontFamily: 'ScoreXHome'),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: RefreshIndicator(
                  onRefresh: () async {
                    final done = feed.stream.firstWhere(
                      (state) => !state.isLiveLoading,
                    );
                    if (!feed.state.isLiveLoading) {
                      feed.add(const HomeStarted());
                    }
                    await done;
                  },
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 24),
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const _Wordmark(),
                      const SizedBox(height: 18),
                      _OfflineCard(onTap: openScoring),
                      const SizedBox(height: 20),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final height = (constraints.maxWidth * .45).clamp(
                            164.0,
                            230.0,
                          );
                          final live = _LiveCard(
                            onTap: () => _openCricketHub(context, 0),
                          );
                          final fixtures = _ActionCard(
                            title: 'ICC\nfixtures',
                            asset: 'live_score',
                            icon: Icons.calendar_month_rounded,
                            onTap: () => _openCricketHub(context, 1),
                          );
                          final news = _ActionCard(
                            title: 'Cricket\nnews',
                            asset: 'cricket_news',
                            icon: Icons.newspaper_rounded,
                            onTap: () =>
                                _openUrl(context, DashboardLinks.cricketNews),
                          );
                          return SizedBox(
                            height: height,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                FractionallySizedBox(
                                  widthFactor: .56,
                                  alignment: Alignment.centerLeft,
                                  child: ClipPath(
                                    clipper: const _SlantedEdge(left: false),
                                    child: live,
                                  ),
                                ),
                                FractionallySizedBox(
                                  widthFactor: .463,
                                  alignment: Alignment.centerRight,
                                  child: ClipPath(
                                    clipper: const _SlantedEdge(left: true),
                                    child: Column(
                                      children: [
                                        Expanded(child: fixtures),
                                        const SizedBox(height: 6),
                                        Expanded(child: news),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 18),
                      _Highlights(
                        onTap: () =>
                            _openUrl(context, DashboardLinks.highlights),
                      ),
                      const SizedBox(height: 13),
                      const _Partners(),
                      const SizedBox(height: 19),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: _Footer(
                                leading: Image.asset(
                                  'assets/home/whatsapp.png',
                                  width: 28,
                                  height: 28,
                                  excludeFromSemantics: true,
                                ),
                                title: 'Report a bug',
                                label: 'WhatsApp',
                                onTap: () => _openUrl(
                                  context,
                                  Uri.parse(DashboardLinks.bugReport),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _Footer(
                                leading: const _RoundIcon(
                                  Icons.play_arrow_rounded,
                                  extent: 28,
                                ),
                                title: 'How to use app',
                                label: 'Scoring guide',
                                onTap: () =>
                                    _openUrl(context, DashboardLinks.tutorial),
                              ),
                            ),
                          ],
                        ),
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

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 8),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        header: true,
        child: Image.asset(
          'assets/home/wordmark.png',
          width: 88,
          semanticLabel: 'ScoreX',
        ),
      ),
    ),
  );
}

class _OfflineCard extends StatelessWidget {
  const _OfflineCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _Surface(
    color: const Color(0xFFFFFFFB),
    radius: 20,
    outline: _green,
    onTap: onTap,
    child: Stack(
      children: [
        const Positioned.fill(child: CustomPaint(painter: _OfflineCurve())),
        Padding(
          padding: const EdgeInsets.fromLTRB(13, 9, 10, 13),
          child: Row(
            children: [
              const Expanded(
                flex: 59,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Pill(
                      label: 'No Internet',
                      icon: Icons.wifi_off_rounded,
                      color: _green,
                      textColor: Colors.white,
                    ),
                    SizedBox(height: 5),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Offline Scoring',
                        style: TextStyle(
                          color: _ink,
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                          height: 1.05,
                          letterSpacing: -.55,
                        ),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Create matches, manage tournaments, teams and players — no internet required.',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 13,
                        letterSpacing: -.35,
                        height: 1.15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 8),
                    _Pill(
                      label: 'Open Now',
                      icon: Icons.chevron_right_rounded,
                      trailing: true,
                      color: _green,
                      textColor: Colors.white,
                      large: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 41,
                child: Image.asset(
                  'assets/home/scoring_art.webp',
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _OfflineCurve extends CustomPainter {
  const _OfflineCurve();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final wave = Path()
      ..moveTo(0, h)
      ..quadraticBezierTo(w * .22, h * .985, w * .41, h * .96)
      ..cubicTo(w * .66, h * .83, w * .73, h * 1.01, w, h * .87)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(wave, Paint()..color = _green);
  }

  @override
  bool shouldRepaint(_OfflineCurve oldDelegate) => false;
}

class _SlantedEdge extends CustomClipper<Path> {
  const _SlantedEdge({required this.left});
  final bool left;

  @override
  Path getClip(Size size) {
    final slant = size.height * .1;
    return Path()
      ..moveTo(left ? slant : 0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(left ? size.width : size.width - slant, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(_SlantedEdge oldClipper) => left != oldClipper.left;
}

class _LiveCard extends StatelessWidget {
  const _LiveCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _Surface(
    asset: 'fixtures',
    color: _forest,
    radius: 19,
    overlay: const LinearGradient(
      colors: [Color(0xB200351F), Color(0x3B006D46)],
      begin: Alignment.centerLeft,
      end: Alignment.bottomRight,
    ),
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(13, 10, 22, 10),
      child: BlocBuilder<HomeBloc, HomeState>(
        builder: (context, state) {
          final matches = state.liveMatches;
          final match = matches.isEmpty || state.liveError != null
              ? null
              : matches.first;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                match == null ? 'LIVE SCORES' : '● LIVE',
                style: _display.copyWith(color: Colors.white, fontSize: 12),
              ),
              Expanded(
                child: Center(
                  child: match == null
                      ? Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            state.isLiveLoading
                                ? 'Updating scores…'
                                : state.liveError != null
                                ? 'Scores unavailable'
                                : 'No matches live',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        )
                      : Column(
                          children: [
                            Expanded(
                              child: _TeamScore(
                                team: match['home'],
                                score: match['homeScore'],
                              ),
                            ),
                            const Divider(height: 9, color: Colors.white38),
                            Expanded(
                              child: _TeamScore(
                                team: match['away'],
                                score: match['awayScore'],
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const _Pill(
                label: 'All scores',
                icon: Icons.arrow_forward_rounded,
                trailing: true,
                color: Colors.white,
                textColor: _ink,
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _TeamScore extends StatelessWidget {
  const _TeamScore({required this.team, required this.score});
  final Object? team;
  final Object? score;

  @override
  Widget build(BuildContext context) {
    final teamData = team;
    final imageUrl = teamData is Map ? teamData['image'] : null;
    return Row(
      children: [
        SizedBox(
          width: 34,
          height: 30,
          child: imageUrl is! String
              ? _fallback
              : Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stack) => _fallback,
                ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _teamName(team),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    height: 1,
                  ),
                ),
                Text(
                  _scoreLabel(score),
                  style: _display.copyWith(
                    color: Colors.white,
                    fontSize: 22,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static const _fallback = Icon(Icons.shield_outlined, color: Colors.white70);
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.title,
    required this.asset,
    required this.icon,
    required this.onTap,
  });
  final String title;
  final String asset;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _Surface(
    asset: asset,
    color: _forest,
    radius: 18,
    onTap: onTap,
    overlay: const LinearGradient(
      colors: [Color(0xCC002B1D), Colors.transparent],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          right: 13,
          bottom: 10,
          child: Transform.rotate(
            angle: -.13,
            child: Icon(
              icon,
              size: 33,
              color: const Color(0xFFFFF9E4),
              shadows: const [Shadow(color: Colors.black54, blurRadius: 5)],
            ),
          ),
        ),
        Align(
          alignment: Alignment.topLeft,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(23, 8, 8, 4),
            child: Text(
              title,
              style: _display.copyWith(
                color: Colors.white,
                fontSize: 17,
                height: .99,
                shadows: const [Shadow(color: Colors.black87, blurRadius: 6)],
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Highlights extends StatelessWidget {
  const _Highlights({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _Surface(
    color: Colors.white,
    asset: 'highlights',
    imageAlignment: Alignment.centerRight,
    radius: 18,
    onTap: onTap,
    child: Stack(
      children: [
        const Positioned.fill(child: CustomPaint(painter: _HighlightCurve())),
        Padding(
          padding: const EdgeInsets.fromLTRB(13, 8, 0, 9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'HIGHLIGHTS',
                style: _display.copyWith(color: _green, fontSize: 12),
              ),
              const SizedBox(height: 2),
              Text(
                'Latest ICC\nmatch highlights',
                style: _display.copyWith(
                  color: _ink,
                  fontSize: 17,
                  height: 1.02,
                ),
              ),
              const SizedBox(height: 5),
              const _RoundIcon(Icons.play_arrow_rounded, extent: 24),
            ],
          ),
        ),
      ],
    ),
  );
}

class _HighlightCurve extends CustomPainter {
  const _HighlightCurve();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final shape = Path()
      ..lineTo(w * .52, 0)
      ..cubicTo(w * .425, 0, w * .463, h, w * .305, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(shape, Paint()..color = _cream);
  }

  @override
  bool shouldRepaint(_HighlightCurve oldDelegate) => false;
}

class _Partners extends StatelessWidget {
  const _Partners();

  static const _partners = [
    ('Tactics Soft', 'tactics_soft_logo', DashboardLinks.tacticsSoft),
    ('Smile Ever Health', 'smile_logo', DashboardLinks.smile),
    ('Fashion Encode', 'fashion_encode', DashboardLinks.fashionEncode),
    ('Kashmir Supreme League', 'ksl', DashboardLinks.ksl),
  ];

  @override
  Widget build(BuildContext context) => _Surface(
    color: _forest,
    asset: 'partners',
    radius: 16,
    overlay: const LinearGradient(
      colors: [Color(0x82003120), Colors.transparent],
      begin: Alignment.topLeft,
      end: Alignment.center,
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(3, 0, 3, 13),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Our partners',
                    style: _display.copyWith(color: Colors.white, fontSize: 18),
                  ),
                ),
                const Icon(
                  Icons.handshake_outlined,
                  color: Colors.white,
                  size: 24,
                ),
              ],
            ),
          ),
          for (var row = 0; row < 2; row++) ...[
            if (row > 0) const SizedBox(height: 6),
            Row(
              children: [
                for (final (name, file, link)
                    in _partners.skip(row * 2).take(2)) ...[
                  if (file == _partners[row * 2 + 1].$2)
                    const SizedBox(width: 6),
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 2.58,
                      child: Semantics(
                        label: name,
                        link: true,
                        child: _Surface(
                          color: const Color(0xFFFFFFFC),
                          radius: 9,
                          onTap: () => _openUrl(context, Uri.parse(link)),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            child: Image.asset(
                              'assets/home/$file.webp',
                              fit: BoxFit.contain,
                              excludeFromSemantics: true,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    ),
  );
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.leading,
    required this.title,
    required this.label,
    required this.onTap,
  });
  final Widget leading;
  final String title;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _Surface(
    radius: 10,
    outline: _green,
    color: const Color(0xFFF2FFF3),
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: _display.copyWith(
                    color: _forest,
                    fontSize: 13,
                    height: 1.12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: const TextStyle(
                    color: _forest,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon(this.icon, {required this.extent});
  final IconData icon;
  final double extent;

  @override
  Widget build(BuildContext context) => Container(
    width: extent,
    height: extent,
    decoration: const BoxDecoration(color: _green, shape: BoxShape.circle),
    child: Icon(icon, size: extent * .66, color: Colors.white),
  );
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.icon,
    required this.color,
    required this.textColor,
    this.trailing = false,
    this.large = false,
  });
  final String label;
  final IconData icon;
  final Color color;
  final Color textColor;
  final bool trailing;
  final bool large;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(40),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: large ? 22 : 10,
          vertical: large ? 6 : 4,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!trailing) ...[
              Icon(icon, size: 13, color: textColor),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: _display.copyWith(
                color: textColor,
                fontSize: large ? 15 : 12,
                letterSpacing: 0,
              ),
            ),
            if (trailing) ...[
              const SizedBox(width: 5),
              Icon(icon, size: 15, color: textColor),
            ],
          ],
        ),
      ),
    ),
  );
}

class _Surface extends StatelessWidget {
  const _Surface({
    required this.color,
    required this.radius,
    required this.child,
    this.onTap,
    this.asset,
    this.overlay,
    this.outline,
    this.imageAlignment = Alignment.center,
  });
  final Color color;
  final double radius;
  final Widget child;
  final VoidCallback? onTap;
  final String? asset;
  final Gradient? overlay;
  final Color? outline;
  final Alignment imageAlignment;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    textStyle: Theme.of(context).textTheme.bodyMedium
        ?.copyWith(fontFamily: 'ScoreXHome'),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: outline == null
          ? BorderSide.none
          : BorderSide(color: outline!, width: 1.4),
    ),
    clipBehavior: Clip.antiAlias,
    child: Ink(
      decoration: asset == null
          ? null
          : BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/home/$asset.webp'),
                fit: BoxFit.cover,
                alignment: imageAlignment,
              ),
            ),
      child: Ink(
        decoration: overlay == null ? null : BoxDecoration(gradient: overlay),
        child: InkWell(onTap: onTap, child: child),
      ),
    ),
  );
}

class DashboardLinks {
  static const smile = 'https://medicineonline.com.pk/';
  static const tacticsSoft = 'https://tacticssoft.com/';
  static const fashionEncode = 'https://fashionencode.com/';
  static const ksl = 'https://www.kslt20.com/';

  static const bugReport = 'https://wa.me/923371768658';
  static final highlights = Uri.https('www.youtube.com', '/results', {
    'search_query': 'latest official ICC cricket match highlights',
    'sp': 'EgIIAw==', // YouTube's “This week” upload-date filter.
  });
  static final tutorial = Uri.https('www.youtube.com', '/results', {
    'search_query': 'ScoreX app tutorial',
  });

  static final cricketNews = Uri.https('news.google.com', '/search', {
    'q': 'cricket',
    'hl': 'en-PK',
    'gl': 'PK',
    'ceid': 'PK:en',
  });
}

class CricketHubPage extends StatefulWidget {
  const CricketHubPage({required this.initialTab, super.key});

  final int initialTab;

  @override
  State<CricketHubPage> createState() => _CricketHubPageState();
}

class _CricketHubPageState extends State<CricketHubPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final AppLifecycleListener _lifecycle;
  late final Timer _liveRefresh;
  late int _activeTab;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTab,
    );
    _activeTab = widget.initialTab;
    _tabController.addListener(_onTabChanged);
    _lifecycle = AppLifecycleListener(onResume: _refreshLiveIfVisible);
    _liveRefresh = Timer.periodic(
      _liveRefreshInterval,
      (_) => _refreshLiveIfVisible(),
    );
    _refreshCurrentTab();
  }

  void _onTabChanged() {
    if (_activeTab == _tabController.index) return;
    _activeTab = _tabController.index;
    _refreshCurrentTab();
  }

  void _refreshCurrentTab() {
    context.read<HomeBloc>().add(
      _activeTab == 0 ? const HomeStarted() : const CricketDataRequested(),
    );
  }

  void _refreshLiveIfVisible() {
    if (_activeTab == 0 && _isCurrentScreen(context)) {
      _refreshCurrentTab();
    }
  }

  @override
  void dispose() {
    _liveRefresh.cancel();
    _lifecycle.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cricket'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refreshCurrentTab,
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Live scores'),
            Tab(text: 'ICC fixtures'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [_LiveMatchesList(), _IccFixturesList()],
      ),
    );
  }
}

class _LiveMatchesList extends StatelessWidget {
  const _LiveMatchesList();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeBloc, HomeState>(
      builder: (context, state) {
        if (state.isLiveLoading && state.liveMatches.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state.liveError != null) {
          return _Notice(message: state.liveError!, isError: true);
        }
        if (state.liveMatches.isEmpty) {
          return const _Notice(
            message: 'No live matches are available right now.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: state.liveMatches.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) => _MatchTile(
            fixture: state.liveMatches[index],
            showScore: true,
            onTap: () => _openScorecard(context, state.liveMatches[index]),
          ),
        );
      },
    );
  }
}

class _IccFixturesList extends StatelessWidget {
  const _IccFixturesList();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeBloc, HomeState>(
      builder: (context, state) {
        if (state.areFixturesLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state.fixturesError != null) {
          return _Notice(message: state.fixturesError!, isError: true);
        }
        if (state.iccFixtures.isEmpty) {
          return const _Notice(
            message: 'No ICC fixtures found in the next 7 days.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: state.iccFixtures.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) => _MatchTile(
            fixture: state.iccFixtures[index],
            onTap: () => _openScorecard(context, state.iccFixtures[index]),
          ),
        );
      },
    );
  }
}

class _MatchTile extends StatelessWidget {
  const _MatchTile({
    required this.fixture,
    required this.onTap,
    this.showScore = false,
  });

  final Map<String, dynamic> fixture;
  final VoidCallback onTap;
  final bool showScore;

  @override
  Widget build(BuildContext context) {
    final home = fixture['home'];
    final away = fixture['away'];
    final league = fixture['league'];
    final status = fixture['status'];
    final startTime = DateTime.tryParse('${fixture['startTime'] ?? ''}')
        ?.toLocal();
    final localizations = MaterialLocalizations.of(context);
    final dateText = startTime == null
        ? null
        : '${localizations.formatMediumDate(startTime)} · '
              '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(startTime))}';
    final title = league is Map && league['name'] is String
        ? league['name'] as String
        : null;
    final description = status is Map ? status['description'] : null;
    final details = [
      ?title,
      ?dateText,
      if (showScore)
        '${_scoreLabel(fixture['homeScore'])} vs ${_scoreLabel(fixture['awayScore'])}',
      if (description is String && description.isNotEmpty) description,
    ];
    final matchId = int.tryParse('${fixture['id'] ?? ''}') ?? 0;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        onTap: matchId > 0 ? onTap : null,
        title: Text(
          '${_teamName(home)} vs ${_teamName(away)}',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: details.isEmpty ? null : Text(details.join('\n')),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

class ScorecardPage extends StatelessWidget {
  const ScorecardPage({required this.fixture, super.key});

  final Map<String, dynamic> fixture;

  @override
  Widget build(BuildContext context) {
    final id = int.tryParse('${fixture['id'] ?? ''}') ?? 0;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scorecard'),
        actions: [
          IconButton(
            tooltip: 'Refresh scorecard',
            onPressed: id > 0
                ? () => context.read<HomeBloc>().add(ScorecardRequested(id))
                : null,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: BlocBuilder<HomeBloc, HomeState>(
        builder: (context, state) {
          if (state.isScorecardLoading && state.scorecardFixtureId == id) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.scorecardError != null && state.scorecardFixtureId == id) {
            return _Notice(message: state.scorecardError!, isError: true);
          }
          if (state.scorecardFixtureId != id || state.scorecard == null) {
            return const _Notice(message: 'Scorecard is not available yet.');
          }
          final innings = state.scorecard!['innings'];
          if (innings is! List || innings.isEmpty) {
            return const _Notice(message: 'No innings have been recorded yet.');
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                '${_teamName(fixture['home'])} vs ${_teamName(fixture['away'])}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              for (final item in innings.whereType<Map>())
                _InningsCard(innings: Map<String, dynamic>.from(item)),
            ],
          );
        },
      ),
    );
  }
}

class _InningsCard extends StatelessWidget {
  const _InningsCard({required this.innings});

  final Map<String, dynamic> innings;

  @override
  Widget build(BuildContext context) {
    final battingTeam = innings['battingTeam'];
    final teamName = battingTeam is Map && battingTeam['name'] is String
        ? battingTeam['name'] as String
        : 'Innings';
    final batting = innings['batting'];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$teamName  ${innings['runs'] ?? 0}/${innings['wickets'] ?? 0}',
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            Text('Overs: ${innings['overs'] ?? '—'}'),
            const Divider(),
            if (batting is List)
              for (final player in batting.whereType<Map>())
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Expanded(child: Text(_teamName(player['batter']))),
                      Text('${player['runs'] ?? 0} (${player['balls'] ?? 0})'),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class OfflineScoringEntryPage extends StatelessWidget {
  const OfflineScoringEntryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Offline Scoring')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Connect your existing offline-scoring screen here. '
            'Its implementation was not included in this project.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.message, this.isError = false});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.sports_cricket,
              color: isError ? Colors.red.shade700 : _green,
              size: 32,
            ),
            const SizedBox(height: 10),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

String _teamName(dynamic team) {
  if (team is Map && team['name'] is String) return team['name'] as String;
  return 'To be decided';
}

bool _isCurrentScreen(BuildContext context) =>
    WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
    ModalRoute.of(context)?.isCurrent == true;

String _scoreLabel(Object? value) {
  if (value is num) return '$value';
  if (value is! Map) return '—';
  final innings = value['innings'];
  if (innings is Map) {
    final totals = <String>[];
    final entries = innings.entries.toList()
      ..sort((first, second) => '${first.key}'.compareTo('${second.key}'));
    for (final entry in entries) {
      final inning = entry.value;
      if (inning is! Map || inning['runs'] == null) continue;
      final runs = inning['runs'];
      final wickets = inning['wickets'];
      final overs = inning['overs'];
      final total = wickets == null ? '$runs' : '$runs/$wickets';
      totals.add(overs == null ? total : '$total ($overs ov)');
    }
    if (totals.isNotEmpty) return totals.join(' & ');
  }
  return '${value['current'] ?? '—'}';
}

void _openCricketHub(BuildContext context, int tab) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => CricketHubPage(initialTab: tab)),
  );
}

void _openScorecard(BuildContext context, Map<String, dynamic> fixture) {
  final fixtureId = int.tryParse('${fixture['id'] ?? ''}') ?? 0;
  if (fixtureId <= 0) {
    _showMessage(context, 'This match does not have a scorecard ID.');
    return;
  }
  context.read<HomeBloc>().add(ScorecardRequested(fixtureId));
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => ScorecardPage(fixture: fixture)),
  );
}

Future<void> _openUrl(BuildContext context, Uri uri) async {
  try {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      _showMessage(context, 'Unable to open ${uri.host}.');
    }
  } catch (error) {
    if (context.mounted) {
      _showMessage(context, 'Could not open link: $error');
    }
  }
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
