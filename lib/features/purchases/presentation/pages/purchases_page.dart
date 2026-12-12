import 'purchase_editor_page.dart';

import 'package:baseet/core/common/breakpoints.dart';
import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/common/widgets/kit/page_frame.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:baseet/features/licensing/presentation/license_gate.dart';
import 'package:go_router/go_router.dart';
import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/core/common/widgets/app_data_table.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';

import '../../domain/entities/purchase.dart';
import '../../domain/entities/supplier.dart';
import '../../domain/usecases/purchases_usecases.dart';
import '../cubits/purchases_cubit.dart';

import 'package:baseet/core/utils/money.dart';
import 'package:baseet/features/staff/presentation/staff_gate.dart';
import 'package:baseet/features/staff/domain/entities/staff_permission.dart';

/// المشتريات والموردين: اللي علينا لكل مورد، وفواتير الشراء اللي اتسجلت.
class PurchasesPage extends StatelessWidget {
  const PurchasesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final wide = AppBreakpoints.isDesktop(context);
    return Scaffold(
      appBar: wide
          ? null
          : AppBar(
              title: Text('purchases.title'.lang),
              actions: [
                TextButton.icon(
                  // بعد ما الفاتورة تتسجل، القايمة والمديونية لازم يتحدثوا.
                  onPressed: () async {
                    if (!await allowNewRecord(context)) return;
                    if (!context.mounted) return;
                    if (!await ensurePermission(
                        context, StaffPermission.purchases)) {
                      return;
                    }
                    if (!context.mounted) return;
                    final created = await openPurchaseEditor(context);
                    if (created == true && context.mounted) {
                      context.read<PurchasesCubit>().load();
                    }
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: Text('purchases.new_purchase'.lang),
                ),
                TextButton.icon(
                  onPressed: () async {
                    if (!await ensurePermission(
                        context, StaffPermission.purchases)) {
                      return;
                    }
                    if (!context.mounted) return;
                    await _addSupplier(context);
                  },
                  icon: const Icon(Icons.person_add_alt, size: 18),
                  label: Text('purchases.new_supplier'.lang),
                ),
                IconButton(
                  tooltip: 'simple.refresh'.lang,
                  onPressed: () => context.read<PurchasesCubit>().load(),
                  icon: const Icon(Icons.refresh),
                ),
                const SizedBox(width: AppSpacing.s2),
              ],
            ),
      body: PageFrame(
        title: 'المشتريات',
        subtitle: 'الموردين وفواتير الشراء',
        actions: [],
        child: BlocConsumer<PurchasesCubit, PurchasesState>(
          listenWhen: (previous, current) => current.error != previous.error,
          listener: (context, state) {
            if (state.error != null) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(state.error!.lang)));
            }
          },
          builder: (context, state) {
            final wide = AppBreakpoints.isDesktop(context);
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.s4,
                    AppSpacing.s3,
                    AppSpacing.s4,
                    AppSpacing.s6,
                  ),
                  children: [
                    _SummaryRow(
                      debt: state.totalDebt,
                      purchases: state.purchases,
                    ),
                    const SizedBox(height: AppSpacing.s4),
                    _SectionHeader(title: 'purchases.suppliers'.lang),
                    const SizedBox(height: AppSpacing.s2),
                    if (state.suppliers.isEmpty)
                      _EmptyNote(text: 'purchases.empty_suppliers'.lang)
                    else if (wide)
                      _TableBox(
                        rows: state.suppliers.length,
                        child: AppDataTable(
                          columns: [
                            AppTableColumn(
                              label: 'purchases.supplier'.lang,
                              flex: 3,
                            ),
                            AppTableColumn(
                              label: 'purchases.phone'.lang,
                              flex: 2,
                            ),
                            AppTableColumn(
                              label: 'purchases.owed'.lang,
                              flex: 2,
                              align: TextAlign.end,
                            ),
                            AppTableColumn(
                              label: 'purchases.statement'.lang,
                              flex: 2,
                              align: TextAlign.end,
                            ),
                          ],
                          rows: [
                            for (final supplier in state.suppliers)
                              [
                                Text(supplier.name),
                                Text(supplier.phone ?? '—'),
                                Text(
                                  supplier.totalDebt.money,
                                  textAlign: TextAlign.end,
                                ),
                                Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      TextButton(
                                        onPressed: () => _openStatement(
                                            context, supplier.id),
                                        child: Text('purchases.statement'.lang),
                                      ),
                                      TextButton(
                                        onPressed: supplier.totalDebt <= 0
                                            ? null
                                            : () =>
                                                _paySupplier(context, supplier),
                                        child: Text('purchases.pay'.lang),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                          ],
                        ),
                      )
                    else
                      Column(
                        children: [
                          for (final supplier in state.suppliers)
                            _SupplierCard(
                              supplier: supplier,
                              onPay: supplier.totalDebt <= 0
                                  ? null
                                  : () => _paySupplier(context, supplier),
                              onStatement: () =>
                                  _openStatement(context, supplier.id),
                            ),
                        ],
                      ),
                    const SizedBox(height: AppSpacing.s5),
                    _SectionHeader(title: 'purchases.purchases'.lang),
                    const SizedBox(height: AppSpacing.s2),
                    if (state.purchases.isEmpty)
                      _EmptyNote(text: 'purchases.empty_purchases'.lang)
                    else if (wide)
                      _TableBox(
                        rows: state.purchases.length,
                        child: AppDataTable(
                          columns: [
                            AppTableColumn(
                              label: 'purchases.number'.lang,
                              flex: 2,
                            ),
                            AppTableColumn(
                              label: 'purchases.supplier'.lang,
                              flex: 3,
                            ),
                            AppTableColumn(
                              label: 'purchases.total'.lang,
                              flex: 2,
                              align: TextAlign.end,
                            ),
                            AppTableColumn(
                              label: 'purchases.paid'.lang,
                              flex: 2,
                              align: TextAlign.end,
                            ),
                            AppTableColumn(
                              label: 'purchases.remaining'.lang,
                              flex: 2,
                              align: TextAlign.end,
                            ),
                            AppTableColumn(
                                label: 'purchases.date'.lang, flex: 2),
                          ],
                          rows: [
                            for (final purchase in state.purchases)
                              [
                                Text(purchase.purchaseNumber),
                                Text(purchase.supplierName),
                                Text(
                                  purchase.totalAmount.money,
                                  textAlign: TextAlign.end,
                                ),
                                Text(
                                  purchase.paidAmount.money,
                                  textAlign: TextAlign.end,
                                ),
                                Text(
                                  purchase.remainingAmount.money,
                                  textAlign: TextAlign.end,
                                ),
                                Text(_date(purchase)),
                              ],
                          ],
                        ),
                      )
                    else
                      Column(
                        children: [
                          for (final purchase in state.purchases)
                            _PurchaseCard(purchase: purchase),
                        ],
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  static String _date(Purchase purchase) {
    final d = purchase.createdAt;
    return '${d.year}/${d.month.toString().padLeft(2, '0')}/'
        '${d.day.toString().padLeft(2, '0')}';
  }

  /// كشف حساب المورد: فواتير الشراء والدفعات.
  void _openStatement(BuildContext context, String supplierId) {
    context.push(AppRoutes.supplierStatementPath(supplierId));
  }

  Future<void> _addSupplier(BuildContext context) async {
    final cubit = context.read<PurchasesCubit>();
    final params = await _showSupplierDialog(context);
    if (params == null) return;
    final error = await cubit.addSupplier(params);
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.lang)));
    }
  }

  Future<void> _paySupplier(BuildContext context, Supplier supplier) async {
    final cubit = context.read<PurchasesCubit>();
    final amount = await _showPayDialog(context, supplier);
    if (amount == null) return;
    final error = await cubit.pay(supplier.id, amount);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text((error ?? 'purchases.payment_saved').lang)),
    );
  }
}

