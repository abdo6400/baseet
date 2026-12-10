/// مين اللي بيعمل العملية دلوقتي: الموظف اللي فاتح البرنامج على الجهاز ده.
///
/// بيتسجل مع كل عملية في سجل التدقيق ومع كل فاتورة ووردية، عشان أي حركة
/// يبقى معروف مين عملها. لو مفيش موظف محدد بعد (أول تشغيل)، بيبقى النظام.
class Actor {
  final String id;
  final String name;
  const Actor({required this.id, required this.name});

  static const Actor system = Actor(id: 'system', name: 'النظام');

  bool get isSystem => id == system.id;

  @override
  bool operator ==(Object other) =>
      other is Actor && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}

abstract class ActorContext {
  Actor get actor;
  void setActor(Actor actor);
}

class MutableActorContext implements ActorContext {
  MutableActorContext([Actor initial = Actor.system]) : _actor = initial;

  Actor _actor;

  @override
  Actor get actor => _actor;

  @override
  void setActor(Actor actor) => _actor = actor;
}
