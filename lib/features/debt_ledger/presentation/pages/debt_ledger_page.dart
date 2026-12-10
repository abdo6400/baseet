import 'add_customer_page.dart';

import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:baseet/core/common/widgets/app_states.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/core/common/widgets/app_data_table.dart';
import 'package:baseet/core/common/widgets/app_stat_tile.dart';
import 'package:baseet/core/common/widgets/form/app_search_field.dart';
import 'package:baseet/core/common/widgets/icon/app_icon.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/core/utils/app_icons.dart';
import 'package:baseet/core/utils/strings_manager.dart';
import 'package:baseet/features/debt_ledger/domain/entities/customer_entity.dart';
import 'package:baseet/features/debt_ledger/presentation/blocs/customers_list/customers_list_bloc.dart';
import 'package:baseet/features/debt_ledger/presentation/blocs/customers_list/customers_list_event.dart';
import 'package:baseet/features/debt_ledger/presentation/blocs/customers_list/customers_list_state.dart';
import 'package:baseet/features/debt_ledger/presentation/widgets/customer_ledger_card.dart';
import 'package:baseet/features/debt_ledger/presentation/widgets/debt_summary_carousel.dart';
import 'package:baseet/core/utils/money.dart';
import 'package:baseet/features/staff/presentation/staff_gate.dart';
import 'package:baseet/features/staff/domain/entities/staff_permission.dart';

/// العملاء والديون: بحث، ملخص، وبعدها قائمة العملاء.
/// على الديسكتوب جدول بأعمدة، وعلى الموبايل كروت فيها أزرار الكشف والتحصيل.
class DebtLedgerPage extends StatefulWidget {
  const DebtLedgerPage({super.key});

  @override
  State<DebtLedgerPage> createState() => _DebtLedgerPageState();
}

