import 'dart:convert';

/// JWT Token 解析工具类
///
/// 用于解析 JWT Token 的 payload 部分，提取用户信息和角色
class JwtUtils {
  JwtUtils._();

  /// 解析 JWT Token 的 payload 部分
  ///
  /// JWT Token 格式: header.payload.signature
  /// 返回解码后的 payload Map，如果解析失败返回 null
  static Map<String, dynamic>? parsePayload(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) {
        return null;
      }

      final payload = parts[1];
      final normalized = _normalizeBase64(payload);
      final decoded = utf8.decode(base64Decode(normalized));
      return json.decode(decoded) as Map<String, dynamic>;
    } catch (e) {
      return null;
    }
  }

  /// 标准化 Base64 字符串
  ///
  /// JWT 使用 Base64Url 编码，需要转换为标准 Base64 并补齐 padding
  static String _normalizeBase64(String input) {
    // 将 Base64Url 转换为标准 Base64
    String output = input.replaceAll('-', '+').replaceAll('_', '/');

    // 补齐 padding
    switch (output.length % 4) {
      case 0:
        break;
      case 2:
        output += '==';
        break;
      case 3:
        output += '=';
        break;
      default:
        throw FormatException('Invalid base64 string');
    }

    return output;
  }
}
