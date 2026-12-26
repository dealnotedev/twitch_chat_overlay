// Copied into an isolated, generated Windows project by gpu_driver_diagnostics.ps1.
// No application plugins, network requests, credentials, or saved preferences.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final directory = Platform.environment['GPU_DIAGNOSTICS_DIR'];
  if (directory == null) throw StateError('GPU_DIAGNOSTICS_DIR is required');
  final diagnostics = ProbeDiagnostics(Directory(directory), 'skia');
  diagnostics.start();
  runApp(ProbeApp(diagnostics));
}

class ProbeDiagnostics with WidgetsBindingObserver {
  ProbeDiagnostics(this.directory, this.label);

  final Directory directory;
  final String label;
  final Stopwatch uptime = Stopwatch()..start();
  int ticks = 0;
  int uiFrames = 0;
  int rasterFrames = 0;
  int clicks = 0;
  String lifecycle = 'unknown';
  DateTime? lastRasterUtc;
  Duration? lastRasterDuration;
  late final File log = File('${directory.path}/$label-heartbeat.jsonl');

  void start() {
    directory.createSync(recursive: true);
    WidgetsBinding.instance.addObserver(this);
    SchedulerBinding.instance.addTimingsCallback((timings) {
      rasterFrames += timings.length;
      lastRasterUtc = DateTime.now().toUtc();
      lastRasterDuration = timings.last.rasterDuration;
    });
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      write('flutter-error', {'error': details.toString()});
    };
    write('start', {
      'dart': Platform.version,
      'arguments': Platform.executableArguments,
    });
    Timer.periodic(const Duration(seconds: 1), (_) {
      ticks++;
      write('heartbeat', {
        'ticks': ticks,
        'uiFrames': uiFrames,
        'rasterFrames': rasterFrames,
        'lastRasterUtc': lastRasterUtc?.toIso8601String(),
        'rasterMicros': lastRasterDuration?.inMicroseconds,
        'clicks': clicks,
        'lifecycle': lifecycle,
      });
    });
  }

  void write(String event, Map<String, Object?> values) {
    log.writeAsStringSync(
      '${jsonEncode({'utc': DateTime.now().toUtc().toIso8601String(), 'pid': pid, 'rendererRequested': label, 'event': event, 'uptimeMs': uptime.elapsedMilliseconds, ...values})}\n',
      mode: FileMode.append,
      flush: true,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    lifecycle = state.name;
    write('lifecycle', {'state': lifecycle});
  }

  @override
  void didChangeMetrics() => write('display-metrics', {});
}

class ProbeApp extends StatefulWidget {
  const ProbeApp(this.diagnostics, {super.key});

  final ProbeDiagnostics diagnostics;

  @override
  State<ProbeApp> createState() => _ProbeAppState();
}

class _ProbeAppState extends State<ProbeApp>
    with SingleTickerProviderStateMixin {
  late final AnimationController animation = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat();

  @override
  void dispose() {
    animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true),
    home: Scaffold(
      body: Center(
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, _) {
            final diagnostic = widget.diagnostics;
            diagnostic.uiFrames++;
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'GPU driver probe: ${diagnostic.label.toUpperCase()}',
                  style: const TextStyle(fontSize: 26),
                ),
                const SizedBox(height: 18),
                Text('PID $pid | Dart tick ${diagnostic.ticks}'),
                Text(
                  'UI ${diagnostic.uiFrames} | raster ${diagnostic.rasterFrames}',
                ),
                const SizedBox(height: 18),
                Transform.rotate(
                  angle: animation.value * math.pi * 2,
                  child: const Icon(
                    Icons.arrow_upward,
                    size: 80,
                    color: Colors.cyan,
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () {
                    diagnostic.clicks++;
                    diagnostic.write('click', {'clicks': diagnostic.clicks});
                    setState(() {});
                  },
                  child: Text('Click check: ${diagnostic.clicks}'),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Keep visible during the update. Do not restart if frozen.',
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}
