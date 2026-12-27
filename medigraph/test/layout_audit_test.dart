import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medigraph/core/router.dart';
import 'package:medigraph/data/providers.dart';
import 'package:medigraph/main.dart';
import 'package:medigraph/widgets/result_bars.dart';
import 'package:medigraph/widgets/scaffold.dart';
import 'package:medigraph/widgets/screen.dart';

void main() {
  testWidgets('Short pages start at the top of the viewport', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ScreenFrame(
          title: 'Status',
          subtitle: '',
          children: [Text('Ready')],
        ),
      ),
    );
    expect(tester.getTopLeft(find.byType(HeroHeader)).dy, 0);
  });

  testWidgets('Long comparisons scroll horizontally', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ResultBars(
            values: [12, 13, 14, 15, 16, 17],
            labels: ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun'],
            referenceLower: 12,
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(scrollable.position.maxScrollExtent, greaterThan(0));
  });
  const routes = [
    '/welcome',
    '/sign-in',
    '/enter-code',
    '/home',
    '/timeline',
    '/add-document',
    '/reading/sample',
    '/source/sample?page=1&profile=p1',
    '/ask',
    '/ask-chat',
    '/compare-picker',
    '/compare?test=Hemoglobin',
    '/mediroute',
    '/tasks',
    '/doctor-visit',
    '/family',
    '/add-member',
    '/insurance',
    '/emergency-card',
    '/settings',
    '/documents',
    '/delete-report/sample',
    '/no-internet',
    '/upload-failed',
    '/voice',
    '/record-graph',
    '/conflict-review',
  ];

  for (final configuration in [
    (size: const Size(320, 640), scale: 1.6),
    (size: const Size(360, 640), scale: 1.0),
    (size: const Size(900, 800), scale: 1.0),
  ]) {
    testWidgets(
      'Page layout audit at ${configuration.size} scale ${configuration.scale}',
      (tester) async {
        tester.view.physicalSize = configuration.size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue =
            configuration.scale;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });
        final container = ProviderContainer(
          overrides: [supabaseClientProvider.overrideWithValue(null)],
        );
        addTearDown(container.dispose);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MediGraphApp(),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));
        final router = container.read(routerProvider);
        final errors = <String>[];
        final previousHandler = FlutterError.onError;
        var route = '';
        FlutterError.onError = (details) {
          errors.add(
            '$route: ${details.exceptionAsString()}\n${details.context}',
          );
        };
        try {
          for (final path in routes) {
            route = path;
            router.go(path);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 500));
            await tester.pump();
          }
        } finally {
          FlutterError.onError = previousHandler;
        }
        expect(errors, isEmpty, reason: errors.join('\n'));
      },
    );
  }
}
