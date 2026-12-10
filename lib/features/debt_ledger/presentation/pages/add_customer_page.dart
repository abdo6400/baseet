import 'package:baseet/core/common/widgets/desktop/editor_overlay.dart';
import 'package:baseet/core/common/breakpoints.dart';
import 'package:baseet/app/router/app_routes.dart';
import 'package:baseet/app/di/global_locator.dart';
import 'package:baseet/features/business/presentation/cubits/business_cubit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:baseet/core/common/widgets/form/app_text_field.dart';
import 'package:baseet/core/common/widgets/layout/page_header.dart';
import 'package:baseet/core/extensions/state_handle_extension.dart';
import 'package:baseet/core/extensions/translation_extension.dart';
import 'package:baseet/core/utils/strings_manager.dart';
import 'package:baseet/features/debt_ledger/domain/entities/customer_entity.dart';
import 'package:baseet/features/debt_ledger/presentation/blocs/add_customer/add_customer_bloc.dart';
import 'package:baseet/features/debt_ledger/presentation/blocs/add_customer/add_customer_event.dart';
import 'package:baseet/features/debt_ledger/presentation/blocs/add_customer/add_customer_state.dart';
import 'package:baseet/features/debt_ledger/presentation/blocs/customers_list/customers_list_bloc.dart';
import 'package:baseet/features/debt_ledger/presentation/blocs/customers_list/customers_list_event.dart';

/// إضافة عميل: حوار على الديسكتوب، وصفحة كاملة على الموبايل.
Future<void> openAddCustomer(BuildContext context) async {
  if (!AppBreakpoints.isDesktop(context)) {
    await context.push(AppRoutes.addCustomer);
    return;
  }
  await showEditorOverlay<void>(
    context,
    maxWidth: 520,
    child: BlocProvider(
      create: (_) => sl<AddCustomerBloc>(),
      child: const AddCustomerPage(embedded: true),
    ),
  );
}

class AddCustomerPage extends StatefulWidget {
  /// جوه حوار على الديسكتوب: بدون Scaffold وبارتفاع على قد المحتوى.
  final bool embedded;
  const AddCustomerPage({super.key, this.embedded = false});

  @override
  State<AddCustomerPage> createState() => _AddCustomerPageState();
}

class _AddCustomerPageState extends State<AddCustomerPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _limitController = TextEditingController();
  final _openingController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _limitController.dispose();
    _openingController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _onSave() {
    if (_formKey.currentState?.validate() ?? false) {
      final customer = CustomerEntity(
        id: '',
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        totalDebt: double.tryParse(_openingController.text) ?? 0,
        creditLimit: double.tryParse(_limitController.text) ?? 3000.0,
        address: _addressController.text.trim().isNotEmpty
            ? _addressController.text.trim()
            : null,
        notes: _notesController.text.trim().isNotEmpty
            ? _notesController.text.trim()
            : null,
      );

      context.read<AddCustomerBloc>().add(SubmitAddCustomerEvent(customer));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocConsumer<AddCustomerBloc, AddCustomerState>(
      listener: (context, state) {
        context.showStateHandler(
          isLoading: state.status == AddCustomerStatus.submitting,
          isError: state.status == AddCustomerStatus.error,
          isSuccess: state.status == AddCustomerStatus.success,
          errorMessage: state.errorMessage,
          successMessage: StringsManager.addCustomerSuccess.lang,
          onSuccess: () {
            context.read<BusinessCubit>().load();
            context.read<CustomersListBloc>().add(
                  const LoadCustomersListEvent(),
                );
            context.pop();
          },
        );
      },
      builder: (context, state) => widget.embedded
          ? _dialogBody(context)
          : Scaffold(
              backgroundColor: theme.scaffoldBackgroundColor,
              appBar: PageHeader(
                title: StringsManager.addCustomerTitle.lang,
                showBackButton: true,
              ),
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ..._fields(context),
                      const SizedBox(height: 32),
                      _saveButton(),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  /// حقول العميل — نفسها في الصفحة (الموبايل) والحوار (الديسكتوب).
  List<Widget> _fields(BuildContext context) => [
        AppTextField(
          controller: _nameController,
          autofocus: true,
          textInputAction: TextInputAction.next,
          label: StringsManager.addCustomerName.lang,
          hint: StringsManager.addCustomerNameHint.lang,
          validator: (val) => val == null || val.trim().isEmpty
              ? StringsManager.commonRequired.lang
              : null,
        ),
        const SizedBox(height: 16),
        AppTextField(
          controller: _phoneController,
          label: StringsManager.addCustomerPhone.lang,
          hint: StringsManager.addCustomerPhoneHint.lang,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _onSave(),
        ),
        const SizedBox(height: 16),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text('simple.more_details'.lang),
          children: [
            AppTextField(
              controller: _openingController,
              label: 'simple.opening_debt'.lang,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (value) {
                if ((value ?? '').isEmpty) return null;
                final amount = double.tryParse(value!);
                return amount == null || !amount.isFinite || amount < 0
                    ? 'simple.valid_number'.lang
                    : null;
              },
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _limitController,
              label: StringsManager.addCustomerCreditLimit.lang,
              hint: StringsManager.addCustomerLimitHint.lang,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _addressController,
              label: StringsManager.addCustomerAddress.lang,
              hint: StringsManager.addCustomerAddressHint.lang,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _notesController,
              label: StringsManager.addCustomerNotes.lang,
              hint: StringsManager.addCustomerNotesHint.lang,
              maxLines: 3,
            ),
          ],
        ),
      ];

  Widget _saveButton() => FilledButton.icon(
        onPressed: _onSave,
        icon: const Icon(Icons.check),
        label: Text(StringsManager.addCustomerSave.lang),
      );

  /// جسم الحوار: عنوان، محتوى بارتفاعه الطبيعي، وشريط أزرار في الآخر.
  Widget _dialogBody(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 8, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  StringsManager.addCustomerTitle.lang,
                  style: theme.textTheme.titleLarge,
                ),
              ),
              IconButton(
                tooltip: StringsManager.commonCancel.lang,
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: _fields(context),
              ),
            ),
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: Text(StringsManager.commonCancel.lang),
              ),
              const SizedBox(width: 12),
              _saveButton(),
            ],
          ),
        ),
      ],
    );
  }
}
