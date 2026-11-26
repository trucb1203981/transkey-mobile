import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:transkey_mobile/features/translate/services/edge_speech_client.dart';
import 'package:transkey_mobile/features/translate/services/speech_voice.dart';

void main() {
  for (final failure in <Object>[
    const SpeechStreamIncomplete(0, false, 1002),
    const SocketException('Connection reset'),
    const HttpException('Connection closed before full header was received'),
    TimeoutException('Connect timeout'),
  ]) {
    test('reconnects after ${failure.runtimeType} before audio', () async {
      var attempts = 0;
      final chunks = await retrySpeechTransport(() async* {
        if (++attempts == 1) throw failure;
        yield [1, 2, 3];
        yield [4, 5];
      }, SpeechCancellation(), retryDelay: Duration.zero)
          .toList();
      expect(attempts, 2);
      expect(chunks, [
        [1, 2, 3],
        [4, 5]
      ]);
    });
  }

  test('successful first connection is never repeated', () async {
    var attempts = 0;
    final chunks = await retrySpeechTransport(() async* {
      attempts++;
      yield [1, 2, 3];
    }, SpeechCancellation())
        .toList();
    expect(chunks, [
      [1, 2, 3]
    ]);
    expect(attempts, 1);
  });

  test('stops after two retries and preserves the final failure', () async {
    var attempts = 0;
    const failure = SpeechStreamIncomplete(0, false, 1002);
    await expectLater(
        retrySpeechTransport(() async* {
          attempts++;
          throw failure;
        }, SpeechCancellation(), retryDelay: Duration.zero),
        emitsError(same(failure)));
    expect(attempts, 3);
  });

  test('never replays audio after a partial stream failure', () async {
    var attempts = 0;
    const failure = SpeechStreamIncomplete(3, false, 1002);
    await expectLater(
        retrySpeechTransport(() async* {
          attempts++;
          yield [1, 2, 3];
          throw failure;
        }, SpeechCancellation(), retryDelay: Duration.zero),
        emitsInOrder([
          [1, 2, 3],
          emitsError(same(failure))
        ]));
    expect(attempts, 1);
  });

  for (final failure in <Object>[
    const FormatException('TTS_INVALID_FRAME'),
    const SpeechStreamIncomplete(0, true, 1000),
    const SpeechStreamIncomplete(0, false, 1008),
    const WebSocketException('Forbidden'),
    TtsFailure.unsupported,
    ArgumentError('TTS_INVALID_INPUT'),
  ]) {
    test('does not retry permanent failure $failure', () async {
      var attempts = 0;
      await expectLater(
          retrySpeechTransport(() async* {
            attempts++;
            throw failure;
          }, SpeechCancellation(), retryDelay: Duration.zero),
          emitsError(same(failure)));
      expect(attempts, 1);
    });
  }

  test('cancel before connecting does not open a socket', () async {
    var attempts = 0;
    final cancellation = SpeechCancellation()..cancel();
    await expectLater(
        retrySpeechTransport(() async* {
          attempts++;
          yield [1];
        }, cancellation),
        emitsError(isA<SpeechCancelled>()));
    expect(attempts, 0);
  });

  test('cancel during retry delay stops promptly without a new attempt',
      () async {
    var attempts = 0;
    final cancellation = SpeechCancellation();
    final first = Completer<void>();
    final stream = retrySpeechTransport(() async* {
      attempts++;
      first.complete();
      throw const SpeechStreamIncomplete(0, false, 1002);
    }, cancellation, retryDelay: const Duration(minutes: 1));
    final result = expectLater(stream, emitsError(isA<SpeechCancelled>()));
    await first.future;
    await Future<void>.delayed(Duration.zero);
    cancellation.cancel();
    await result.timeout(const Duration(seconds: 1));
    expect(attempts, 1);
  });

  test('a subsequent chunk retries without replaying a completed chunk',
      () async {
    var attempts = 0;
    Stream<List<int>> audio() async* {
      yield [1, 2];
      yield* retrySpeechTransport(() async* {
        if (++attempts == 1) throw const SocketException('Connection reset');
        yield [3, 4];
      }, SpeechCancellation(), retryDelay: Duration.zero);
    }

    expect(await audio().toList(), [
      [1, 2],
      [3, 4]
    ]);
    expect(attempts, 2);
  });

  group('first audio budget', () {
    test('a silent service is abandoned once the budget is spent', () async {
      var abandoned = 0;
      final silent = StreamController<List<int>>();
      final started = Stopwatch()..start();
      await expectLater(
          requireFirstSpeechAudio(silent.stream,
              const Duration(milliseconds: 60), () => abandoned++).toList(),
          throwsA(isA<TimeoutException>()));
      expect(abandoned, 1);
      expect(started.elapsedMilliseconds, lessThan(1000));
      expect(silent.hasListener, isFalse);
      await silent.close();
    });

    test('audio inside the budget lifts it for the rest of the stream',
        () async {
      var abandoned = 0;
      final source = StreamController<List<int>>();
      final received = requireFirstSpeechAudio(source.stream,
          const Duration(milliseconds: 60), () => abandoned++).toList();
      source.add([1, 2]);
      // A later gap longer than the budget belongs to the transport's limits.
      await Future<void>.delayed(const Duration(milliseconds: 150));
      source.add([3]);
      await source.close();
      expect(await received, [
        [1, 2],
        [3]
      ]);
      expect(abandoned, 0);
    });

    test('an empty frame does not count as audio', () async {
      final source = StreamController<List<int>>();
      final result = requireFirstSpeechAudio(
              source.stream, const Duration(milliseconds: 60), () {})
          .toList();
      source.add(const []);
      await expectLater(result, throwsA(isA<TimeoutException>()));
      await source.close();
    });

    test('a failure before the budget ends passes through unchanged', () async {
      var abandoned = 0;
      await expectLater(
          requireFirstSpeechAudio(
              Stream<List<int>>.error(const SocketException('refused')),
              const Duration(seconds: 5),
              () => abandoned++).toList(),
          throwsA(isA<SocketException>()));
      expect(abandoned, 0);
    });

    test('abandoned work may fail afterwards without an unhandled error',
        () async {
      final abandoned = Completer<void>();
      Stream<List<int>> work() async* {
        await abandoned.future;
        // What a cancelled connect or a closed socket does.
        throw const SocketException('closed');
      }

      await expectLater(
          requireFirstSpeechAudio(
                  work(), const Duration(milliseconds: 60), abandoned.complete)
              .toList(),
          throwsA(isA<TimeoutException>()));
      // The test runner fails this test if the late failure escapes.
      await Future<void>.delayed(const Duration(milliseconds: 80));
    });

    test('the fallback window leaves room after the budget', () {
      expect(speechFirstAudioTimeout + const Duration(seconds: 2),
          lessThanOrEqualTo(speechFallbackWindow));
    });
  });

  group('silence limit', () {
    const short = Duration(milliseconds: 60);
    const long = Duration(seconds: 5);

    test('a stream that goes quiet after audio fails with the later limit',
        () async {
      var received = 0;
      final source = StreamController<List<int>>();
      final started = Stopwatch()..start();
      final result = boundSpeechSilence<List<int>>(
              source.stream,
              () => received == 0 ? long : short,
              (limit) => received == 0
                  ? TimeoutException('first', limit)
                  : SpeechStalled(limit))
          .map((audio) => received += audio.length)
          .toList();
      source.add([1, 2, 3]);
      await expectLater(result, throwsA(isA<SpeechStalled>()));
      expect(started.elapsedMilliseconds, lessThan(1000));
      expect(source.hasListener, isFalse);
      await source.close();
    });

    test('steady audio with gaps inside the limit is never cut', () async {
      final source = StreamController<List<int>>();
      final result = boundSpeechSilence<List<int>>(
          source.stream, () => short, (limit) => SpeechStalled(limit)).toList();
      for (var i = 0; i < 4; i++) {
        source.add([i]);
        await Future<void>.delayed(const Duration(milliseconds: 30));
      }
      await source.close();
      expect(await result, hasLength(4));
    });

    test('a paused listener is not treated as a silent service', () async {
      final source = StreamController<List<int>>();
      final seen = <List<int>>[];
      Object? failure;
      final subscription = boundSpeechSilence<List<int>>(
              source.stream, () => short, (limit) => SpeechStalled(limit))
          .listen(seen.add, onError: (Object error) => failure = error);
      source.add([1]);
      await Future<void>.delayed(Duration.zero);
      subscription.pause();
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(failure, isNull);
      subscription.resume();
      source.add([2]);
      await source.close();
      await subscription.asFuture<void>();
      expect(seen, hasLength(2));
      await subscription.cancel();
    });

    test('cancelling stops the clock and the source', () async {
      final source = StreamController<List<int>>();
      final subscription = boundSpeechSilence<List<int>>(
              source.stream, () => short, (limit) => SpeechStalled(limit))
          .listen((_) {});
      await subscription.cancel();
      expect(source.hasListener, isFalse);
      // The test runner fails this test if a late timer raises.
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await source.close();
    });

    test('the limit clears the longest pause measured on the live service', () {
      expect(speechStallTimeout,
          greaterThanOrEqualTo(const Duration(seconds: 12)));
    });
  });
}
