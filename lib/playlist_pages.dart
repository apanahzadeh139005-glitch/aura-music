import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'effects.dart';
import 'library.dart';
import 'library_pages.dart';
import 'playlist_store.dart';
import 'song.dart';
import 'songs_page.dart';
import 'theme.dart';
import 'widgets.dart';

List<Song> _songsOf(Playlist p) {
  final byId = {for (final s in Library.instance.songs) s.id: s};
  return p.songIds.map((id) => byId[id]).whereType<Song>().toList();
}

SystemUiOverlayStyle _overlay(bool dark) {
  return (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
      .copyWith(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarContrastEnforced: false,
    systemNavigationBarIconBrightness:
        dark ? Brightness.light : Brightness.dark,
  );
}

// ───────────────────────── مسیرها ─────────────────────────

Future<void> openPlaylist(BuildContext context, String id) {
  return Navigator.of(context).push<void>(
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 420),
      reverseTransitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (context, a, b) => PlaylistDetailPage(playlistId: id),
      transitionsBuilder: (context, animation, secondary, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(-0.12, 0),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    ),
  );
}

Future<void> openAddSongs(BuildContext context, String id) {
  return Navigator.of(context).push<void>(
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 420),
      reverseTransitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (context, a, b) => AddSongsPage(playlistId: id),
      transitionsBuilder: (context, animation, secondary, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
    ),
  );
}

// ───────────────────────── کاور موزاییکی ─────────────────────────

class MosaicCover extends StatelessWidget {
  final List<Song> songs;
  final double size;
  final double radius;

  const MosaicCover({
    super.key,
    required this.songs,
    required this.size,
    this.radius = 18,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final Widget content;

    if (songs.isEmpty) {
      content = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              cs.primary.withValues(alpha: 0.35),
              AuraTheme.accent2.withValues(alpha: 0.2),
            ],
          ),
        ),
        child: Icon(
          Icons.queue_music_rounded,
          size: size * 0.45,
          color: cs.primary,
        ),
      );
    } else if (songs.length < 4) {
      content = SongArt(song: songs.first, size: size, radius: 0);
    } else {
      final half = size / 2;
      content = SizedBox(
        width: size,
        height: size,
        child: Column(
          children: [
            Row(
              children: [
                SongArt(song: songs[0], size: half, radius: 0),
                SongArt(song: songs[1], size: half, radius: 0),
              ],
            ),
            Row(
              children: [
                SongArt(song: songs[2], size: half, radius: 0),
                SongArt(song: songs[3], size: half, radius: 0),
              ],
            ),
          ],
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: content,
    );
  }
}

// ───────────────────────── تب لیست پخش ─────────────────────────

class PlaylistsPage extends StatefulWidget {
  const PlaylistsPage({super.key});

  @override
  State<PlaylistsPage> createState() => _PlaylistsPageState();
}

class _PlaylistsPageState extends State<PlaylistsPage> {
  @override
  void initState() {
    super.initState();
    PlaylistStore.instance.ensure();
  }

  Future<void> _create() async {
    final name = await askName(
      context,
      title: 'لیست پخش جدید',
      hint: 'اسم لیست پخش',
      confirmLabel: 'ساختن',
    );
    if (name == null || !mounted) return;
    final p = PlaylistStore.instance.create(name);
    openPlaylist(context, p.id);
  }

  Widget _createButton() {
    return Pressable(
      onTap: _create,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AuraTheme.accent, AuraTheme.accent2],
          ),
          borderRadius: BorderRadius.circular(27),
          boxShadow: [
            BoxShadow(
              color: AuraTheme.accent.withValues(alpha: 0.35),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_rounded, color: Colors.white),
            SizedBox(width: 8),
            Text(
              'ساخت لیست پخش جدید',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _empty(ColorScheme cs) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    cs.primary.withValues(alpha: 0.30),
                    AuraTheme.accent2.withValues(alpha: 0.14),
                  ],
                ),
              ),
              child: Icon(Icons.queue_music_rounded, size: 48, color: cs.primary),
            ),
            const SizedBox(height: 22),
            const Text(
              'هنوز لیست پخشی نداری',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              'اولین لیست پخشت رو بساز و آهنگ‌های مورد علاقه‌ات رو توش جمع کن.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.6,
                color: cs.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(width: 240, child: _createButton()),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: Listenable.merge([PlaylistStore.instance, Library.instance]),
      builder: (context, _) {
        final lists = PlaylistStore.instance.playlists;
        if (lists.isEmpty) return _empty(cs);
        return ListView.builder(
          padding: const EdgeInsets.only(top: 6, bottom: 8),
          itemCount: lists.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Entrance(
                index: 0,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
                  child: _createButton(),
                ),
              );
            }
            final p = lists[i - 1];
            return Entrance(
              key: ValueKey(p.id),
              index: i,
              child: _PlaylistCard(playlist: p),
            );
          },
        );
      },
    );
  }
}

