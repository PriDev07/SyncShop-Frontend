import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../core/socket_client.dart';
import '../core/api_client.dart';

// Class representing a local cart item for Solo orders
class SoloCartItem {
  final Product product;
  final int quantity;

  SoloCartItem({required this.product, required this.quantity});

  SoloCartItem copyWith({Product? product, int? quantity}) {
    return SoloCartItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
    );
  }
}

// Socket Connection Status Provider
final socketConnectedProvider = StateProvider<bool>((ref) => false);

// Socket Error message Provider
final socketErrorProvider = StateProvider<String?>((ref) => null);

// Current User's Participant ID in the Session
final currentParticipantIdProvider = StateProvider<String?>((ref) => null);

// Order ID of the placed order (Group or Solo)
final orderPlacementProvider = StateProvider<String?>((ref) => null);

// Group Session Provider
class SessionNotifier extends StateNotifier<Session?> {
  SessionNotifier() : super(null);

  void setSession(Session session) => state = session;
  void clear() => state = null;
  void markCompleted() {
    if (state != null) {
      state = state!.copyWith(status: 'COMPLETED');
    }
  }
}
final sessionProvider = StateNotifierProvider<SessionNotifier, Session?>((ref) => SessionNotifier());

// Session Participants Provider
class ParticipantsNotifier extends StateNotifier<List<Participant>> {
  ParticipantsNotifier() : super([]);

  void updateFromSocket(List<dynamic> jsonList) {
    state = jsonList.map((e) => Participant.fromJson(e as Map<String, dynamic>)).toList();
  }
  void clear() => state = [];
}
final participantsProvider = StateNotifierProvider<ParticipantsNotifier, List<Participant>>((ref) => ParticipantsNotifier());

// Group Session Shared Cart Items Provider
class CartNotifier extends StateNotifier<List<CartItem>> {
  CartNotifier() : super([]);

  void updateFromSocket(List<dynamic> jsonList) {
    state = jsonList.map((e) => CartItem.fromJson(e as Map<String, dynamic>)).toList();
  }
  void clear() => state = [];
}
final cartProvider = StateNotifierProvider<CartNotifier, List<CartItem>>((ref) => CartNotifier());

// Live Stock Counts Provider (productId -> availableStock)
class StockNotifier extends StateNotifier<Map<String, int>> {
  StockNotifier() : super({});

  void updateFromSocket(List<dynamic> jsonList) {
    final Map<String, int> newStock = {};
    for (final item in jsonList) {
      newStock[item['productId'] as String] = item['availableStock'] as int;
    }
    state = newStock;
  }

  void updateSingleStock(String productId, int availableStock) {
    state = {...state, productId: availableStock};
  }
  void clear() => state = {};
}
final stockProvider = StateNotifierProvider<StockNotifier, Map<String, int>>((ref) => StockNotifier());

// Solo (Local-only) Cart Provider
class SoloCartNotifier extends StateNotifier<List<SoloCartItem>> {
  SoloCartNotifier() : super([]);

  void addItem(Product product, int quantity) {
    final existingIndex = state.indexWhere((item) => item.product.id == product.id);
    if (existingIndex >= 0) {
      final existing = state[existingIndex];
      state = [
        ...state.sublist(0, existingIndex),
        existing.copyWith(quantity: existing.quantity + quantity),
        ...state.sublist(existingIndex + 1),
      ];
    } else {
      state = [...state, SoloCartItem(product: product, quantity: quantity)];
    }
  }

  void updateQuantity(String productId, int quantity) {
    if (quantity <= 0) {
      removeItem(productId);
      return;
    }
    state = state.map((item) {
      if (item.product.id == productId) {
        return item.copyWith(quantity: quantity);
      }
      return item;
    }).toList();
  }

  void removeItem(String productId) {
    state = state.where((item) => item.product.id != productId).toList();
  }

  void clear() => state = [];
}
final soloCartProvider = StateNotifierProvider<SoloCartNotifier, List<SoloCartItem>>((ref) => SoloCartNotifier());

// Socket stream provider implementation
final socketStreamProvider = StreamProvider<dynamic>((ref) {
  final socketClient = ref.watch(socketClientProvider);
  
  // Emits connection updates as a Stream of Socket instances
  final controller = StreamController<dynamic>();
  
  ref.listen<bool>(socketConnectedProvider, (previous, next) {
    if (next && socketClient.socket != null) {
      controller.add(socketClient.socket!);
    }
  });

  if (ref.read(socketConnectedProvider) && socketClient.socket != null) {
    controller.add(socketClient.socket!);
  }

  ref.onDispose(() {
    controller.close();
  });

  return controller.stream;
});

// Catalog Products Future Provider
final productsFutureProvider = FutureProvider<List<Product>>((ref) async {
  final data = await apiClient.getProducts();
  final productsJson = data['products'] as List<dynamic>;
  final products = productsJson.map((e) => Product.fromJson(e as Map<String, dynamic>)).toList();
  
  // Initialize stockProvider with snapshot data
  final stockJson = data['stockSnapshot'] as List<dynamic>;
  ref.read(stockProvider.notifier).updateFromSocket(stockJson);
  
  return products;
});