class _DebtLedgerPageState extends State<DebtLedgerPage> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<CustomersListBloc>().add(const LoadCustomersListEvent());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1000;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(StringsManager.debtsTitle.lang),
        actions: [
          IconButton(
            tooltip: 'simple.refresh'.lang,
            onPressed: () => context.read<CustomersListBloc>().add(
                  const LoadCustomersListEvent(),
                ),
            icon: AppIcon(AppIcons.refresh),
          ),
        ],
      ),
      body: BlocBuilder<CustomersListBloc, CustomersListState>(
        builder: (context, state) {
          if (state.status == CustomersListStatus.loading &&
              state.customers.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(AppSpacing.s4),
              child: AppLoadingState(),
            );
          }
          return Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: wide ? 1200 : 960),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.s4,
                  AppSpacing.s3,
                  AppSpacing.s4,
                  wide ? AppSpacing.s4 : 96,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: AppSearchField(
                            controller: _searchController,
                            hint: StringsManager.debtsSearchCustomer.lang,
                            onChanged: (q) => context
                                .read<CustomersListBloc>()
                                .add(SearchCustomersEvent(q)),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s2),
                        FilledButton.icon(
                          onPressed: () => openAddCustomer(context),
                          icon: AppIcon(AppIcons.user, size: 18),
                          label: Text(StringsManager.debtsAddCustomer.lang),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s3),
                    if (wide)
                      Row(
                        children: [
                          Expanded(
                            child: AppStatTile(
                              label: 'إجمالي الديون',
                              value: state.totalDebt.money,
                              icon: Icons.account_balance_wallet_outlined,
                              tone: AppStatTone.debt,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s3),
                          Expanded(
                            child: AppStatTile(
                              label: 'متأخر',
                              value: state.overdueDebt.money,
                              icon: Icons.warning_amber_rounded,
                              tone: AppStatTone.warning,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.s3),
                          Expanded(
                            child: AppStatTile(
                              label: 'تحصيل اليوم',
                              value: state.todayCollections.money,
                              icon: Icons.payments_outlined,
                            ),
                          ),
                        ],
                      )
                    else
                      DebtSummaryCarousel(
                        totalDebt: state.totalDebt,
                        overdueDebt: state.overdueDebt,
                        todayCollections: state.todayCollections,
                      ),
                    const SizedBox(height: AppSpacing.s3),
                    Expanded(
                      child: state.customers.isEmpty
                          ? AppEmptyState(
                              icon: AppIcons.users,
                              title: StringsManager.commonEmpty.lang,
                              subtitle:
                                  StringsManager.debtsNoCustomersFound.lang,
                              action: FilledButton.icon(
                                onPressed: () => openAddCustomer(context),
                                icon: const Icon(
                                  Icons.person_add_alt,
                                  size: 18,
                                ),
                                label: Text(
                                  StringsManager.debtsAddCustomer.lang,
                                ),
                              ),
                            )
                          : wide
                              ? _CustomersTable(customers: state.customers)
                              : ListView.separated(
                                  itemCount: state.customers.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: AppSpacing.s2),
                                  itemBuilder: (context, index) {
                                    final customer = state.customers[index];
                                    return CustomerLedgerCard(
                                      customer: customer,
                                      onTap: () => context.push(
                                        AppRoutes.customerStatementPath(
                                          customer.id,
                                        ),
                                      ),
                                      onVoucherTap: () async {
                                        if (!await ensurePermission(
                                          context,
                                          StaffPermission.debts,
                                        )) {
                                          return;
                                        }
                                        if (!context.mounted) return;
                                        await context.push(
                                          AppRoutes.paymentVoucherPath(
                                            customerId: customer.id,
                                          ),
                                        );
                                      },
                                    );
                                  },
                                ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CustomersTable extends StatelessWidget {
  final List<CustomerEntity> customers;
  const _CustomersTable({required this.customers});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final money = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w600,
      fontFeatures: [ui.FontFeature.tabularFigures()],
    );
    return AppDataTable(
      onRowTap: (index) =>
          context.push(AppRoutes.customerStatementPath(customers[index].id)),
      columns: const [
        AppTableColumn(label: 'العميل', flex: 5),
        AppTableColumn(label: 'الموبايل', flex: 3),
        AppTableColumn(label: 'عليه', flex: 2, align: TextAlign.end),
        AppTableColumn(label: 'آخر دفعة', flex: 3),
        AppTableColumn(label: 'الحالة', flex: 2),
        AppTableColumn(label: 'إجراءات', flex: 3),
      ],
      rows: [
        for (final customer in customers)
          [
            Text(
              customer.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              customer.phone.isEmpty ? '—' : customer.phone,
              maxLines: 1,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              customer.totalDebt.money,
              maxLines: 1,
              style: money?.copyWith(
                color: customer.totalDebt > 0
                    ? theme.colorScheme.secondary
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              customer.lastPaymentDate == null
                  ? '—'
                  : formatDate(customer.lastPaymentDate!),
              maxLines: 1,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              customer.isOverdue
                  ? 'متأخر'
                  : customer.totalDebt > 0
                      ? 'عليه دين'
                      : 'مسدد',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: customer.isOverdue
                    ? theme.colorScheme.tertiary
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'كشف حساب',
                  iconSize: 18,
                  visualDensity: VisualDensity.compact,
                  onPressed: () => context.push(
                    AppRoutes.customerStatementPath(customer.id),
                  ),
                  icon: const Icon(Icons.receipt_long_outlined),
                ),
                IconButton(
                  tooltip: 'سداد',
                  iconSize: 18,
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    if (!await ensurePermission(
                      context,
                      StaffPermission.debts,
                    )) {
                      return;
                    }
                    if (!context.mounted) return;
                    context.push(
                      AppRoutes.paymentVoucherPath(customerId: customer.id),
                    );
                  },
                  icon: const Icon(Icons.payments_outlined),
                ),
              ],
            ),
          ],
      ],
    );
  }
}
