import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xvg_viewer/file_activation.dart';
import 'package:xvg_viewer/workspace.dart';
import 'package:xvg_viewer/xvg/reader.dart';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  test(
    'startup and later open batches append to the same edited workspace',
    () async {
      final workspace = Workspace(
        (_) async => const XyReader().parse('0 1\n1 3'),
      );
      const channel = FileActivation.channel;
      Future<void> deliver(List<String> paths) async {
        final data = channel.codec.encodeMethodCall(MethodCall('open', paths));
        final response = await messenger.handlePlatformMessage(
          channel.name,
          data,
          null,
        );
        channel.codec.decodeEnvelope(response!);
      }

      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'ready');
        await deliver(['results/α run.xvg', 'other.txt']);
        return null;
      });
      addTearDown(() {
        channel.setMethodCallHandler(null);
        messenger.setMockMethodCallHandler(channel, null);
        workspace.onClose();
      });
      await FileActivation(workspace.open).start(['first.XVG']);
      expect(workspace.traces.value.map((t) => t.fileName), [
        'first.XVG',
        'α run.xvg',
      ]);
      final first = workspace.traces.value.first;
      workspace.rename(first, 'Edited');
      workspace.toggle(first);
      await deliver([
        'third.xvg',
        'fourth.xvg',
        File('first.XVG').absolute.path,
      ]);
      expect(workspace.traces.value, hasLength(4));
      expect(workspace.traces.value.first, same(first));
      expect(first.name, 'Edited');
      expect(first.visible, isFalse);
    },
  );
}
