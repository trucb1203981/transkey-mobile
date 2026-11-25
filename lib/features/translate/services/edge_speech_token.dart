import 'dart:convert';
import 'dart:typed_data';

// Request token for the online read-aloud voices, second format. The service
// stopped accepting the first format (a plain SHA-256, version prefix "1-") in
// October 2026 and answers 403 to it. The second format is
// "<16 hex>-<64 hex>": a keyed checksum followed by a SHA-256 variant whose
// first block is partly precomputed. Ported from the edge-tts reference
// client (src/edge_tts/drm.py); test/edge_speech_token_test.dart pins its
// output for fixed timestamps.

const _mask = 0xFFFFFFFF;

const _shaInitial = [
  0x6A09E667, 0xBB67AE85, 0x3C6EF372, 0xA54FF53A, //
  0x510E527F, 0x9B05688C, 0x1F83D9AB, 0x5BE0CD19,
];
const _shaState = [
  0xFD9FBEA2, 0x91243CE7, 0xBE499094, 0xCD2E1E0A, //
  0x6C006F49, 0x04BD35AB, 0xFEB0A7E4, 0x03EFFBD2,
];
const _shaSchedule = [
  0xEB24BF9E, 0x1558691F, 0xA0C09EE2, 0x0CFA32BA, 0xA622EE8C, //
  0xD1DD9491, 0xC0DD25A0, 0xF9E70AB6, 0xF0C31573, 0x7058CE4E, //
  0x7188E606, 0x00E5AB33, 0xD258B060, 0x72766564,
];
const _shaRound = [
  0x428A2F98, 0x71374491, 0xB5C0FBCF, 0xE9B5DBA5, 0x3956C25B, 0x59F111F1, //
  0x923F82A4, 0xAB1C5ED5, 0xD807AA98, 0x12835B01, 0x243185BE, 0x550C7DC3, //
  0x72BE5D74, 0x80DEB1FE, 0x9BDC06A7, 0xC19BF174, 0xE49B69C1, 0xEFBE4786, //
  0x0FC19DC6, 0x240CA1CC, 0x2DE92C6F, 0x4A7484AA, 0x5CB0A9DC, 0x76F988DA, //
  0x983E5152, 0xA831C66D, 0xB00327C8, 0xBF597FC7, 0xC6E00BF3, 0xD5A79147, //
  0x06CA6351, 0x14292967, 0x27B70A85, 0x2E1B2138, 0x4D2C6DFC, 0x53380D13, //
  0x650A7354, 0x766A0ABB, 0x81C2C92E, 0x92722C85, 0xA2BFE8A1, 0xA81A664B, //
  0xC24B8B70, 0xC76C51A3, 0xD192E819, 0xD6990624, 0xF40E3585, 0x106AA070, //
  0x19A4C116, 0x1E376C08, 0x2748774C, 0x34B0BCB5, 0x391C0CB3, 0x4ED8AA4A, //
  0x5B9CCA4F, 0x682E6FF3, 0x748F82EE, 0x78A5636F, 0x84C87814, 0x8CC70208, //
  0x90BEFFFA, 0xA4506CEB, 0xBEF9A3F7, 0xC67178F2,
];
const _shaAdjustment = 0xC9DC06A7;
const _sigma0Adjustment = 0x059C0B80;
const _sigma1Adjustment = 0x000B92C0;

// (coefficient, offset) pairs that seed the checksum before the data words.
const _csCoefficients = [
  [0xE82E91B1, 0xB32700D0], [0x44DE24C6, 0x88DFF51D], //
  [0x3BEB65BC, 0x29514038], [0xC89C5933, 0xB328CBDF], //
  [0x8D1EC211, 0xD405B4D5], [0x314EF5D5, 0x26E55F3C], //
  [0xE92491B1, 0x607801C6], [0xF0A5B9D5, 0x82B2C1FB], //
  [0x06064CF3, 0xFA51A3DA], [0xDA79FA60, 0x207CC464], //
  [0xBED20560, 0x3C3C74F3], [0x89F9C9F8, 0xD2D14B61], //
  [0x35FA38C6, 0xBB04A2C1], [0xCB49E3C6, 0xC5626167],
];
const _csFactor = 0x82893933;
const _csAdjustment0 = 0xF2F90B1A;
const _csAdjustment1 = 0x0B1A0000;

