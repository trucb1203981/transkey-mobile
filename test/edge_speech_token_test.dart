import 'package:flutter_test/flutter_test.dart';
import 'package:transkey_mobile/features/translate/services/edge_speech_token.dart';

// Expected values come from the edge-tts reference client
// (generate_sec_ms_gec_v2 in src/edge_tts/drm.py, master on 2026-11-25).
void main() {
  const secret = '6A5AA1D4EAFF4E9FB37E23D68491D6F4';
  String token(int unixSeconds) => speechTokenV2(
      DateTime.fromMillisecondsSinceEpoch(unixSeconds * 1000, isUtc: true),
      secret);

  test('matches the reference client for fixed timestamps', () {
    expect(token(0),
        '52BC7A17B50DFEC9-28C4394775C8751CD2F6859C030C06DB1489ACAB3B3A7651831FC26895177ED6');
    expect(token(1700000000),
        '2CD23A2CA0B2595A-F3C846C370E05F9CC83ACC5F995C5F5D87A4D0F14CE8936A0F902E64099E38A2');
    expect(token(1795600000),
        'D2E602C494A04142-B7964658377F2513D5BA4EC768268CF2EAA19000EDFB0F0EB5AF465A12E0EFAB');
    expect(token(1900000123),
        '35CB2860F259268E-7C6AC7AAFAF9ECFDEF5C38802D91759C088D45E6E8BDBC2EC1C78C22D51F1DF6');
  });

  test('is stable inside one five-minute window and changes across it', () {
    expect(token(1795600200), token(1795600499));
    expect(token(1795600199), isNot(token(1795600200)));
    expect(token(1795600499), isNot(token(1795600500)));
  });
}
