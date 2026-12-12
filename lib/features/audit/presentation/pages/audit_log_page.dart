import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/common/breakpoints.dart';
import 'package:baseet/core/common/widgets/kit/page_frame.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:baseet/core/common/widgets/app_states.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/services/csv_saver.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/core/utils/csv_builder.dart';
import 'package:baseet/core/utils/money.dart';
import 'package:baseet/features/staff/presentation/cubits/staff_cubit.dart';

import '../../domain/entities/audit_action.dart';
import '../../domain/entities/audit_entry.dart';
import '../cubits/audit_cubit.dart';

/// سجل التدقيق: كل عملية اتعملت في البرنامج، مين عملها وامتى وبكام.
class AuditLogPage extends StatefulWidget {
  const AuditLogPage({super.key});

  @override
  State<AuditLogPage> createState() => _AuditLogPageState();
}

class _AuditLogPageState extends State<AuditLogPage> {
  String? _staffFilter;
  int _rangeDays = 7;

  @override
  void initState() {
    super.initState();
    context.read<StaffCubit>().load();
    _reload();
  }

  DateTime? get _from => _rangeDays == 0
      ? null
      : DateTime.now().subtract(Duration(days: _rangeDays));

  void _reload() {
    context.read<AuditCubit>().load(from: _from, staffId: _staffFilter);
  }

  Future<void> _export(List<AuditEntry> entries) async {
    final csv = CsvBuilder.table(
      ['الوقت', 'الموظف', 'العملية', 'الوصف', 'المبلغ', 'المرجع'],
      [
        for (final entry in entries)
          [
            entry.at.toIso8601String(),
            entry.staffName,
            entry.action.name,
            entry.description,
            entry.amount == null ? '' : CsvBuilder.number(entry.amount!),
            entry.reference ?? '',
          ],
      ],
    );
    final path = await const CsvSaver().save(
      fileName: CsvSaver.datedName('audit', DateTime.now()),
      content: csv,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          path == null
              ? 'csv.cancelled'.lang
              : 'csv.saved'.trArgs(args: [path]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wide = AppBreakpoints.isDesktop(context);
    return Scaffold(
      appBar: wide
          ? null
          : AppBar(
              title: Text('audit.title'.lang),
              actions: [
                BlocBuilder<AuditCubit, AuditState>(
                  builder: (context, state) => IconButton(
                    tooltip: 'csv.export'.lang,
                    onPressed: state.entries.isEmpty
                        ? null
                        : () => _export(state.entries),
                    icon: const Icon(Icons.file_download_outlined),
                  ),
                ),
                IconButton(
                  tooltip: 'simple.refresh'.lang,
                  onPressed: _reload,
                  icon: const Icon(Icons.refresh),
                ),
                const SizedBox(width: AppSpacing.s2),
              ],
            ),
      body: PageFrame(
        title: 'سجل التدقيق',
        subtitle: 'كل حركة اتسجلت على الجهاز',
        actions: [],
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s4,
                    AppSpacing.s3,
                    AppSpacing.s4,
                    AppSpacing.s2,
                  ),
                  child: Wrap(
                    spacing: AppSpacing.s2,
                    runSpacing: AppSpacing.s2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final (days, key) in const [
                        (0, 'audit.range_all'),
                        (1, 'audit.range_today'),
                        (7, 'audit.range_week'),
                        (30, 'audit.range_month'),
                      ])
                        ChoiceChip(
                          label: Text(key.lang),
                          selected: _rangeDays == days,
                          onSelected: (_) {
                            setState(() => _rangeDays = days);
                            _reload();
                          },
                        ),
                      const SizedBox(width: AppSpacing.s3),
                      BlocBuilder<StaffCubit, StaffState>(
                        builder: (context, staffState) =>
                            DropdownButton<String?>(
                          value: _staffFilter,
                          hint: Text('audit.all_staff'.lang),
                          items: [
                            DropdownMenuItem<String?>(
                              value: null,
                              child: Text('audit.all_staff'.lang),
                            ),
                            for (final staff in staffState.staff)
                              DropdownMenuItem<String?>(
                                value: staff.id,
                                child: Text(staff.name),
                              ),
                          ],
                          onChanged: (value) {
                            setState(() => _staffFilter = value);
                            _reload();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: BlocBuilder<AuditCubit, AuditState>(
                    builder: (context, state) {
                      if (state.status == AuditStatus.loading &&
                          state.entries.isEmpty) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (state.error != null) {
                        return AppErrorState(
                          message: state.error!.lang,
                          onRetry: _reload,
                        );
                      }
                      if (state.entries.isEmpty) {
                        return AppEmptyState(
                          icon: Icons.history_toggle_off,
                          title: 'audit.empty'.lang,
                          subtitle: 'audit.empty_hint'.lang,
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.s4,
                          AppSpacing.s2,
                          AppSpacing.s4,
                          AppSpacing.s6,
                        ),
                        itemCount: state.entries.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.s2),
                        itemBuilder: (context, index) => _AuditRow(
                          entry: state.entries[index],
                          color: _tone(state.entries[index].action, theme),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _tone(AuditAction action, ThemeData theme) => switch (action.group) {
        AuditGroup.money => theme.colorScheme.primary,
        AuditGroup.stock => theme.colorScheme.tertiary,
        AuditGroup.people => theme.colorScheme.secondary,
        AuditGroup.management => theme.colorScheme.onSurfaceVariant,
      };
}

class _AuditRow extends StatelessWidget {
  const _AuditRow({required this.entry, required this.color});
  final AuditEntry entry;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s3,
        vertical: AppSpacing.s3,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 4,
            height: 40,
            margin: const EdgeInsetsDirectional.only(end: AppSpacing.s3),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // الأرقام في الوصف عربية زي باقي البرنامج.
                Text(
                  arabicNumber(entry.description),
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: AppSpacing.s2,
                  children: [
                    Text(
                      entry.action.labelKey.lang,
                      style: theme.textTheme.bodySmall?.copyWith(color: color),
                    ),
                    Text(
                      '· ${entry.staffName}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '· ${formatArabicDate(entry.at)} '
                      '${formatArabicTime(entry.at)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (entry.amount != null)
            Text(
              entry.amount!.money,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
        ],
      ),
    );
  }
}
