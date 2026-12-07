/// حالة التفعيل: تجربة شغالة، تجربة خلصت، أو البرنامج متفعل.
enum LicenseState { trial, trialEnded, activated }

/// حالة البرنامج على الجهاز ده، وكل الأرقام اللي الشاشة بتعرضها.
class LicenseStatus {
  const LicenseStatus({
    required this.state,
    required this.invoicesUsed,
    required this.daysUsed,
    this.invoicesLimit = 50,
    this.daysLimit = 30,
  });

  final LicenseState state;
  final int invoicesUsed;
  final int daysUsed;
  final int invoicesLimit;
  final int daysLimit;

  bool get isActivated => state == LicenseState.activated;
  bool get canCreateRecords => state != LicenseState.trialEnded;

  int get invoicesLeft =>
      (invoicesLimit - invoicesUsed).clamp(0, invoicesLimit);
  int get daysLeft => (daysLimit - daysUsed).clamp(0, daysLimit);

  /// التجربة بتخلص باللي يخلص الأول: عدد الفواتير ولا المدة.
  bool get daysRunOutFirst => daysLeft <= invoicesLeft;

  /// العدد الباقي من اللي هيخلص الأول، وهو اللي بيتعرض في سطر الرئيسية.
  int get remainingOfFirstLimit => daysRunOutFirst ? daysLeft : invoicesLeft;
}