/// الجداول جوه قايمة طويلة محتاجة طول معروف، عشان هي بتمدد سطورها.
class _TableBox extends StatelessWidget {
  final int rows;
  final Widget child;
  const _TableBox({required this.rows, required this.child});

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: (72.0 + rows * 52).clamp(180.0, 420.0), child: child);
}

Future<SaveSupplierParams?> _showSupplierDialog(BuildContext context) {
  final name = TextEditingController();
  final phone = TextEditingController();
  return showDialog<SaveSupplierParams>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('purchases.new_supplier'.lang),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: name,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'purchases.supplier_name'.lang,
            ),
          ),
          const SizedBox(height: AppSpacing.s2),
          TextField(
            controller: phone,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(labelText: 'purchases.phone'.lang),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('common_cancel'.lang),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(
            SaveSupplierParams(
              name: name.text,
              phone: phone.text.trim().isEmpty ? null : phone.text.trim(),
            ),
          ),
          child: Text('simple.save'.lang),
        ),
      ],
    ),
  );
}

Future<double?> _showPayDialog(BuildContext context, Supplier supplier) {
  final amount = TextEditingController(text: supplier.totalDebt.money);
  return showDialog<double>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('purchases.pay'.lang),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${supplier.name} — ${supplier.totalDebt.money}'),
          const SizedBox(height: AppSpacing.s2),
          TextField(
            controller: amount,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: 'purchases.amount'.lang),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('common_cancel'.lang),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context)
              .pop(double.tryParse(amount.text.trim()) ?? 0),
          child: Text('simple.save'.lang),
        ),
      ],
    ),
  );
}

class _SummaryRow extends StatelessWidget {
  final double debt;
  final List<Purchase> purchases;
  const _SummaryRow({required this.debt, required this.purchases});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = purchases.fold<double>(0, (s, p) => s + p.totalAmount);
    return Row(
      children: [
        Expanded(
          child: _SummaryTile(
            label: 'purchases.owed_total'.lang,
            value: debt.money,
            tone: theme.colorScheme.error,
          ),
        ),
        const SizedBox(width: AppSpacing.s3),
        Expanded(
          child: _SummaryTile(
            label: 'purchases.purchases_total'.lang,
            value: total.money,
            tone: theme.colorScheme.primary,
          ),
        ),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String label;
  final String value;
  final Color tone;
  const _SummaryTile({
    required this.label,
    required this.value,
    required this.tone,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.s1),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              color: tone,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _EmptyNote extends StatelessWidget {
  final String text;
  const _EmptyNote({required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.s4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Text(
        text,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _SupplierCard extends StatelessWidget {
  final Supplier supplier;
  final VoidCallback? onPay;
  final VoidCallback? onStatement;
  const _SupplierCard({required this.supplier, this.onPay, this.onStatement});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.s2),
      padding: const EdgeInsets.all(AppSpacing.s3),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  supplier.name,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (supplier.phone != null)
                  Text(
                    supplier.phone!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            supplier.totalDebt.money,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
          if (onStatement != null)
            TextButton(
              onPressed: onStatement,
              child: Text('purchases.statement'.lang),
            ),
          if (onPay != null)
            TextButton(onPressed: onPay, child: Text('purchases.pay'.lang)),
        ],
      ),
    );
  }
}

class _PurchaseCard extends StatelessWidget {
  final Purchase purchase;
  const _PurchaseCard({required this.purchase});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.s2),
      padding: const EdgeInsets.all(AppSpacing.s3),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                purchase.purchaseNumber,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(purchase.totalAmount.money),
            ],
          ),
          Text(
            purchase.supplierName,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
