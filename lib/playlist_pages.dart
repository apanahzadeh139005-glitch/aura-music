import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'effects.dart';
import 'library.dart';
import 'library_pages.dart';
import 'playlist_store.dart';
import 'settings.dart';
import 'song.dart';
import 'songs_page.dart';
import 'theme.dart';
import 'widgets.dart';

List<Song> _songsOf(Playlist p) {
  final byId = {for (final s in Library.instance.songs) s.id: s};
  return p.songIds.map((id) => byId[id]).whereType<Song>().toList();
}

Playlist _createList(String name) {
  return PlaylistStore.instance.create(
    name.trim().isEmpty ? tr('لیست پخش جدید', 'New playlist') : name,
  );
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
              begin: const Offset(0, 0.06),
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
    this.radius = 16,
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
              AuraTheme.accent.withValues(alpha: 0.45),
              AuraTheme.accent2.withValues(alpha: 0.25),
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
      title: tr('لیست پخش جدید', 'New playlist'),
      hint: tr('اسم لیست پخش', 'Playlist name'),
      confirmLabel: tr('ساختن', 'Create'),
    );
    if (name == null || !mounted) return;
    final p = _createList(name);
    openPlaylist(context, p.id);
  }

  Widget _createButton() {
    return Pressable(
      onTap: _create,
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AuraTheme.accent, AuraTheme.accent2],
          ),
          borderRadius: BorderRadius.circular(23),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add_rounded, size: 20, color: Colors.white),
            const SizedBox(width: 6),
            Text(
              tr('ساخت لیست پخش جدید', 'New playlist'),
              style: const TextStyle(
                fontSize: 13.5,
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
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AuraTheme.accent.withValues(alpha: 0.40),
                    AuraTheme.accent2.withValues(alpha: 0.16),
                  ],
                ),
              ),
              child: Icon(Icons.queue_music_rounded, size: 38, color: cs.primary),
            ),
            const SizedBox(height: 18),
            Text(
              tr('هنوز لیست پخشی نداری', 'No playlists yet'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              tr(
                'اولین لیست پخشت رو بساز و آهنگ‌های مورد علاقه‌ات رو توش جمع کن.',
                'Create your first playlist and collect your favorite songs in it.',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.6,
                color: cs.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(width: 220, child: _createButton()),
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
          padding: const EdgeInsets.only(top: 4, bottom: 6),
          itemCount: lists.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Entrance(
                index: 0,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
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
      scale: 0.98,
      onTap: () => openPlaylist(context, playlist.id),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
        padding: const EdgeInsets.fromLTRB(8, 8, 2, 8),
        decoration: AuraTheme.tile(context),
        child: Row(
          children: [
            MosaicCover(songs: songs, size: 52, radius: 14),
            const SizedBox(width: 12),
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
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${nf(songs.length)} ${tr('آهنگ', 'songs')}',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: cs.onSurface.withValues(alpha: 0.55),
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              iconSize: 20,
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
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      padding: const EdgeInsets.symmetric(horizontal: 22),
      alignment: alignment,
      decoration: BoxDecoration(
        color: const Color(0xFFE5484D),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
    );
  }

  Widget _header(Playlist p, List<Song> songs, ColorScheme cs) {
    return Column(
      children: [
        const SizedBox(height: 2),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.85, end: 1),
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOutBack,
          builder: (context, v, child) => Transform.scale(scale: v, child: child),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: AuraTheme.accent2.withValues(alpha: 0.30),
                  blurRadius: 26,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: MosaicCover(songs: songs, size: 132, radius: 28),
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Text(
            p.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          '${nf(songs.length)} ${tr('آهنگ', 'songs')}',
          style: TextStyle(
            fontSize: 12,
            color: cs.onSurface.withValues(alpha: 0.55),
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
          child: Pressable(
            onTap: () => openAddSongs(context, p.id),
            child: Container(
              height: 42,
              decoration: AuraTheme.tile(context, radius: 21),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_rounded, size: 20, color: cs.primary),
                  const SizedBox(width: 6),
                  Text(
                    tr('افزودن آهنگ', 'Add songs'),
                    style: TextStyle(
                      fontSize: 13,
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
            padding: const EdgeInsets.fromLTRB(32, 16, 32, 8),
            child: Text(
              tr(
                'این لیست هنوز آهنگی نداره. با دکمه بالا آهنگ اضافه کن.',
                'This playlist is empty. Use the button above to add songs.',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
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
                      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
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
                        padding: const EdgeInsets.only(bottom: 6),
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
                                  content: Text(tr('از لیست پخش حذف شد',
                                      'Removed from playlist')),
                                  behavior: SnackBarBehavior.floating,
                                  action: SnackBarAction(
                                    label: tr('بازگردانی', 'Undo'),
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
                  padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(width: 2),
                      Text(
                        tr('افزودن آهنگ', 'Add songs'),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: AuraTheme.tile(context, radius: 18),
                    child: TextField(
                      controller: _search,
                      onChanged: (v) => setState(() => _query = v),
                      style: const TextStyle(fontSize: 13.5),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: tr('جستجوی آهنگ یا هنرمند',
                            'Search songs or artists'),
                        icon: const Icon(Icons.search_rounded, size: 20),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.only(bottom: 6),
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
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 250),
                    opacity: _selected.isEmpty ? 0.45 : 1,
                    child: Pressable(
                      onTap: _selected.isEmpty ? null : () => _confirm(playlist),
                      child: Container(
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AuraTheme.accent, AuraTheme.accent2],
                          ),
                          borderRadius: BorderRadius.circular(23),
                        ),
                        child: Text(
                          _selected.isEmpty
                              ? tr('آهنگی انتخاب نشده', 'No songs selected')
                              : tr(
                                  'افزودن ${nf(_selected.length)} آهنگ',
                                  'Add ${_selected.length} songs',
                                ),
                          style: const TextStyle(
                            fontSize: 13.5,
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
      scale: 0.98,
      onTap: inList ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: AuraTheme.tile(context, highlighted: selected),
        child: Row(
          children: [
            SongArt(song: song, size: 40, radius: 11),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: cs.onSurface.withValues(alpha: 0.55),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (inList)
              Text(
                tr('در لیست', 'In playlist'),
                style: TextStyle(
                  fontSize: 11,
                  color: cs.primary.withValues(alpha: 0.8),
                ),
              )
            else
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? cs.primary : Colors.transparent,
                  border: Border.all(
                    color: selected
                        ? cs.primary
                        : cs.onSurface.withValues(alpha: 0.3),
                    width: 1.8,
                  ),
                ),
                child: selected
                    ? Icon(Icons.check_rounded, size: 15, color: cs.onPrimary)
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
      title: tr('افزودن به لیست پخش', 'Add to playlist'),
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
                    title: tr('لیست پخش جدید', 'New playlist'),
                    hint: tr('اسم لیست پخش', 'Playlist name'),
                    confirmLabel: tr('ساختن', 'Create'),
                  );
                  if (name == null) return;
                  final p = _createList(name);
                  PlaylistStore.instance.toggleSong(p, song.id);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: cs.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(Icons.add_rounded, color: cs.primary),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        tr('ساخت لیست جدید', 'New playlist'),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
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
                    tr(
                      'هنوز لیست پخشی نداری. یکی بساز تا آهنگ رو توش بذاری.',
                      'No playlists yet. Create one to add this song.',
                    ),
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
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            MosaicCover(songs: songs, size: 44, radius: 13),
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
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    '${nf(playlist.songIds.length)} ${tr('آهنگ', 'songs')}',
                    style: TextStyle(
                      fontSize: 11,
                      color: cs.onSurface.withValues(alpha: 0.55),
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
                size: 26,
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
            label: tr('تغییر نام', 'Rename'),
            onTap: () async {
              Navigator.of(sheetContext).pop();
              final name = await askName(
                context,
                title: tr('تغییر نام لیست پخش', 'Rename playlist'),
                hint: tr('اسم جدید', 'New name'),
                initial: p.name,
                confirmLabel: tr('ذخیره', 'Save'),
              );
              if (name != null) PlaylistStore.instance.rename(p, name);
            },
          ),
          _MenuRow(
            icon: Icons.delete_outline_rounded,
            label: tr('حذف لیست پخش', 'Delete playlist'),
            danger: true,
            onTap: () async {
              Navigator.of(sheetContext).pop();
              final ok = await askConfirm(
                context,
                title: tr('حذف لیست پخش؟', 'Delete playlist?'),
                message: tr(
                  'لیست «${p.name}» پاک می‌شه. آهنگ‌ها از گوشی حذف نمی‌شن.',
                  'The playlist "${p.name}" will be deleted. Songs stay on your phone.',
                ),
                confirmLabel: tr('حذف', 'Delete'),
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
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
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
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
      decoration: AuraTheme.card(context, radius: 26),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: cs.onSurface.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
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
        padding: const EdgeInsets.all(20),
        decoration: AuraTheme.card(context, radius: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 14),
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
                  horizontal: 16,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(tr('انصراف', 'Cancel')),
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
          padding: const EdgeInsets.all(20),
          decoration: AuraTheme.card(context, radius: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.6,
                  color: cs.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text(tr('انصراف', 'Cancel')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFE5484D),
                        foregroundColor: Colors.white,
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