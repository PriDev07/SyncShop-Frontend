import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../providers/providers.dart';
import 'constants.dart';

class SocketClient {
  final Ref _ref;
  IO.Socket? _socket;

  IO.Socket? get socket => _socket;

  SocketClient(this._ref);

  void connect(String sessionId, String participantId) {
    if (_socket != null) {
      _socket!.disconnect();
    }

    // Initialize Socket.IO connection
    _socket = IO.io(
      AppConstants.socketUrl,
      IO.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .enableAutoConnect()
          .build(),
    );

    _socket!.onConnect((_) {
      _ref.read(socketConnectedProvider.notifier).state = true;
      // Immediately emit join_session after socket connection is established
      _socket!.emit('join_session', {
        'sessionId': sessionId,
        'participantId': participantId,
      });
    });

    _socket!.onDisconnect((_) {
      _ref.read(socketConnectedProvider.notifier).state = false;
    });

    // Handle cart:updated
    _socket!.on('cart:updated', (data) {
      final cartJsonList = data['cartItems'] as List<dynamic>;
      final stockJsonList = data['stockSnapshot'] as List<dynamic>;
      
      _ref.read(cartProvider.notifier).updateFromSocket(cartJsonList);
      _ref.read(stockProvider.notifier).updateFromSocket(stockJsonList);
    });

    // Handle participants:updated
    _socket!.on('participants:updated', (data) {
      final participantsJsonList = data['participants'] as List<dynamic>;
      _ref.read(participantsProvider.notifier).updateFromSocket(participantsJsonList);
    });

    // Handle stock:updated
    _socket!.on('stock:updated', (data) {
      _ref.read(stockProvider.notifier).updateSingleStock(
        data['productId'] as String,
        data['availableStock'] as int,
      );
    });

    // Handle order:placed
    _socket!.on('order:placed', (data) {
      final orderId = data['orderId'] as String;
      _ref.read(orderPlacementProvider.notifier).state = orderId;
      // Mark session as completed
      _ref.read(sessionProvider.notifier).markCompleted();
    });

    // Handle error
    _socket!.on('error', (data) {
      final errorMsg = data['message'] as String? ?? 'An error occurred';
      _ref.read(socketErrorProvider.notifier).state = errorMsg;
    });
  }

  void disconnect() {
    if (_socket != null) {
      _socket!.disconnect();
      _socket = null;
    }
    _ref.read(socketConnectedProvider.notifier).state = false;
  }

  void addItem(String sessionId, String participantId, String productId, int quantity) {
    _socket?.emit('cart:add_item', {
      'sessionId': sessionId,
      'participantId': participantId,
      'productId': productId,
      'quantity': quantity,
    });
  }

  void updateQuantity(String sessionId, String participantId, String cartItemId, int quantity) {
    _socket?.emit('cart:update_quantity', {
      'sessionId': sessionId,
      'participantId': participantId,
      'cartItemId': cartItemId,
      'quantity': quantity,
    });
  }

  void removeItem(String sessionId, String participantId, String cartItemId) {
    _socket?.emit('cart:remove_item', {
      'sessionId': sessionId,
      'participantId': participantId,
      'cartItemId': cartItemId,
    });
  }

  void setReady(String sessionId, String participantId, bool isReady) {
    _socket?.emit('participant:ready', {
      'sessionId': sessionId,
      'participantId': participantId,
      'isReady': isReady,
    });
  }

  void placeOrder(String sessionId, String participantId) {
    _socket?.emit('order:place', {
      'sessionId': sessionId,
      'participantId': participantId,
    });
  }

  void leaveSession(String sessionId, String participantId) {
    _socket?.emit('leave_session', {
      'sessionId': sessionId,
      'participantId': participantId,
    });
  }
}

final socketClientProvider = Provider<SocketClient>((ref) {
  final client = SocketClient(ref);
  ref.onDispose(() {
    client.disconnect();
  });
  return client;
});
