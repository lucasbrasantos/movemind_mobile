// Adaptador gerado por xcross ide vscode, com resolucao portavel do executavel.
// Documentacao e procedimento de regeneracao: docs/IOS-XCROSS.md.
import 'dart:io';

String xcrossExecutable() {
  final configured = Platform.environment['XCROSS_EXECUTABLE'];
  if (configured != null && configured.trim().isNotEmpty) return configured;

  final localAppData = Platform.environment['LOCALAPPDATA'];
  if (Platform.isWindows && localAppData != null) {
    final installed = '$localAppData\\xcross\\bin\\xcross.exe';
    if (File(installed).existsSync()) return installed;
  }
  return 'xcross';
}

Future<void> main(List<String> args) async {
  try {
    final dap = await Process.start(
      xcrossExecutable(),
      [
        'flutter',
        'dap',
        if (args.contains('--test')) '--test',
        if (args.contains('--test')) '--',
        if (args.contains('--test'))
          ...args.where((a) => a != 'debug_adapter' && a != '--test'),
      ],
      mode: ProcessStartMode.inheritStdio,
      environment: {},
      includeParentEnvironment: true,
    );
    exit(await dap.exitCode);
  } on ProcessException catch (e) {
    stderr.writeln(
      'xcross_dap: could not start xcross: ${e.message}\n'
      'Reinstall xcross, then re-run `xcross ide vscode`.',
    );
    exit(2);
  }
}