class _PlaylistCard extends StatelessWidget {
  final Playlist playlist;
  const _PlaylistCard({required this.playlist});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final songs = _songsOf(playlist);

    return Pressable(
      onTap: () => openPlaylist(context, playlist.id),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        padding: const EdgeInsets.all(10),
        decoration: AuraTheme.card(context),
        child: Row(
          children: [
            MosaicCover(songs: songs, size: 64, radius: 18),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    playlist.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${faNum(songs.length)} آهنگ',
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.more_vert_rounded),
              onPressed: () => showPlaylistMenu(context, playlist),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── صفحه داخل لیست ─────────────────────────

class PlaylistDetailPage extends StatefulWidget {
  final String playlistId;
  const PlaylistDetailPage({super.key, required this.playlistId});

  @override
  State<PlaylistDetailPage> createState() => _PlaylistDetailPageState();
}

class _PlaylistDetailPageState extends State<PlaylistDetailPage> {
  bool _closing = false;

  Widget _dismissBg(AlignmentGeometry alignment) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      alignment: alignment,
      decoration: BoxDecoration(
        color: const Color(0xFFE5484D),
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
    );
  }

  Widget _header(Playlist p, List<Song> songs, ColorScheme cs) {
    return Column(
      children: [
        const SizedBox(height: 4),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.85, end: 1),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOutBack,
          builder: (context, v, child) => Transform.scale(scale: v, child: child),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(34),
              boxShadow: [
                BoxShadow(
                  color: cs.primary.withValues(alpha: 0.30),
                  blurRadius: 30,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: MosaicCover(songs: songs, size: 160, radius: 34),
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Text(
            p.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${faNum(songs.length)} آهنگ',
          style: TextStyle(
            fontSize: 13,
            color: cs.onSurface.withValues(alpha: 0.6),
          ),
        ),
        const SizedBox(height: 14),
        if (songs.isNotEmpty) PlayActionsRow(songs: songs),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
          child: Pressable(
            onTap: () => openAddSongs(context, p.id),
            child: Container(
              height: 50,
              decoration: AuraTheme.card(context, radius: 25),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_rounded, color: cs.primary),
                  const SizedBox(width: 8),
                  Text(
                    'افزودن آهنگ',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: cs.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (songs.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(32, 18, 32, 8),
            child: Text(
              'این لیست هنوز آهنگی نداره. با دکمه بالا آهنگ اضافه کن.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: cs.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = AuraTheme.isDark(context);
    final cs = Theme.of(context).colorScheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _overlay(dark),
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(gradient: AuraTheme.background(dark)),
          child: SafeArea(
            child: ListenableBuilder(
              listenable:
                  Listenable.merge([PlaylistStore.instance, Library.instance]),
              builder: (context, _) {
                final playlist = PlaylistStore.instance.byId(widget.playlistId);
                if (playlist == null) {
                  if (!_closing) {
                    _closing = true;
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) Navigator.of(context).maybePop();
                    });
                  }
                  return const SizedBox.shrink();
                }
                final songs = _songsOf(playlist);

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_back_rounded),
                            onPressed: () => Navigator.of(context).maybePop(),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.more_vert_rounded),
                            onPressed: () => showPlaylistMenu(context, playlist),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.only(bottom: 8),
                        itemCount: songs.length + 1,
                        itemBuilder: (context, i) {
                          if (i == 0) return _header(playlist, songs, cs);
                          final index = i - 1;
                          final song = songs[index];
                          return Dismissible(
                            key: ValueKey('${playlist.id}_${song.id}'),
                            direction: DismissDirection.horizontal,
                            background:
                                _dismissBg(AlignmentDirectional.centerStart),
                            secondaryBackground:
                                _dismissBg(AlignmentDirectional.centerEnd),
                            onDismissed: (_) {
                              final at = playlist.songIds.indexOf(song.id);
                              PlaylistStore.instance.removeSong(playlist, song.id);
                              final messenger = ScaffoldMessenger.of(context);
                              messenger.hideCurrentSnackBar();
                              messenger.showSnackBar(
                                SnackBar(
                                  content: const Text('از لیست پخش حذف شد'),
                                  behavior: SnackBarBehavior.floating,
                                  action: SnackBarAction(
                                    label: 'بازگردانی',
                                    onPressed: () => PlaylistStore.instance
                                        .insertSong(playlist, at, song.id),
                                  ),
                                ),
                              );
                            },
                            child: SongTile(
                              song: song,
                              index: index,
                              songs: songs,
                            ),
                          );
                        },
                      ),
                    ),
                    const MiniPlayer(),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── انتخاب‌گر آهنگ ─────────────────────────

class AddSongsPage extends StatefulWidget {
  final String playlistId;
  const AddSongsPage({super.key, required this.playlistId});

  @override
  State<AddSongsPage> createState() => _AddSongsPageState();
}

class _AddSongsPageState extends State<AddSongsPage> {
  final Set<int> _selected = <int>{};
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _confirm(Playlist p) {
    PlaylistStore.instance.addSongs(p, _selected);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final dark = AuraTheme.isDark(context);
    final cs = Theme.of(context).colorScheme;
    final playlist = PlaylistStore.instance.byId(widget.playlistId);
    if (playlist == null) return const Scaffold(body: SizedBox.shrink());

    final existing = playlist.songIds.toSet();
    final q = _query.trim().toLowerCase();
    final all = Library.instance.songs;
    final songs = q.isEmpty
        ? all
        : all
            .where((s) =>
                s.title.toLowerCase().contains(q) ||
                s.artist.toLowerCase().contains(q))
            .toList();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _overlay(dark),
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(gradient: AuraTheme.background(dark)),
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 16, 0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        'افزودن آهنگ',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: AuraTheme.card(context, radius: 22),
                    child: TextField(
                      controller: _search,
                      onChanged: (v) => setState(() => _query = v),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: 'جستجوی آهنگ یا هنرمند',
                        icon: Icon(Icons.search_rounded),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.only(bottom: 8),
                    itemCount: songs.length,
                    itemBuilder: (context, i) {
                      final song = songs[i];
                      return _PickTile(
                        song: song,
                        inList: existing.contains(song.id),
                        selected: _selected.contains(song.id),
                        onTap: () => setState(() {
                          if (!_selected.add(song.id)) _selected.remove(song.id);
                        }),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 250),
                    opacity: _selected.isEmpty ? 0.45 : 1,
                    child: Pressable(
                      onTap: _selected.isEmpty ? null : () => _confirm(playlist),
                      child: Container(
                        height: 54,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AuraTheme.accent, AuraTheme.accent2],
                          ),
                          borderRadius: BorderRadius.circular(27),
                          boxShadow: [
                            BoxShadow(
                              color: cs.primary.withValues(alpha: 0.3),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Text(
                          _selected.isEmpty
                              ? 'آهنگی انتخاب نشده'
                              : 'افزودن ${faNum(_selected.length)} آهنگ',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PickTile extends StatelessWidget {
  final Song song;
  final bool inList;
  final bool selected;
  final VoidCallback onTap;

  const _PickTile({
    required this.song,
    required this.inList,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Pressable(
      onTap: inList ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        padding: const EdgeInsets.all(8),
        decoration: AuraTheme.card(context, radius: 20, highlighted: selected),
        child: Row(
          children: [
            SongArt(song: song, size: 46, radius: 15),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: cs.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (inList)
              Text(
                'در لیست',
                style: TextStyle(
                  fontSize: 11,
                  color: cs.primary.withValues(alpha: 0.8),
                ),
              )
            else
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? cs.primary : Colors.transparent,
                  border: Border.all(
                    color: selected
                        ? cs.primary
                        : cs.onSurface.withValues(alpha: 0.3),
                    width: 2,
                  ),
                ),
                child: selected
                    ? const Icon(Icons.check_rounded, size: 16, color: Colors.white)
                    : null,
              ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── افزودن به لیست از صفحه پخش ─────────────────────────

void showAddToPlaylistSheet(BuildContext context, Song song) {
  PlaylistStore.instance.ensure();
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) => _SheetShell(
      title: 'افزودن به لیست پخش',
      child: _AddToPlaylistContent(song: song),
    ),
  );
}

class _AddToPlaylistContent extends StatelessWidget {
  final Song song;
  const _AddToPlaylistContent({required this.song});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: Listenable.merge([PlaylistStore.instance, Library.instance]),
      builder: (context, _) {
        final lists = PlaylistStore.instance.playlists;
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.55,
          ),
          child: ListView(
            shrinkWrap: true,
            children: [
              Pressable(
                onTap: () async {
                  final name = await askName(
                    context,
                    title: 'لیست پخش جدید',
                    hint: 'اسم لیست پخش',
                    confirmLabel: 'ساختن',
                  );
                  if (name == null) return;
                  final p = PlaylistStore.instance.create(name);
                  PlaylistStore.instance.toggleSong(p, song.id);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: cs.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Icon(Icons.add_rounded, color: cs.primary),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'ساخت لیست جدید',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: cs.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              for (final p in lists) _SheetPlaylistRow(playlist: p, song: song),
              if (lists.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    'هنوز لیست پخشی نداری. یکی بساز تا آهنگ رو توش بذاری.',
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SheetPlaylistRow extends StatelessWidget {
  final Playlist playlist;
  final Song song;
  const _SheetPlaylistRow({required this.playlist, required this.song});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final inList = playlist.songIds.contains(song.id);
    final songs = _songsOf(playlist);

    return Pressable(
      onTap: () => PlaylistStore.instance.toggleSong(playlist, song.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            MosaicCover(songs: songs, size: 48, radius: 15),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    playlist.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    '${faNum(playlist.songIds.length)} آهنگ',
                    style: TextStyle(
                      fontSize: 11,
                      color: cs.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: Icon(
                inList
                    ? Icons.check_circle_rounded
                    : Icons.add_circle_outline_rounded,
                key: ValueKey(inList),
                size: 28,
                color: inList ? cs.primary : cs.onSurface.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── منو و پنجره‌ها ─────────────────────────

void showPlaylistMenu(BuildContext context, Playlist p) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _SheetShell(
      title: p.name,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _MenuRow(
            icon: Icons.edit_rounded,
            label: 'تغییر نام',
            onTap: () async {
              Navigator.of(sheetContext).pop();
              final name = await askName(
                context,
                title: 'تغییر نام لیست پخش',
                hint: 'اسم جدید',
                initial: p.name,
                confirmLabel: 'ذخیره',
              );
              if (name != null) PlaylistStore.instance.rename(p, name);
            },
          ),
          _MenuRow(
            icon: Icons.delete_outline_rounded,
            label: 'حذف لیست پخش',
            danger: true,
            onTap: () async {
              Navigator.of(sheetContext).pop();
              final ok = await askConfirm(
                context,
                title: 'حذف لیست پخش؟',
                message:
                    'لیست «${p.name}» پاک می‌شه. آهنگ‌ها از گوشی حذف نمی‌شن.',
                confirmLabel: 'حذف',
              );
              if (ok) PlaylistStore.instance.delete(p);
            },
          ),
        ],
      ),
    ),
  );
}

class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool danger;
  final VoidCallback onTap;

  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = danger ? const Color(0xFFE5484D) : cs.primary;

    return Pressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 14),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 15,
                color: danger ? color : cs.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SheetShell extends StatelessWidget {
  final String title;
  final Widget child;
  const _SheetShell({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: AuraTheme.card(context, radius: 30),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: cs.onSurface.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

Future<String?> askName(
  BuildContext context, {
  required String title,
  required String hint,
  required String confirmLabel,
  String initial = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (context) => _NameDialog(
      title: title,
      hint: hint,
      initial: initial,
      confirmLabel: confirmLabel,
    ),
  );
}

class _NameDialog extends StatefulWidget {
  final String title;
  final String hint;
  final String initial;
  final String confirmLabel;

  const _NameDialog({
    required this.title,
    required this.hint,
    required this.initial,
    required this.confirmLabel,
  });

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _c;

  @override
  void initState() {
    super.initState();
    _c = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: AuraTheme.card(context, radius: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _c,
              autofocus: true,
              maxLength: 40,
              textInputAction: TextInputAction.done,
              onSubmitted: (v) => Navigator.of(context).pop(v),
              decoration: InputDecoration(
                hintText: widget.hint,
                counterText: '',
                filled: true,
                fillColor: cs.primary.withValues(alpha: 0.08),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('انصراف'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(_c.text),
                    child: Text(widget.confirmLabel),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<bool> askConfirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) {
      final cs = Theme.of(context).colorScheme;
      return Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: AuraTheme.card(context, radius: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.6,
                  color: cs.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('انصراف'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFE5484D),
                      ),
                      onPressed: () => Navigator.of(context).pop(true),
                      child: Text(confirmLabel),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  return result ?? false;
}