import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/core/utils/money.dart';
import 'package:baseet/features/device_transfer/services/backup_stamp.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// سطر صغير في شاشة البيع بيقول آخر نسخة احتياطية كانت امتى.
///
/// التحذير بيظهر لما يكون صح بس: مفيش نسخة خالص، أو عدّى عليها المدة.
/// غير كده سطر هادي بلون رمادي، مش شريط تحذير دايم على الشاشة.
class PosBackupLine extends StatefulWidget {
  const PosBackupLine({super.key});

  @override
  State<PosBackupLine> createState() => _PosBackupLineState();
}

class _PosBackupLineState extends State<PosBackupLine> {
  DateTime? _last;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final last = await BackupStamp.lastSaved();
    if (!mounted) return;
    setState(() {
      _last = last;
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (!_loaded) return const SizedBox.shrink();
    final due = BackupStamp.due(_last, DateTime.now());
    final text = _last == null
        ? 'simple.backup_short_never'.lang
        : due
            ? 'simple.backup_short_due'.lang
            : '${'simple.backup_last'.lang} ${formatDate(_last!)}';
    final color = due ? scheme.tertiary : scheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s4,
        vertical: AppSpacing.s2,
      ),
      child: Row(
        children: [
          Icon(
            due ? Icons.backup_outlined : Icons.cloud_done_outlined,
            size: 16,
            color: color,
          ),
          const SizedBox(width: AppSpacing.s1),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              style: theme.textTheme.labelMedium?.copyWith(color: color),
            ),
          ),
          if (due)
            TextButton(
              onPressed: () => context.push(AppRoutes.transfer),
              child: Text(
                'simple.backup_now'.lang,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
