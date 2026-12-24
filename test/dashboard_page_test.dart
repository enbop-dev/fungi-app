import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fungi_app/app/controllers/fungi_controller.dart';
import 'package:fungi_app/app/models/daemon_models.dart';
import 'package:fungi_app/src/grpc/generated/fungi_daemon.pb.dart';
import 'package:fungi_app/ui/pages/home/dashboard_page.dart';
import 'package:fungi_app/ui/widgets/service_directory.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class _TestController extends FungiController {
  // Do not start the native daemon or desktop services under flutter_test.
  @override
  // ignore: must_call_super
  void onInit() {}

  String? connected;

  @override
  Future<void> attachRemoteServiceAccess({
    required String peerId,
    required String serviceName,
  }) async {
    connected = '$peerId::$serviceName';
  }
}

void main() {
  late Directory folder;
  setUpAll(() async {
    folder = await Directory.systemTemp.createTemp('fungi-dashboard');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (call) async => folder.path,
        );
    await GetStorage.init();
  });
  tearDownAll(() async {
    await folder.delete(recursive: true);
  });

  testWidgets(
    'dashboard joins snapshots per peer and rebinds selected actions',
    (tester) async {
      final controller = _TestController();
      Get.put<FungiController>(controller);
      addTearDown(Get.reset);
      final service = LocalServiceView.fromJson({
        'name': 'cache',
        'running': true,
      });
      final advertised = RemoteServiceListEntryView.fromJson({
        'service_name': 'cache',
        'running': true,
        'remote_endpoints': [
          {'protocol': 'tcp'},
        ],
      });
      // Same service name and device aliases. Only the second device has a
      // managed inventory, and only that entry should expose Stop and Remove.
      controller.localServices.add(service);
      for (final id in ['first', 'second']) {
        controller.addressBook.add(DeviceInfo(peerId: id, name: 'Home'));
        controller.peerConnections[id] = [ConnectionSnapshot()];
        controller.peerRemoteServices[id] = [advertised];
      }
      controller.peerDeviceServices['second'] = [service];
      await tester.pumpWidget(const MaterialApp(home: DashboardPage()));
      await tester.pumpAndSettle();
      final directory = find.byType(ServiceDirectory);
      expect(tester.widget<ServiceDirectory>(directory).services, hasLength(3));
      expect(find.text('cache'), findsNWidgets(3));
      expect(find.text('Home · first'), findsOneWidget);
      expect(find.text('Home · second'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('remote::second::cache')));
      await tester.pumpAndSettle();
      expect(find.text('Stop').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Connect'));
      expect(controller.connected, 'second::cache');
      controller.addressBook[1] = DeviceInfo(peerId: 'second', name: 'Office');
      controller.remoteServicePendingActions['second::cache'] = 'stop';
      await tester.pumpAndSettle();
      expect(find.text('cache@Office'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Connect'))
            .onPressed,
        isNull,
      );
      controller.remoteServicePendingActions.clear();
      controller.peerDeviceServices['second'] = [];
      await tester.pumpAndSettle();
      expect(find.text('Stop'), findsNothing);
      expect(find.text('Remove'), findsNothing);
      expect(find.text('Connect'), findsOneWidget);
      controller.peerRemoteServices['second'] = [];
      await tester.pumpAndSettle();
      expect(find.byTooltip('Collapse details'), findsNothing);
      expect(find.text('cache').hitTestable(), findsNWidgets(2));
    },
  );
}
