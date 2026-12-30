import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

/// `L4B` 纯 Dart 流式 SHA-256 完整性摘要引擎（零第三方 Pub 包导入，恒定 64 字节块缓冲，零内存溢出）。
///
/// 严格依据 FIPS 180-4 数学定义由前 8 个与前 64 个素数在整数域精确推导初值与轮常量，
/// 支持对数十 MB 的 Android APK 安装包执行 `File.openRead()` 分块流式校验。
final class PureDartSha256 {
  const PureDartSha256();

  String computeBytesHex(List<int> bytes) => hashBytesHex(bytes);

  static final RegExp _hex64Pattern = RegExp(r'^[0-9a-fA-F]{64}$');

  static final Uint32List _initialWords = _deriveFractionalRoots(
    count: 8,
    degree: 2,
  );

  static final Uint32List _roundWords = _deriveFractionalRoots(
    count: 64,
    degree: 3,
  );

  /// 校验字符串是否为合法的 64 位十六进制 SHA-256 摘要。
  static bool isValidSha256Hex(String? raw) {
    if (raw == null) {
      return false;
    }
    return _hex64Pattern.hasMatch(raw.trim());
  }

  /// 规范化可选 SHA-256 字符串（支持剥离 `sha256:` 前缀并统一小写；不合法则返回 `null`）。
  static String? tryNormalizeSha256Hex(String? raw) {
    if (raw == null) {
      return null;
    }
    String cleaned = raw.trim();
    if (cleaned.toLowerCase().startsWith('sha256:')) {
      cleaned = cleaned.substring('sha256:'.length).trim();
    }
    if (!_hex64Pattern.hasMatch(cleaned)) {
      return null;
    }
    return cleaned.toLowerCase();
  }

  /// 对内存字节序列同步计算 64 位小写十六进制 SHA-256。
  static String hashBytesHex(List<int> bytes) {
    final PureDartSha256Accumulator acc = PureDartSha256Accumulator()
      ..add(bytes);
    return acc.closeHex();
  }

  /// 对任意字节流分块计算 64 位小写十六进制 SHA-256（恒定内存占用）。
  static Future<String> hashStreamHex(Stream<List<int>> byteStream) async {
    final PureDartSha256Accumulator acc = PureDartSha256Accumulator();
    await for (final List<int> chunk in byteStream) {
      acc.add(chunk);
    }
    return acc.closeHex();
  }

  /// 对磁盘文件以流式分块读取方式计算 64 位小写十六进制 SHA-256。
  static Future<String> hashFileHex(File file) {
    return hashStreamHex(file.openRead());
  }

  static Uint32List _deriveFractionalRoots({
    required int count,
    required int degree,
  }) {
    final Uint32List table = Uint32List(count);
    final BigInt mask32 = BigInt.from(0xffffffff);
    int found = 0;
    int candidate = 2;
    while (found < count) {
      if (_isPrime(candidate)) {
        final BigInt scaled = BigInt.from(candidate) << (32 * degree);
        final BigInt root = _integerNthRootFloor(scaled, degree);
        table[found] = (root & mask32).toInt();
        found += 1;
      }
      candidate += 1;
    }
    return table;
  }

  static bool _isPrime(int n) {
    if (n < 2) {
      return false;
    }
    for (int d = 2; d * d <= n; d++) {
      if (n % d == 0) {
        return false;
      }
    }
    return true;
  }

  static BigInt _integerNthRootFloor(BigInt value, int degree) {
    BigInt low = BigInt.zero;
    BigInt high = BigInt.one << ((value.bitLength ~/ degree) + 2);
    while (low + BigInt.one < high) {
      final BigInt mid = (low + high) >> 1;
      final BigInt power = degree == 2 ? (mid * mid) : (mid * mid * mid);
      if (power <= value) {
        low = mid;
      } else {
        high = mid;
      }
    }
    return low;
  }
}

/// 纯 Dart 流式 SHA-256 状态累加器。
final class PureDartSha256Accumulator {
  PureDartSha256Accumulator()
      : _state = Uint32List.fromList(PureDartSha256._initialWords);

  static const int _mask32 = 0xffffffff;

  final Uint32List _state;
  final Uint8List _block = Uint8List(64);
  final Uint32List _schedule = Uint32List(64);

  int _bufferedBytes = 0;
  int _totalBytes = 0;
  bool _closed = false;
  late String _cachedDigestHex;

