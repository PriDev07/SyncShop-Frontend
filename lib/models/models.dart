import 'package:freezed_annotation/freezed_annotation.dart';

part 'models.freezed.dart';
part 'models.g.dart';

double _doubleFromJson(dynamic val) {
  if (val == null) return 0.0;
  if (val is num) return val.toDouble();
  return double.tryParse(val.toString()) ?? 0.0;
}

@freezed
class Product with _$Product {
  const factory Product({
    required String id,
    required String name,
    @JsonKey(fromJson: _doubleFromJson) required double price,
    required int totalStock,
    String? imageUrl,
  }) = _Product;

  factory Product.fromJson(Map<String, dynamic> json) => _$ProductFromJson(json);
}

@freezed
class Participant with _$Participant {
  const factory Participant({
    required String id,
    required String sessionId,
    required String displayName,
    @Default(false) bool isHost,
    @Default(false) bool isReady,
    @Default(true) bool isConnected,
  }) = _Participant;

  factory Participant.fromJson(Map<String, dynamic> json) => _$ParticipantFromJson(json);
}

@freezed
class CartItem with _$CartItem {
  const factory CartItem({
    required String id,
    required String sessionId,
    required String participantId,
    required String productId,
    required int quantity,
    required String addedByName,
  }) = _CartItem;

  factory CartItem.fromJson(Map<String, dynamic> json) => _$CartItemFromJson(json);
}

@freezed
class Session with _$Session {
  const factory Session({
    required String id,
    required String joinCode,
    required String hostId,
    required String status, // ACTIVE | LOCKED | COMPLETED | EXPIRED
    required String createdAt,
    required String expiresAt,
  }) = _Session;

  factory Session.fromJson(Map<String, dynamic> json) => _$SessionFromJson(json);
}
