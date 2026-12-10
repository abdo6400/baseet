import 'package:baseet/features/business/presentation/cubits/business_cubit.dart';
import 'package:baseet/app/presentation/cubits/process_lookups_cubit.dart';
import 'package:baseet/features/licensing/presentation/cubits/license_cubit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:baseet/core/common/breakpoints.dart';
import 'package:baseet/core/common/widgets/button/app_button.dart';
import 'package:baseet/core/common/widgets/button/app_outlined_button.dart';
import 'package:baseet/core/common/widgets/form/app_text_field.dart';
import 'package:baseet/core/common/widgets/form/receipt_attachment_field.dart';
import 'package:baseet/core/common/widgets/icon/app_icon.dart';
import 'package:baseet/core/common/widgets/layout/page_header.dart';
import 'package:baseet/core/enums/enums.dart';
import 'package:baseet/core/common/widgets/app_success_overlay.dart';
import 'package:baseet/features/printing/domain/invoice_document.dart';
import 'package:baseet/features/printing/presentation/print_preview_page.dart';
import 'package:baseet/core/extensions/state_handle_extension.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/core/services/tax_settings.dart';
import 'package:baseet/core/theme/tokens/app_tokens.dart';
import 'package:baseet/core/utils/app_icons.dart';
import 'package:baseet/core/utils/money.dart';
import 'package:baseet/core/utils/strings_manager.dart';
import 'package:baseet/features/pos/presentation/blocs/cart/cart_bloc.dart';
import 'package:baseet/features/pos/presentation/blocs/cart/cart_event.dart';
import 'package:baseet/features/pos/presentation/blocs/cart/cart_state.dart';
import 'package:baseet/features/pos/presentation/blocs/catalog/pos_catalog_bloc.dart';
import 'package:baseet/features/pos/presentation/blocs/catalog/pos_catalog_event.dart';
import 'package:baseet/features/pos/presentation/blocs/checkout/checkout_bloc.dart';
import 'package:baseet/features/pos/presentation/blocs/checkout/checkout_event.dart';
import 'package:baseet/features/pos/presentation/blocs/checkout/checkout_state.dart';
import 'package:baseet/features/pos/services/quick_cash_settings.dart';
import 'package:baseet/features/shifts/presentation/cubits/shifts_cubit.dart';
import 'package:baseet/features/shifts/presentation/widgets/open_shift_dialog.dart';
import 'package:baseet/features/staff/domain/entities/staff_permission.dart';
import 'package:baseet/features/staff/presentation/cubits/staff_session_cubit.dart';
import 'package:baseet/features/staff/presentation/staff_gate.dart';

