import 'package:baseet/features/pos/presentation/blocs/cart/cart_bloc.dart';
import 'package:baseet/features/pos/presentation/blocs/cart/cart_event.dart';
import 'package:flutter_test/flutter_test.dart';

import '../domain/checkout_test.dart' show product;

/// سعر السطر: بيتكتب في السلة، وبيوصل للفاتورة زي ما هو.
void main() {
  test('سعر السطر بيتغير والإجمالي بيتحسب بيه', () async {
    final bloc = CartBloc();
    bloc.add(AddProductToCartEvent(product, quantity: 2));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.totalPrice, 2 * product.sellPrice);

    bloc.add(UpdateItemPriceEvent(product.id, 80));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.items.single.customPrice, 80);
    expect(bloc.state.items.single.subtotal, 160);
    expect(bloc.state.totalPrice, 160);
  });

  test('سعر سالب أو مش رقم بيتجاهل', () async {
    final bloc = CartBloc();
    bloc.add(AddProductToCartEvent(product, quantity: 1));
    await Future<void>.delayed(Duration.zero);
    final before = bloc.state.totalPrice;

    bloc.add(UpdateItemPriceEvent(product.id, -5));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.totalPrice, before);

    bloc.add(UpdateItemPriceEvent(product.id, double.nan));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.totalPrice, before);
  });

  test('الكمية بتتكتب من غير ما السعر يتغير', () async {
    final bloc = CartBloc();
    bloc.add(AddProductToCartEvent(product, quantity: 1));
    await Future<void>.delayed(Duration.zero);
    bloc.add(UpdateItemPriceEvent(product.id, 80));
    await Future<void>.delayed(Duration.zero);
    bloc.add(UpdateItemQuantityEvent(product.id, 3));
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.items.single.customPrice, 80);
    expect(bloc.state.items.single.subtotal, 240);
  });
}