// Native Dart ints are 64-bit and wrap on overflow, so the low 32 bits of a
// sum or product of 32-bit words are exact; every helper masks its result.
int _rotr(int v, int n) => ((v >>> n) | (v << (32 - n))) & _mask;
int _rol16(int v) => _rotr(v & _mask, 16);
int _sigma0(int v) => _rotr(v, 7) ^ _rotr(v, 18) ^ (v >>> 3);
int _sigma1(int v) => _rotr(v, 17) ^ _rotr(v, 19) ^ (v >>> 10);

void _expand(List<int> words, [int first = 16]) {
  for (var i = first; i < 64; i++) {
    words.add((_sigma1(words[i - 2]) +
            words[i - 7] +
            _sigma0(words[i - 15]) +
            words[i - 16]) &
        _mask);
  }
}

List<int> _rounds(List<int> state, List<int> words, [int first = 0]) {
  var a = state[0], b = state[1], c = state[2], d = state[3];
  var e = state[4], f = state[5], g = state[6], h = state[7];
  for (var i = first; i < 64; i++) {
    // Resuming inside the first block swaps one round constant.
    final k = first == 14 && i == 14 ? _shaAdjustment : _shaRound[i];
    final t1 = (h +
            (_rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25)) +
            (g ^ (e & (f ^ g))) +
            k +
            words[i]) &
        _mask;
    final t2 = ((_rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22)) +
            ((a & b) | (c & (a | b)))) &
        _mask;
    h = g;
    g = f;
    f = e;
    e = (d + t1) & _mask;
    d = c;
    c = b;
    b = a;
    a = (t1 + t2) & _mask;
  }
  return [a, b, c, d, e, f, g, h];
}

int _be(List<int> bytes) => bytes.fold(0, (v, x) => (v << 8) | x);

List<int> _add(List<int> x, List<int> y) =>
    [for (var i = 0; i < 8; i++) (x[i] + y[i]) & _mask];

/// State after the first block, whose leading 14 words are baked into the
/// constants; only the first seven data bytes enter here.
List<int> _shaInit(List<int> head) {
  final words = List<int>.filled(14, 0, growable: true)
    ..add(_be(head.sublist(0, 3)))
    ..add(_be(head.sublist(3, 7)));
  for (var i = 16; i < 30; i++) {
    var value = _shaSchedule[i - 16];
    value += i == 16
        ? _sigma1(words[14]) ^ _sigma1Adjustment
        : _sigma1(words[i - 2]);
    if (i - 7 >= 14) value += words[i - 7];
    if (i == 29) value += _sigma0(words[14]) ^ _sigma0Adjustment;
    words.add(value & _mask);
  }
  words.add((_sigma1(words[28]) +
          words[23] +
          _sigma0(words[15]) +
          words[14] +
          _shaAdjustment -
          _shaRound[14]) &
      _mask);
  _expand(words, 31);
  return _add(_shaInitial, _rounds(_shaState, words, 14));
}

Uint8List _shaDigest(List<int> data) {
  final length = 57 + data.length;
  final padded = BytesBuilder()
    ..add(data.sublist(7))
    ..addByte(0x80)
    ..add(Uint8List((55 - length) % 64))
    ..add((ByteData(8)..setUint64(0, length * 8)).buffer.asUint8List());
  final bytes = ByteData.sublistView(padded.toBytes());
  var state = _shaInit(data.sublist(0, 7));
  for (var offset = 0; offset < bytes.lengthInBytes; offset += 64) {
    final words = [
      for (var i = 0; i < 16; i++) bytes.getUint32(offset + i * 4)
    ];
    _expand(words);
    state = _add(state, _rounds(state, words));
  }
  final out = ByteData(32);
  for (var i = 0; i < 8; i++) {
    out.setUint32(i * 4, state[i]);
  }
  return out.buffer.asUint8List();
}