/// شاشة الدفع: العميل بيدفع، الكاشير بيدوس الفئة اللي اداها، والباقي
/// بيتحسب على طول. وبعدين يختار: يدفع ويحفظ، ولا يدفع ويطبع.
class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _paidAmountController = TextEditingController();
  final TextEditingController _receivedController = TextEditingController();
  String? _receiptPath;

  /// الضريبة بتتقري مرة واحدة وقت فتح الشاشة.
  TaxSettings _tax = const TaxSettings();
  List<double> _quickCash = List.of(QuickCashSettings.defaults);

  @override
  void initState() {
    super.initState();
    sl<TaxSettingsStore>().read().then((settings) {
      if (mounted) setState(() => _tax = settings);
    });
    QuickCashSettings.load().then((values) {
      if (mounted) setState(() => _quickCash = values);
    });
  }

  @override
  void dispose() {
    _notesController.dispose();
    _paidAmountController.dispose();
    _receivedController.dispose();
    super.dispose();
  }

  double _total(CartState cart) {
    final tax = _tax.active ? _tax.taxFor(cart.totalPrice) : 0.0;
    return Money.round(cart.totalPrice + tax);
  }

  void _setReceived(double value) {
    _receivedController.text = value.toStringAsFixed(2);
    context.read<CheckoutBloc>().add(SetReceivedCashEvent(value));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wide = AppBreakpoints.isDesktop(context);

    return BlocConsumer<CheckoutBloc, CheckoutState>(
      listener: (context, state) {
        context.showStateHandler(
          isLoading: state.status == CheckoutStatus.submitting,
          isError: state.status == CheckoutStatus.error,
          isSuccess: state.status == CheckoutStatus.success,
          errorMessage: state.errorMessage,
          // علامة النجاح بتظهر الأول، وبعدها الشاشة تقفل، عشان الكاشير
          // يشوف إن الفاتورة اتسجلت فعلًا.
          onSuccess: () {
            context.read<BusinessCubit>().load();
            context.read<CartBloc>().add(ClearCartEvent());
            context.read<PosCatalogBloc>().add(const LoadPosCatalogEvent());
            // الوردية بتتحرك مع كل فاتورة، فبنحدّث أرقامها على طول.
            context.read<ShiftsCubit>().refreshTotals();
            final pageContext = context;
            final order = state.completedOrder;
            final print = state.action == CheckoutAction.print;
            final business = pageContext.read<BusinessCubit>().state.data;
            showAppSuccessOverlay(
              pageContext,
              StringsManager.checkoutSuccess.lang,
            ).then((_) async {
              if (!pageContext.mounted) return;
              if (print && order != null) {
                await Navigator.of(pageContext).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PrintPreviewPage(
                      document: InvoiceDocument.fromOrder(
                        order,
                        storeName: business.storeName,
                        storePhone: business.storePhone,
                        storeAddress: business.storeAddress,
                      ),
                    ),
                  ),
                );
              }
              // الفاتورة اتسجلت، فعدّاد التجربة لازم يتحدّث على الرئيسية.
              sl<LicenseCubit>().refresh();
              if (pageContext.mounted) pageContext.pop();
            });
          },
        );
      },
      builder: (context, checkoutState) {
        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: PageHeader(
            title: StringsManager.checkoutTitle.lang,
            showBackButton: true,
          ),
          body: BlocBuilder<CartBloc, CartState>(
            builder: (context, cartState) {
              if (cartState.isEmpty) {
                return Center(
                  child: Text(
                    StringsManager.posEmptyCart.lang,
                    style: TextStyle(
                      fontSize: 16,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                );
              }

              final total = _total(cartState);
              final shift = context.watch<ShiftsCubit>().state.current;
              final staff = context.watch<StaffSessionCubit>().state.staff;
              final allowed = canDo(context, StaffPermission.sell);
              final canPay = shift != null && allowed;

              final received = checkoutState.receivedCash > 0
                  ? checkoutState.receivedCash
                  : total;
              final change = Money.round(received - total);
              final cashShort =
                  checkoutState.paymentMethod == PaymentMethod.cash
                      ? change < 0
                      : false;
              final debt = checkoutState.paymentMethod == PaymentMethod.debt;
              final canSubmit = canPay &&
                  !cashShort &&
                  (!debt ||
                      (checkoutState.customerId != null &&
                          checkoutState.customerId!.isNotEmpty));

              final summary = _OrderSummary(
                cart: cartState,
                tax: _tax,
                total: total,
              );
              final payment = _PaymentPanel(
                total: total,
                received: received,
                change: change,
                quickCash: _quickCash,
                receivedController: _receivedController,
                paidAmountController: _paidAmountController,
                notesController: _notesController,
                receiptPath: _receiptPath,
                onReceiptChanged: (path) => setState(() => _receiptPath = path),
                onQuickCash: _setReceived,
                onReceivedChanged: (value) => context.read<CheckoutBloc>().add(
                      SetReceivedCashEvent(value),
                    ),
                canSubmit: canSubmit,
                shift: shift,
                staffName: staff?.name,
                allowed: allowed,
                onOpenShift: () async {
                  final opened = await showOpenShiftDialog(context);
                  if (opened && context.mounted) {
                    context.read<ShiftsCubit>().load();
                  }
                },
                onSubmit: (action) {
                  context.read<CheckoutBloc>().add(
                        SubmitCheckoutEvent(
                          items: cartState.items,
                          totalAmount: total,
                          notes: _notesController.text,
                          receiptPath: _receiptPath,
                          action: action,
                          shiftId: shift?.id ?? '',
                          staffId: staff?.id ?? '',
                          staffName: staff?.name ?? '',
                        ),
                      );
                },
              );

              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: wide
                      ? Padding(
                          padding: const EdgeInsets.all(AppSpacing.s4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: summary),
                              const SizedBox(width: AppSpacing.s4),
                              SizedBox(width: 460, child: payment),
                            ],
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.all(AppSpacing.s4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              summary,
                              const SizedBox(height: AppSpacing.s4),
                              payment,
                            ],
                          ),
                        ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// ملخص الفاتورة: السطور، وقبل الضريبة، والضريبة، والإجمالي.
class _OrderSummary extends StatelessWidget {
  const _OrderSummary({
    required this.cart,
    required this.tax,
    required this.total,
  });

  final CartState cart;
  final TaxSettings tax;
  final double total;

  Widget _amountRow(String label, double value, TextStyle style) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value.money, style: style),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          StringsManager.checkoutOrderSummary.lang,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.s2),
        Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: cart.items.length,
            separatorBuilder: (_, __) => Divider(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
              height: 1,
            ),
            itemBuilder: (context, index) {
              final item = cart.items[index];
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.product.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            // السعر اللي هيتحاسب عليه فعلاً، مش سعر الكتالوج
                            // لو اتغير في السلة.
                            item.customPrice.price,
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '×${arabicNumber(item.quantity)}',
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s3),
                    Text(
                      item.subtotal.money,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.s3),
        Container(
          padding: const EdgeInsets.all(AppSpacing.s3),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: theme.colorScheme.primary.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (tax.active) ...[
                _amountRow(
                  'checkout_before_tax'.lang,
                  cart.totalPrice,
                  TextStyle(
                    fontSize: 13,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                _amountRow(
                  'checkout_tax_line'.trArgs(args: ['${tax.ratePercent}']),
                  tax.taxFor(cart.totalPrice),
                  TextStyle(
                    fontSize: 13,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    StringsManager.posTotal.lang,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    total.money,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// لوحة الدفع: طريقة الدفع، الفلوس المستلمة، الباقي، والزرارين.
class _PaymentPanel extends StatelessWidget {
  const _PaymentPanel({
    required this.total,
    required this.received,
    required this.change,
    required this.quickCash,
    required this.receivedController,
    required this.paidAmountController,
    required this.notesController,
    required this.receiptPath,
    required this.onReceiptChanged,
    required this.onQuickCash,
    required this.onReceivedChanged,
    required this.canSubmit,
    required this.shift,
    required this.staffName,
    required this.allowed,
    required this.onOpenShift,
    required this.onSubmit,
  });

  final double total;
  final double received;
  final double change;
  final List<double> quickCash;
  final TextEditingController receivedController;
  final TextEditingController paidAmountController;
  final TextEditingController notesController;
  final String? receiptPath;
  final ValueChanged<String?> onReceiptChanged;
  final ValueChanged<double> onQuickCash;
  final ValueChanged<double> onReceivedChanged;
  final bool canSubmit;
  final dynamic shift;
  final String? staffName;
  final bool allowed;
  final Future<void> Function() onOpenShift;
  final void Function(CheckoutAction action) onSubmit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final checkout = context.watch<CheckoutBloc>().state;
    final method = checkout.paymentMethod;
    final debt = method == PaymentMethod.debt;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.s4),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // الوردية والموظف: مين بيبيع دلوقتي.
          Row(
            children: [
              Icon(Icons.badge_outlined, size: 18, color: scheme.primary),
              const SizedBox(width: AppSpacing.s2),
              Expanded(
                child: Text(
                  shift == null
                      ? 'shift.none_open'.lang
                      : '${'shift.open_with'.lang}: ${staffName ?? shift.staffName}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: shift == null ? scheme.error : scheme.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (shift == null) ...[
            const SizedBox(height: AppSpacing.s2),
            AppOutlinedButton(
              text: 'shift.open_action'.lang,
              icon: Icons.play_arrow_rounded,
              onPressed: () => onOpenShift(),
            ),
          ],
          if (!allowed) ...[
            const SizedBox(height: AppSpacing.s2),
            Text(
              'staff.no_permission_body'.trArgs(
                args: ['staff.perm_sell'.lang, staffName ?? '—'],
              ),
              style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
            ),
          ],
          const SizedBox(height: AppSpacing.s3),
          Text(
            StringsManager.checkoutPaymentMethod.lang,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.s2),
          Row(
            children: [
              _methodChip(
                context,
                PaymentMethod.cash,
                StringsManager.checkoutCash.lang,
                AppIcons.payments,
              ),
              const SizedBox(width: AppSpacing.s2),
              _methodChip(
                context,
                PaymentMethod.card,
                StringsManager.checkoutCard.lang,
                AppIcons.wallet,
              ),
              const SizedBox(width: AppSpacing.s2),
              _methodChip(
                context,
                PaymentMethod.debt,
                StringsManager.checkoutDebt.lang,
                AppIcons.debts,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s4),
          if (debt) ...[
            Text(
              StringsManager.checkoutCustomer.lang,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  hint: Text(StringsManager.checkoutSelectCustomer.lang),
                  value:
                      context.watch<ProcessLookupsCubit>().state.customers.any(
                                (c) => c.id == checkout.customerId,
                              )
                          ? checkout.customerId
                          : null,
                  items: context
                      .watch<ProcessLookupsCubit>()
                      .state
                      .customers
                      .map(
                        (c) => DropdownMenuItem<String>(
                          value: c.id,
                          child: Text(
                            '${c.name} (${c.totalDebt.money} ${StringsManager.debtsDebtSuffix.lang})',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val == null) return;
                    final customer = context
                        .read<ProcessLookupsCubit>()
                        .state
                        .customers
                        .firstWhere((c) => c.id == val);
                    context.read<CheckoutBloc>().add(
                          SelectCustomerForDebtEvent(
                            customerId: customer.id,
                            customerName: customer.name,
                          ),
                        );
                  },
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s3),
            AppTextField(
              controller: paidAmountController,
              label: StringsManager.checkoutReceivedAmount.lang,
              hint: '0',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (val) => context.read<CheckoutBloc>().add(
                    SetPaidAmountEvent(double.tryParse(val) ?? 0),
                  ),
            ),
          ] else ...[
            AppTextField(
              controller: receivedController,
              label: 'checkout_received_cash'.lang,
              hint: total.toStringAsFixed(0),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (val) => onReceivedChanged(double.tryParse(val) ?? 0),
            ),
            const SizedBox(height: AppSpacing.s2),
            Wrap(
              spacing: AppSpacing.s2,
              runSpacing: AppSpacing.s2,
              children: [
                for (final amount in quickCash) _cashChip(context, amount),
                _exactChip(context),
              ],
            ),
            const SizedBox(height: AppSpacing.s3),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.s3,
                vertical: AppSpacing.s3,
              ),
              decoration: BoxDecoration(
                color: (change < 0 ? scheme.error : scheme.primary).withValues(
                  alpha: 0.08,
                ),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      change < 0
                          ? 'checkout_remaining'.lang
                          : 'checkout_change'.lang,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    (change < 0 ? -change : change).money,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: change < 0 ? scheme.error : scheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.s3),
          AppTextField(
            controller: notesController,
            label: StringsManager.checkoutNotes.lang,
            hint: StringsManager.checkoutNotesHint.lang,
            maxLines: 2,
          ),
          const SizedBox(height: AppSpacing.s3),
          ReceiptAttachmentField(
            receiptPath: receiptPath,
            onChanged: onReceiptChanged,
          ),
          const SizedBox(height: AppSpacing.s4),
          Row(
            children: [
              Expanded(
                child: AppOutlinedButton(
                  text: 'checkout_pay_save'.lang,
                  icon: Icons.save_outlined,
                  height: 50,
                  onPressed:
                      canSubmit ? () => onSubmit(CheckoutAction.save) : null,
                ),
              ),
              const SizedBox(width: AppSpacing.s3),
              Expanded(
                child: AppButton(
                  text: 'checkout_pay_print'.lang,
                  icon: Icons.print_outlined,
                  onPressed:
                      canSubmit ? () => onSubmit(CheckoutAction.print) : null,
                ),
              ),
            ],
          ),
          if (checkout.status == CheckoutStatus.submitting) ...[
            const SizedBox(height: AppSpacing.s2),
            const LinearProgressIndicator(minHeight: 2),
          ],
        ],
      ),
    );
  }

  Widget _methodChip(
    BuildContext context,
    PaymentMethod method,
    String label,
    dynamic icon,
  ) {
    final theme = Theme.of(context);
    final selected =
        context.watch<CheckoutBloc>().state.paymentMethod == method;
    return Expanded(
      child: GestureDetector(
        onTap: () =>
            context.read<CheckoutBloc>().add(SetPaymentMethodEvent(method)),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? theme.colorScheme.primary.withValues(alpha: 0.10)
                : theme.colorScheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              AppIcon(
                icon,
                size: 20,
                color: selected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  color: selected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cashChip(BuildContext context, double amount) {
    final theme = Theme.of(context);
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(72, 44),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      onPressed: () => onQuickCash(amount),
      child: Text(
        arabicNumber(
          amount == amount.roundToDouble()
              ? amount.toStringAsFixed(0)
              : amount.toStringAsFixed(2),
        ),
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
      ),
    );
  }

  Widget _exactChip(BuildContext context) {
    return FilledButton.tonal(
      style: FilledButton.styleFrom(
        minimumSize: const Size(90, 44),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      onPressed: () => onQuickCash(total),
      child: Text(
        'checkout_exact'.lang,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      ),
    );
  }
}
