import 'package:dio/dio.dart';
import 'constants.dart';

class ApiClient {
  final Dio _dio = Dio(BaseOptions(
    baseUrl: "${AppConstants.baseUrl}/api",
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
    headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
  ));

  // POST /sessions
  Future<Map<String, dynamic>> createSession(String displayName) async {
    try {
      final response = await _dio.post('/sessions', data: {
        'displayName': displayName,
      });
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw Exception(e.response?.data['error'] ?? 'Failed to create session');
    }
  }

  // POST /sessions/:joinCode/join
  Future<Map<String, dynamic>> joinSession(String joinCode, String displayName) async {
    try {
      final response = await _dio.post('/sessions/${joinCode.toUpperCase()}/join', data: {
        'displayName': displayName,
      });
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw Exception(e.response?.data['error'] ?? 'Failed to join session');
    }
  }

  // GET /sessions/:sessionId/state
  Future<Map<String, dynamic>> getSessionState(String sessionId) async {
    try {
      final response = await _dio.get('/sessions/$sessionId/state');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw Exception(e.response?.data['error'] ?? 'Failed to retrieve session state');
    }
  }

  // GET /products
  Future<Map<String, dynamic>> getProducts() async {
    try {
      final response = await _dio.get('/products');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw Exception(e.response?.data['error'] ?? 'Failed to retrieve products');
    }
  }

  // POST /orders/solo
  Future<Map<String, dynamic>> placeSoloOrder(List<Map<String, dynamic>> items) async {
    try {
      final response = await _dio.post('/orders/solo', data: {
        'items': items,
      });
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw Exception(e.response?.data['error'] ?? 'Failed to place solo order');
    }
  }
}

final apiClient = ApiClient();