/// The two checksum words, keyed by the first eight digest bytes.
List<int> _checksum(List<int> data, Uint8List digest) {
  final keys = ByteData.sublistView(digest);
  final keyA = keys.getUint32(0, Endian.little) | 1;
  final keyB = keys.getUint32(4, Endian.little) | 1;
  final factors = [(keyA * _csFactor) & _mask, (keyB * _csFactor) & _mask];
  final terms = <int>[
    for (var i = 0; i < _csCoefficients.length; i++)
      (_csCoefficients[i][0] * factors[i % 2]) & _mask,
  ];
  final offsets = <int>[for (final pair in _csCoefficients) pair[1]];

  // Little-endian words of a zero byte plus the data, padded to an even count.
  final source = [0, ...data];
  while (source.length % 8 != 0) {
    source.add(0);
  }
  final view = ByteData.sublistView(Uint8List.fromList(source));
  for (var i = 0; i < source.length ~/ 4; i++) {
    final word = view.getUint32(i * 4, Endian.little);
    var term = word * (i.isEven ? keyA : keyB);
    var offset = _rol16(word) * (i.isEven ? 0xEF0569FB : 0xC31713DB);
    if (i == 0) {
      term += _csAdjustment0 * factors[0];
      offset += _csAdjustment1;
    }
    terms.add(term & _mask);
    offsets.add(offset & _mask);
  }

  var swapAcc = 0, swapLast = 0, state = 0, acc = 0;
  for (var i = 0; i < terms.length; i += 2) {
    final x = terms[i], y = terms[i + 1];
    var t = _rol16((offsets[i] + x) & _mask);
    var q = (t * 0x76F50F34) & _mask;
    swapAcc = (swapAcc + ((_rol16(q) * 0xC3EFEA97 + q) & _mask)) & _mask;
    t = _rol16((offsets[i + 1] + y) & _mask);
    q = (t * 0x1881CE3C) & _mask;
    swapLast = (_rol16(q) * 0x35BD1EC9 + q) & _mask;
    swapAcc = (swapAcc + swapLast) & _mask;

    state = (state * keyA + x) & _mask;
    state = (_rol16(state) * 0xCF98B111) & _mask;
    state = (_rol16(state) * 0x87085B9F) & _mask;
    state = (_rol16(state) * 0x12CEB96D) & _mask;
    state = (_rol16(state) * 0x257E1D83) & _mask;
    acc = (acc + state) & _mask;
    t = (state * keyB + y) & _mask;
    t = (_rol16(t) * 0xA27416F5) & _mask;
    t = (_rol16(t) * 0xD38396FF) & _mask;
    state = (_rol16((_rol16(t) * 0x7C932B89) & _mask) * 0xBFA49F69) & _mask;
    acc = (acc + state) & _mask;
  }
  return [swapLast ^ state, swapAcc ^ acc];
}

String _hex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join().toUpperCase();

/// Token for the five-minute window containing [now], salted with [secret].
String speechTokenV2(DateTime now, String secret) {
  final seconds = now.toUtc().millisecondsSinceEpoch ~/ 1000 + 11644473600;
  final ticks = (seconds - seconds % 300) * 10000000;
  final data = ascii.encode('$ticks$secret');
  final digest = _shaDigest(data);
  final sum = _checksum(data, digest);
  final head = ByteData(8)
    ..setUint32(0, sum[0], Endian.little)
    ..setUint32(4, sum[1], Endian.little);
  return '${_hex(head.buffer.asUint8List())}-${_hex(digest)}';
}
