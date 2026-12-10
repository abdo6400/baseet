/// أنواع العمليات اللي بتتسجل في سجل التدقيق.
///
/// كل عملية ليها مفتاح ترجمة للعرض، ومجموعة بتسهّل الفلترة: فلوس، مخزون،
/// إدارة. السجل نفسه بيضيف بس — مفيش تعديل ولا حذف من الواجهة.
enum AuditAction {
  sale('audit.action_sale', AuditGroup.money),
  saleReturn('audit.action_sale_return', AuditGroup.money),
  invoiceVoid('audit.action_invoice_void', AuditGroup.money),
  debtPayment('audit.action_debt_payment', AuditGroup.money),
  purchase('audit.action_purchase', AuditGroup.money),
  supplierPayment('audit.action_supplier_payment', AuditGroup.money),
  customerSaved('audit.action_customer_saved', AuditGroup.money),
  supplierSaved('audit.action_supplier_saved', AuditGroup.money),
  productAdded('audit.action_product_added', AuditGroup.stock),
  productUpdated('audit.action_product_updated', AuditGroup.stock),
  categoryAdded('audit.action_category_added', AuditGroup.stock),
  priceOverridden('audit.action_price_overridden', AuditGroup.money),
  shiftOpened('audit.action_shift_opened', AuditGroup.people),
  shiftClosed('audit.action_shift_closed', AuditGroup.people),
  staffSaved('audit.action_staff_saved', AuditGroup.people),
  staffDeleted('audit.action_staff_deleted', AuditGroup.people),
  settingsUpdated('audit.action_settings_updated', AuditGroup.management),
  dataCleared('audit.action_data_cleared', AuditGroup.management),
  dataRestored('audit.action_data_restored', AuditGroup.management),
  backupExported('audit.action_backup_exported', AuditGroup.management),
  backupRestored('audit.action_backup_restored', AuditGroup.management),
  csvExported('audit.action_csv_exported', AuditGroup.management);

  const AuditAction(this.labelKey, this.group);

  final String labelKey;
  final AuditGroup group;

  static AuditAction? fromName(String? name) {
    for (final action in values) {
      if (action.name == name) return action;
    }
    return null;
  }
}

enum AuditGroup { money, stock, people, management }
