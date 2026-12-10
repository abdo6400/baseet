import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:baseet/core/common/widgets/icon/app_icon.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/theme/tokens/app_radius.dart';
import 'package:baseet/core/theme/tokens/app_spacing.dart';
import 'package:baseet/core/utils/app_icons.dart';
import 'package:baseet/features/printing/domain/invoice_document.dart';

import '../cubits/returns_cubit.dart';

import 'package:baseet/core/utils/money.dart';

/// شاشة المرتجع: بتحدد كام حبة رجعت من كل صنف والسبب، وبعدها البضاعة
/// بترجع للمخزون وحساب العميل بيتظبط.
class ReturnPage extends StatefulWidget {
  const ReturnPage({super.key, required this.document, required this.orderId});

  final InvoiceDocument document;
  final String orderId;

  @override
  State<ReturnPage> createState() => _ReturnPageState();
}

class _ReturnPageState extends State<ReturnPage> {
  final Map<String, int> _quantities = {};
  final TextEditingController _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  double get _total => widget.document.lines.fold<double>(
        0,
        (sum, line) => sum + line.price * (_quantities[line.productId] ?? 0),
      );

  int get _pickedCount =>
      _quantities.values.fold(0, (sum, quantity) => sum + quantity);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocListener<ReturnsCubit, ReturnsState>(
      listenWhen: (previous, current) => current.done != null,
      listener: (context, state) {
        // بنرجع لشاشة الفاتورة بعد ما المرتجع اتسجل.
        Navigator.of(context).pop(state.done);
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text('simple.return_title'.lang),
          actions: [
            IconButton(
              tooltip: 'simple.close'.lang,
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const AppIcon(AppIcons.close),
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.s4),
              children: [
                Text(
                  '${'simple.invoice'.lang} ${widget.document.invoiceNumber}',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.s1),
                Text(
                  'simple.return_hint'.lang,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.s4),
                for (final line in widget.document.lines)
                  _ReturnLineRow(
                    line: line,
                    quantity: _quantities[line.productId] ?? 0,
                    onChanged: (value) => setState(() {
                      if (value <= 0) {
                        _quantities.remove(line.productId);
                      } else {
                        _quantities[line.productId] = value;
                      }
                    }),
                  ),
                const SizedBox(height: AppSpacing.s3),
                TextField(
                  controller: _reason,
                  decoration: InputDecoration(
                    labelText: 'simple.return_reason'.lang,
                  ),
                ),
                const SizedBox(height: AppSpacing.s4),
                Row(
                  children: [
                    Text(
                      'simple.return_total'.lang,
                      style: theme.textTheme.titleSmall,
                    ),
                    const Spacer(),
                    Text(
                      _total.money,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s3),
                BlocBuilder<ReturnsCubit, ReturnsState>(
                  builder: (context, state) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (state.error != null) ...[
                        Text(
                          state.error!.lang,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                        const SizedBox(height: AppSpacing.s2),
                      ],
                      FilledButton(
                        onPressed: state.busy || _pickedCount == 0
                            ? null
                            : () => context.read<ReturnsCubit>().returnItems(
                                  orderId: widget.orderId,
                                  quantities:
                                      Map<String, int>.from(_quantities),
                                  reason: _reason.text.trim().isEmpty
                                      ? null
                                      : _reason.text.trim(),
                                ),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: Text('simple.return_confirm'.lang),
                      ),
                      const SizedBox(height: AppSpacing.s2),
                      OutlinedButton(
                        onPressed:
                            state.busy ? null : () => _confirmVoid(context),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: Text('simple.void_invoice'.lang),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmVoid(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('simple.void_invoice'.lang),
        content: Text('simple.void_warning'.lang),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text('common_cancel'.lang),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text('simple.void_invoice'.lang),
          ),
        ],
      ),
    );
    if (yes == true && context.mounted) {
      context.read<ReturnsCubit>().voidSale(
            widget.orderId,
            reason: _reason.text.trim().isEmpty ? null : _reason.text.trim(),
          );
    }
  }
}

class _ReturnLineRow extends StatelessWidget {
  const _ReturnLineRow({
    required this.line,
    required this.quantity,
    required this.onChanged,
  });

  final InvoiceLine line;
  final int quantity;
  final ValueChanged<int> onChanged;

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
                Text(line.name, style: theme.textTheme.titleSmall),
                Text(
                  '${line.quantity} × ${line.price.money}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: quantity > 0 ? () => onChanged(quantity - 1) : null,
            icon: const Icon(Icons.remove_circle_outline),
          ),
          Text('$quantity', style: theme.textTheme.titleMedium),
          IconButton(
            onPressed:
                quantity < line.quantity ? () => onChanged(quantity + 1) : null,
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
    );
  }
}
