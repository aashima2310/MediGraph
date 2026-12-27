import 'dart:io' show Platform;

import 'package:win32_registry/win32_registry.dart';

void registerWindowsAuthProtocol() {
  if (!Platform.isWindows) return;

  const scheme = 'medigraph';
  final protocol = CURRENT_USER.create('Software\\Classes\\$scheme');
  protocol.setValue('URL Protocol', const RegistryValue.string(''));
  final command = protocol.create('shell\\open\\command');
  command.setValue(
    '',
    RegistryValue.string('"${Platform.resolvedExecutable}" "%1"'),
  );
  command.close();
  protocol.close();
}