  void add(List<int> chunk) {
    if (_closed) {
      throw StateError('PureDartSha256Accumulator has already been closed');
    }
    int offset = 0;
    final int length = chunk.length;
    _totalBytes += length;
    while (offset < length) {
      final int space = 64 - _bufferedBytes;
      final int remaining = length - offset;
      final int toCopy = remaining < space ? remaining : space;
      for (int i = 0; i < toCopy; i++) {
        _block[_bufferedBytes + i] = chunk[offset + i] & 0xff;
      }
      _bufferedBytes += toCopy;
      offset += toCopy;
      if (_bufferedBytes == 64) {
        _compressCurrentBlock();
        _bufferedBytes = 0;
      }
    }
  }

  String closeHex() {
    if (_closed) {
      return _cachedDigestHex;
    }
    _closed = true;

    _block[_bufferedBytes] = 0x80;
    _bufferedBytes += 1;

    if (_bufferedBytes > 56) {
      while (_bufferedBytes < 64) {
        _block[_bufferedBytes] = 0;
        _bufferedBytes += 1;
      }
      _compressCurrentBlock();
      _bufferedBytes = 0;
    }

    while (_bufferedBytes < 56) {
      _block[_bufferedBytes] = 0;
      _bufferedBytes += 1;
    }

    final int highBits = (_totalBytes ~/ 0x20000000) & _mask32;
    final int lowBits = ((_totalBytes & 0x1fffffff) * 8) & _mask32;
    _writeBigEndian32(_block, 56, highBits);
    _writeBigEndian32(_block, 60, lowBits);
    _compressCurrentBlock();

    final StringBuffer out = StringBuffer();
    for (int i = 0; i < 8; i++) {
      out.write(_state[i].toRadixString(16).padLeft(8, '0'));
    }
    final String hex = out.toString();
    _cachedDigestHex = hex;
    return hex;
  }

  void _compressCurrentBlock() {
    for (int i = 0; i < 16; i++) {
      final int base = i * 4;
      _schedule[i] = ((_block[base] << 24) |
              (_block[base + 1] << 16) |
              (_block[base + 2] << 8) |
              _block[base + 3]) &
          _mask32;
    }
    for (int i = 16; i < 64; i++) {
      final int w15 = _schedule[i - 15];
      final int w2 = _schedule[i - 2];
      final int s0 = _rotr(w15, 7) ^ _rotr(w15, 18) ^ (w15 >>> 3);
      final int s1 = _rotr(w2, 17) ^ _rotr(w2, 19) ^ (w2 >>> 10);
      _schedule[i] =
          (_schedule[i - 16] + s0 + _schedule[i - 7] + s1) & _mask32;
    }

    int a = _state[0];
    int b = _state[1];
    int c = _state[2];
    int d = _state[3];
    int e = _state[4];
    int f = _state[5];
    int g = _state[6];
    int h = _state[7];

    final Uint32List kWords = PureDartSha256._roundWords;
    for (int i = 0; i < 64; i++) {
      final int bigS1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
      final int choose = (e & f) ^ ((~e & _mask32) & g);
      final int temp1 = (h + bigS1 + choose + kWords[i] + _schedule[i]) & _mask32;
      final int bigS0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
      final int majority = (a & b) ^ (a & c) ^ (b & c);
      final int temp2 = (bigS0 + majority) & _mask32;

      h = g;
      g = f;
      f = e;
      e = (d + temp1) & _mask32;
      d = c;
      c = b;
      b = a;
      a = (temp1 + temp2) & _mask32;
    }

    _state[0] = (_state[0] + a) & _mask32;
    _state[1] = (_state[1] + b) & _mask32;
    _state[2] = (_state[2] + c) & _mask32;
    _state[3] = (_state[3] + d) & _mask32;
    _state[4] = (_state[4] + e) & _mask32;
    _state[5] = (_state[5] + f) & _mask32;
    _state[6] = (_state[6] + g) & _mask32;
    _state[7] = (_state[7] + h) & _mask32;
  }

  static int _rotr(int word, int bits) {
    final int u = word & _mask32;
    return ((u >>> bits) | ((u << (32 - bits)) & _mask32)) & _mask32;
  }

  static void _writeBigEndian32(Uint8List target, int offset, int value) {
    target[offset] = (value >>> 24) & 0xff;
    target[offset + 1] = (value >>> 16) & 0xff;
    target[offset + 2] = (value >>> 8) & 0xff;
    target[offset + 3] = value & 0xff;
  }
}
