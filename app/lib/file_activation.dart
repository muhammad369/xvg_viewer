import 'dart:io';

import 'package:flutter/services.dart';

/// Register the listener before releasing files queued during desktop startup.
class FileActivation {
  static const channel = MethodChannel('xvg_viewer/files');
  final Future<void> Function(Iterable<String>) open;
  FileActivation(this.open);

  Future<void> start(List<String> arguments) async {
    channel.setMethodCallHandler((call) async {
      if (call.method != 'open') throw MissingPluginException();
      await _receive((call.arguments as List).cast<String>());
    });
    _receive(arguments);
    await channel.invokeMethod<void>('ready');
  }

  Future<void> _receive(Iterable<String> paths) async {
    final files = paths
        .where((path) => path.toLowerCase().endsWith('.xvg'))
        .map((path) => File(path).absolute.path)
        .toList();
    if (files.isNotEmpty) await open(files);
  }
}
