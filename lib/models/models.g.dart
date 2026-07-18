// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ProductImpl _$$ProductImplFromJson(Map<String, dynamic> json) =>
    _$ProductImpl(
      id: json['id'] as String,
      name: json['name'] as String,
      price: _doubleFromJson(json['price']),
      totalStock: (json['totalStock'] as num).toInt(),
      imageUrl: json['imageUrl'] as String?,
    );

Map<String, dynamic> _$$ProductImplToJson(_$ProductImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'price': instance.price,
      'totalStock': instance.totalStock,
      'imageUrl': instance.imageUrl,
    };

_$ParticipantImpl _$$ParticipantImplFromJson(Map<String, dynamic> json) =>
    _$ParticipantImpl(
      id: json['id'] as String,
      sessionId: json['sessionId'] as String,
      displayName: json['displayName'] as String,
      isHost: json['isHost'] as bool? ?? false,
      isReady: json['isReady'] as bool? ?? false,
      isConnected: json['isConnected'] as bool? ?? true,
    );

Map<String, dynamic> _$$ParticipantImplToJson(_$ParticipantImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'sessionId': instance.sessionId,
      'displayName': instance.displayName,
      'isHost': instance.isHost,
      'isReady': instance.isReady,
      'isConnected': instance.isConnected,
    };

_$CartItemImpl _$$CartItemImplFromJson(Map<String, dynamic> json) =>
    _$CartItemImpl(
      id: json['id'] as String,
      sessionId: json['sessionId'] as String,
      participantId: json['participantId'] as String,
      productId: json['productId'] as String,
      quantity: (json['quantity'] as num).toInt(),
      addedByName: json['addedByName'] as String,
    );

Map<String, dynamic> _$$CartItemImplToJson(_$CartItemImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'sessionId': instance.sessionId,
      'participantId': instance.participantId,
      'productId': instance.productId,
      'quantity': instance.quantity,
      'addedByName': instance.addedByName,
    };

_$SessionImpl _$$SessionImplFromJson(Map<String, dynamic> json) =>
    _$SessionImpl(
      id: json['id'] as String,
      joinCode: json['joinCode'] as String,
      hostId: json['hostId'] as String,
      status: json['status'] as String,
      createdAt: json['createdAt'] as String,
      expiresAt: json['expiresAt'] as String,
    );

Map<String, dynamic> _$$SessionImplToJson(_$SessionImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'joinCode': instance.joinCode,
      'hostId': instance.hostId,
      'status': instance.status,
      'createdAt': instance.createdAt,
      'expiresAt': instance.expiresAt,
    };
