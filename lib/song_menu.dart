import 'package:flutter/material.dart';
import 'effects.dart';
import 'library.dart';
import 'player_service.dart';
import 'playlist_pages.dart';
import 'settings.dart';
import 'song.dart';
import 'theme.dart';
import 'user_data.dart';
import 'widgets.dart';

Future<void> showSongMenu(BuildContext context, Song song) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) =>
        _SongMenu(song: song, host: context, sheet: sheetContext),
  );
}

class _SongMenu extends StatelessWidget {
  final Song song;
  final BuildContext host;
  final BuildContext sheet;

  const _SongMenu({
    required this.song,
    required this.host,
    required this.sheet,
  });

  Future<void> _delete() async {
    final messenger = ScaffoldMessenger.of(host);
    final navigator = Navigator.of(host);
    Navigator.of(sheet).pop();

    final ok = await askConfirm(
      host,
      title: tr('حذف از گوشی؟', 'Delete from phone?'),
      message: tr(
        'فایل «${song.title}» برای همیشه از گوشی پاک می‌شه و قابل بازگشت نیست.',
        'The file "${song.title}" will be permanently deleted from your phone.',
      ),
      confirmLabel: tr('حذف', 'Delete'),
    );
    if (!ok) return;

    final service = PlayerService.instance;
    final i = service.player.currentIndex;
    final q = service.queue;
    final wasCurrent =
        i != null && i >= 0 && i < q.length && q[i].id == song.id;

    final done = await MediaService.deleteSong(song);

    messenger.hideCurrentSnackBar();
    if (done) {
      if (wasCurrent) await service.handler.clearQueue();
      await Library.instance.refresh();
      if (wasCurrent) navigator.popUntil((r) => r.isFirst);
      messenger.showSnackBar(
        SnackBar(
          content: Text(tr('آهنگ حذف شد', 'Song deleted')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(tr('حذف انجام نشد', 'Could not delete the song')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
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
            Row(
              children: [
                SongArt(song: song, size: 46, radius: 13),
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
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        song.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _MenuItem(
              icon: Icons.playlist_add_rounded,
              label: tr('افزودن به لیست پخش', 'Add to playlist'),
              onTap: () {
                Navigator.of(sheet).pop();
                showAddToPlaylistSheet(host, song);
              },
            ),
            ValueListenableBuilder<Set<int>>(
              valueListenable: UserData.instance.likes,
              builder: (context, likes, _) {
                final liked = likes.contains(song.id);
                return _MenuItem(
                  icon: liked
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  label: liked
                      ? tr('حذف از لایک‌شده‌ها', 'Remove from liked')
                      : tr('لایک کردن', 'Like'),
                  onTap: () {
                    UserData.instance.toggleLike(song.id);
                    Navigator.of(sheet).pop();
                  },
                );
              },
            ),
            _MenuItem(
              icon: Icons.share_rounded,
              label: tr('اشتراک‌گذاری', 'Share'),
              onTap: () {
                Navigator.of(sheet).pop();
                MediaService.share(song);
              },
            ),
            _MenuItem(
              icon: Icons.info_outline_rounded,
              label: tr('جزئیات آهنگ', 'Song details'),
              onTap: () {
                Navigator.of(sheet).pop();
                showDialog<void>(
                  context: host,
                  builder: (_) => _DetailsDialog(song: song),
                );
              },
            ),
            _MenuItem(
              icon: Icons.delete_outline_rounded,
              label: tr('حذف از گوشی', 'Delete from phone'),
              danger: true,
              onTap: _delete,
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool danger;
  final VoidCallback onTap;

  const _MenuItem({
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
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 19, color: color),
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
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

class _DetailsDialog extends StatefulWidget {
  final Song song;
  const _DetailsDialog({required this.song});

  @override
  State<_DetailsDialog> createState() => _DetailsDialogState();
}

class _DetailsDialogState extends State<_DetailsDialog> {
  late final Future<Map<String, dynamic>?> _future;

  @override
  void initState() {
    super.initState();
    _future = MediaService.details(widget.song);
  }

  Widget _row(BuildContext context, String label, String value) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 82,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: cs.onSurface.withValues(alpha: 0.55),
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontSize: 12.5, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final song = widget.song;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: AuraTheme.card(context, radius: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('جزئیات آهنگ', 'Song details'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Flexible(
              child: SingleChildScrollView(
                child: FutureBuilder<Map<String, dynamic>?>(
                  future: _future,
                  builder: (context, snap) {
                    final d = snap.data;
                    final rows = <Widget>[
                      _row(context, tr('عنوان', 'Title'), song.title),
                      _row(context, tr('هنرمند', 'Artist'), song.artist),
                      _row(context, tr('آلبوم', 'Album'), song.album),
                      _row(context, tr('مدت', 'Duration'), song.durationText),
                    ];
                    if (d != null) {
                      final size = (d['size'] as num?)?.toDouble();
                      final added = (d['added'] as num?)?.toInt();
                      final mime = d['mime'] as String?;
                      final path = d['path'] as String?;
                      if (mime != null) {
                        rows.add(_row(context, tr('فرمت', 'Format'), mime));
                      }
                      if (size != null) {
                        rows.add(_row(
                          context,
                          tr('حجم', 'Size'),
                          '${(size / 1048576).toStringAsFixed(2)} MB',
                        ));
                      }
                      if (added != null && added > 0) {
                        final dt =
                            DateTime.fromMillisecondsSinceEpoch(added * 1000);
                        rows.add(_row(
                          context,
                          tr('تاریخ افزودن', 'Added'),
                          '${dt.year}/${dt.month.toString().padLeft(2, '0')}/${dt.day.toString().padLeft(2, '0')}',
                        ));
                      }
                      if (path != null && path.isNotEmpty) {
                        rows.add(_row(context, tr('مسیر', 'Path'), path));
                      }
                    }
                    return Column(children: rows);
                  },
                ),
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(tr('بستن', 'Close')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}