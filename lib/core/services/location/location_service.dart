import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

/// 位置信息模型
class LocationInfo {
  /// 纬度
  final double? latitude;

  /// 经度
  final double? longitude;

  /// 地址名称（用户看到的）
  final String name;

  /// 详细地址
  final String? detail;

  const LocationInfo({
    this.latitude,
    this.longitude,
    required this.name,
    this.detail,
  });

  /// 是否有有效坐标
  bool get hasCoordinates => latitude != null && longitude != null;

  @override
  String toString() => name;

  /// 转为 JSON 字符串（用于存储到后端 post_position 字段）
  String toJsonString() {
    final map = <String, dynamic>{'name': name};
    if (latitude != null) map['lat'] = latitude;
    if (longitude != null) map['lon'] = longitude;
    return json.encode(map);
  }

  /// 从 JSON 字符串解析（用于从后端 post_position 字段读取）
  static LocationInfo? fromJsonString(String? jsonStr) {
    if (jsonStr == null || jsonStr.isEmpty) return null;
    try {
      final map = json.decode(jsonStr) as Map<String, dynamic>;
      return LocationInfo(
        name: map['name'] as String? ?? '未知位置',
        latitude: (map['lat'] as num?)?.toDouble(),
        longitude: (map['lon'] as num?)?.toDouble(),
      );
    } catch (e) {
      // 兼容旧数据：如果不是 JSON，直接当作位置名称
      return LocationInfo(name: jsonStr);
    }
  }

  /// 从高德逆地理编码响应创建
  factory LocationInfo.fromAmapRegeo(
    Map<String, dynamic> regeocode,
    double lat,
    double lon,
  ) {
    final addressComponent =
        regeocode['addressComponent'] as Map<String, dynamic>?;
    final formattedAddress =
        regeocode['formatted_address'] as String? ?? '未知位置';

    // 构建简短名称：区 + 街道/乡镇
    String name;
    if (addressComponent != null) {
      final district = addressComponent['district'] as String? ?? '';
      final township = addressComponent['township'] as String? ?? '';
      final street =
          addressComponent['streetNumber']?['street'] as String? ?? '';

      if (street.isNotEmpty) {
        name = '$district$street';
      } else if (township.isNotEmpty) {
        name = '$district$township';
      } else {
        name = district.isNotEmpty ? district : formattedAddress;
      }
    } else {
      name = formattedAddress;
    }

    return LocationInfo(
      latitude: lat,
      longitude: lon,
      name: name,
      detail: formattedAddress,
    );
  }

  /// 从高德 POI 搜索结果创建
  factory LocationInfo.fromAmapPoi(Map<String, dynamic> poi) {
    final location = poi['location'] as String? ?? '';
    final coords = location.split(',');

    double? lon, lat;
    if (coords.length == 2) {
      lon = double.tryParse(coords[0]);
      lat = double.tryParse(coords[1]);
    }

    return LocationInfo(
      latitude: lat,
      longitude: lon,
      name: poi['name'] as String? ?? '未知地点',
      detail: poi['address'] as String?,
    );
  }
}

/// 位置服务
///
/// 提供 GPS 定位、逆地理编码、地址搜索功能
/// 使用高德地图 Web API
class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  /// 高德地图 Web API Key
  static const String _amapKey = '3196f9b95d3391cfc97361f74a225b56';

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );

  /// 检查定位权限
  Future<bool> checkPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      debugPrint('[LocationService] 定位服务未开启');
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        debugPrint('[LocationService] 定位权限被拒绝');
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      debugPrint('[LocationService] 定位权限被永久拒绝');
      return false;
    }

    return true;
  }

  /// 获取当前位置
  Future<Position?> getCurrentPosition() async {
    try {
      final hasPermission = await checkPermission();
      if (!hasPermission) return null;

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      debugPrint(
        '[LocationService] 获取位置成功: ${position.latitude}, ${position.longitude}',
      );
      return position;
    } catch (e) {
      debugPrint('[LocationService] 获取位置失败: $e');
      return null;
    }
  }

  /// 逆地理编码：经纬度 → 地址
  /// 使用高德地图逆地理编码 API
  Future<LocationInfo?> reverseGeocode(
    double latitude,
    double longitude,
  ) async {
    try {
      // 高德坐标格式：经度,纬度
      final response = await _dio.get(
        'https://restapi.amap.com/v3/geocode/regeo',
        queryParameters: {
          'key': _amapKey,
          'location': '$longitude,$latitude',
          'extensions': 'base',
        },
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data is String
            ? json.decode(response.data)
            : response.data;

        if (data['status'] == '1' && data['regeocode'] != null) {
          return LocationInfo.fromAmapRegeo(
            data['regeocode'] as Map<String, dynamic>,
            latitude,
            longitude,
          );
        }
      }
      return null;
    } catch (e) {
      debugPrint('[LocationService] 逆地理编码失败: $e');
      return null;
    }
  }

  /// 搜索地址/POI
  /// 使用高德地图搜索 API
  Future<List<LocationInfo>> searchLocation(
    String query, {
    int limit = 10,
    double? nearLat,
    double? nearLon,
  }) async {
    if (query.trim().isEmpty) return [];

    try {
      // 使用高德 POI 搜索 API
      // 文档: https://lbs.amap.com/api/webservice/guide/api/search
      final queryParams = <String, dynamic>{
        'key': _amapKey,
        'keywords': query,
        'offset': limit,
        'page': 1,
        'extensions': 'base',
      };

      // 如果提供了当前位置，使用周边搜索
      if (nearLat != null && nearLon != null) {
        queryParams['location'] = '$nearLon,$nearLat';
        queryParams['sortrule'] = 'distance'; // 按距离排序
      }

      debugPrint('[LocationService] 搜索: $query');

      final response = await _dio.get(
        'https://restapi.amap.com/v3/place/text',
        queryParameters: queryParams,
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data is String
            ? json.decode(response.data)
            : response.data;

        if (data['status'] == '1' && data['pois'] is List) {
          final pois = data['pois'] as List;
          debugPrint('[LocationService] 搜索结果数量: ${pois.length}');
          return pois
              .map(
                (item) =>
                    LocationInfo.fromAmapPoi(item as Map<String, dynamic>),
              )
              .toList();
        }
      }
      return [];
    } catch (e) {
      debugPrint('[LocationService] 搜索地址失败: $e');
      return [];
    }
  }

  /// 获取当前位置并逆地理编码
  /// 如果逆地理编码失败，仍然返回坐标信息
  Future<LocationInfo?> getCurrentLocationInfo() async {
    final position = await getCurrentPosition();
    if (position == null) return null;

    final locationInfo = await reverseGeocode(
      position.latitude,
      position.longitude,
    );

    // 如果逆地理编码失败，返回仅包含坐标的位置信息
    if (locationInfo == null) {
      debugPrint('[LocationService] 逆地理编码失败，使用坐标作为位置名称');
      return LocationInfo(
        latitude: position.latitude,
        longitude: position.longitude,
        name: '当前位置',
        detail:
            '${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}',
      );
    }

    return locationInfo;
  }
}
