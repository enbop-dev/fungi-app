import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get_storage/get_storage.dart';
import 'package:fungi_app/app/controllers/fungi_controller.dart';
import 'package:fungi_app/src/grpc/generated/fungi_daemon.pbgrpc.dart';
import 'package:grpc/grpc.dart' as grpc;

/// Delay one real loopback RPC after the client has already read its accesses.
class _Daemon extends FungiDaemonServiceBase {
  final blocked = Completer<void>();
  final release = Completer<void>();
  bool cold = false;
  int port = 15432;
  int attaches = 0;
  int grants = 0;
  bool attached = false;

  @override
  Future<Empty> trustDevice(
    grpc.ServiceCall call,
    TrustDeviceRequest request,
  ) async {
    grants++;
    return Empty();
  }

  bool web = false;
  String id = 'local';
  String config = '/fungi/config.toml';
  String coreVersion = '0.7.0';

  @override
  Future<VersionResponse> version(grpc.ServiceCall call, Empty request) async =>
      VersionResponse(version: coreVersion);

  @override
  Future<PeerIdResponse> peerId(grpc.ServiceCall call, Empty request) async =>
      PeerIdResponse(peerId: id);

  @override
  Future<ConfigFilePathResponse> configFilePath(
    grpc.ServiceCall call,
    Empty request,
  ) async => ConfigFilePathResponse(configFilePath: config);

  @override
  Future<ListServicesResponse> listServices(
    grpc.ServiceCall call,
    Empty request,
  ) async => throw grpc.GrpcError.unavailable('daemon stopped');

  @override
  Future<ServiceAccessResponse> attachServiceAccess(
    grpc.ServiceCall call,
    AttachServiceAccessRequest request,
  ) async {
    attaches++;
    attached = true;
    return ServiceAccessResponse(
      serviceAccessJson: jsonEncode({
        'peer_id': request.peerId,
        'service_name': request.serviceName,
        'endpoints': [
          {'local_host': '127.0.0.1', 'local_port': port},
        ],
      }),
    );
  }

  @override
  Future<Empty> detachServiceAccess(
    grpc.ServiceCall call,
    DetachServiceAccessRequest request,
  ) async {
    attached = false;
    return Empty();
  }

  @override
  Future<ServiceAccessesResponse> listServiceAccesses(
    grpc.ServiceCall call,
    ListServiceAccessesRequest request,
  ) async => ServiceAccessesResponse(
    serviceAccessesJson: jsonEncode([
      if (!cold)
        for (final id in request.peerId.isEmpty ? ['a', 'b'] : [request.peerId])
          {
            'peer_id': id,
            'service_name': 'cache',
            'endpoints': [
              {'local_host': '127.0.0.1', 'local_port': port},
            ],
          },
    ]),
  );

  @override
  Future<DeviceServiceSnapshotResponse> getDeviceServiceSnapshot(
    grpc.ServiceCall call,
    DeviceServiceSnapshotRequest request,
  ) async {
    final delay = !cold && !blocked.isCompleted;
    if (delay) {
      blocked.complete();
      await release.future;
    }
    return DeviceServiceSnapshotResponse(
      snapshotJson: jsonEncode({
        'services': [
          if (!cold || request.refresh)
            {
              'name': 'cache',
              if (web) 'usage': {'kind': 'web', 'path': '/health'},
              'status': {'phase': delay ? 'stopped' : 'running'},
              'endpoints': [
                {'name': 'main', 'protocol': 'tcp'},
              ],
            },
        ],
      }),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory folder;
  setUpAll(() async {
    folder = await Directory.systemTemp.createTemp('fungi-directory-refresh');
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

  late _Daemon daemon;
  late FungiDaemonClient other;
  late FungiController controller;
  setUp(() async {
    daemon = _Daemon();
    final server = grpc.Server.create(services: [daemon]);
    await server.serve(address: InternetAddress.loopbackIPv4, port: 0);
    final channel = grpc.ClientChannel(
      '127.0.0.1',
      port: server.port!,
      options: const grpc.ChannelOptions(
        credentials: grpc.ChannelCredentials.insecure(),
      ),
    );
    final secondChannel = grpc.ClientChannel(
      '127.0.0.1',
      port: server.port!,
      options: const grpc.ChannelOptions(
        credentials: grpc.ChannelCredentials.insecure(),
      ),
    );
    other = FungiDaemonClient(secondChannel);
    addTearDown(() async {
      await secondChannel.shutdown();
      if (!daemon.release.isCompleted) daemon.release.complete();
      await channel.shutdown();
      await server.shutdown();
    });
    controller = FungiController()..fungiClient = FungiDaemonClient(channel);
    controller.addressBook.addAll([
      DeviceInfo(peerId: 'a'),
      DeviceInfo(peerId: 'b'),
    ]);
  });

  for (final oldPeer in ['a', 'b', null]) {
    test(
      'delayed refresh for ${oldPeer ?? "all"} preserves the latest access on a',
      () async {
        final old = controller.refreshAvailableServicesData(peerId: oldPeer);
        await daemon.blocked.future.timeout(const Duration(seconds: 4));
        daemon.port = 15433;
        await controller.refreshAvailableServicesData(
          peerId: 'a',
          cached: true,
        );
        daemon.release.complete();
        await old;
        final service = controller.peerRemoteServices['a']!.single;
        expect(service.usableLocalAccessEndpoint!.localPort, 15433);
        expect(service.running, isTrue);
        if (oldPeer != 'a') {
          expect(
            controller
                .peerRemoteServices['b']!
                .single
                .usableLocalAccessEndpoint!
                .localPort,
            15432,
          );
        }
        expect(controller.availableServicesLoading.value, isFalse);
      },
    );
  }

  test('delayed inventory cannot undo a newer running snapshot', () async {
    final old = controller.refreshPeerDeviceServicesData(peerId: 'a');
    await daemon.blocked.future.timeout(const Duration(seconds: 4));
    await controller.refreshPeerDeviceServicesData(peerId: 'a');
    daemon.release.complete();
    await old;
    expect(controller.peerDeviceServices['a']!.single.running, isTrue);
    expect(controller.peerRemoteServices['a']!.single.running, isTrue);
  });

  test(
    'live startup inventory supplies TCP endpoints after an empty cache',
    () async {
      daemon.cold = true;
      await Future.wait([
        controller.refreshAvailableServicesData(cached: true),
        controller.refreshPeerDeviceServicesData(cached: true),
      ]);
      expect(controller.peerRemoteServices['a'], isEmpty);
      await controller.refreshPeerDeviceServicesData();
      expect(controller.peerDeviceServices['a']!.single.running, isTrue);
      expect(controller.peerRemoteServices['a']!.single.canConnect, isTrue);
    },
  );

  test(
    'lost external session clears stale data and rejects a different daemon',
    () async {
      int discoveries = 0;
      final old = controller.fungiClient;
      final c = FungiController(
        discoverDaemon: () async {
          discoveries++;
          return old;
        },
      )..fungiClient = old;
      c.isDaemonEnabled.value = true;
      c.daemonManagedExternally.value = true;
      c.daemonConnectionState.value = DaemonConnectionState.connected;
      c.peerId.value = daemon.id;
      c.localServices.value = List.empty(growable: false);
      c.configFilePath.value = daemon.config;
      c.addressBook.add(DeviceInfo(peerId: 'a'));
      daemon.blocked.complete();
      await c.refreshAvailableServicesData();
      expect(c.peerRemoteServices, isNotEmpty);
      await c.refreshLocalServicesData();
      expect(c.daemonConnectionState.value, DaemonConnectionState.failed);
      expect(c.peerRemoteServices, isEmpty);
      expect(c.canDisconnectDaemonSession, isTrue);
      daemon.id = 'other';
      await c.retryConnection();
      expect(discoveries, 1);
      expect(c.daemonError.value, contains('device ID'));
      daemon.id = 'local';
      daemon.config = '/elsewhere/config.toml';
      await c.retryConnection();
      expect(c.daemonError.value, contains('configuration path'));
      daemon.config = c.configFilePath.value;
      daemon.coreVersion = '0.6.0';
      await c.retryConnection();
      expect(c.daemonError.value, contains('requires daemon'));
      expect(c.daemonConnectionState.value, DaemonConnectionState.failed);
      expect(discoveries, 3);
      expect(c.peerId.value, 'local');
      expect(c.daemonManager.isRunning, isFalse);
    },
  );

  for (final mutation in [true, false]) {
    test(
      'identity swap blocks ${mutation ? "Trust" : "reads"} before heartbeat',
      () async {
        controller.daemonManagedExternally.value = true;
        controller.daemonConnectionState.value =
            DaemonConnectionState.connected;
        controller.peerId.value = daemon.id;
        controller.configFilePath.value = daemon.config;
        controller.fungiClient = other;
        daemon.id = 'replacement';
        if (mutation) {
          await expectLater(
            controller.addTrustedDevice(DeviceInfo(peerId: 'a')),
            throwsA(isA<grpc.GrpcError>()),
          );
        } else {
          await controller.refreshAvailableServicesData();
        }
        expect(daemon.grants, 0);
        expect(
          controller.daemonConnectionState.value,
          DaemonConnectionState.failed,
        );
        expect(controller.peerRemoteServices, isEmpty);
        expect(controller.addressBook, isEmpty);
      },
    );
  }

  for (final web in [false, true]) {
    test(
      'second client detach leaves ${web ? "Web" : "TCP"} unconfirmed until user Copy',
      () async {
        daemon.blocked.complete();
        daemon.web = web;
        await controller.refreshAvailableServicesData();
        expect(await controller.confirmAccessForCopy('a', 'cache'), isTrue);
        expect(daemon.attached, isTrue);
        await other.detachServiceAccess(
          DetachServiceAccessRequest(peerId: 'a', serviceName: 'cache'),
        );
        await controller.refreshDirectoryAccesses();
        final previous = controller.peerRemoteServices['a']!.single;
        expect(daemon.attached, isFalse);
        expect(daemon.attaches, 1);
        expect(previous.accessAttached, isFalse);
        expect(previous.unconfirmed, isTrue);
        expect(controller.remoteWebLaunchUri(previous), isNull);
        daemon.port = 25432;
        expect(await controller.confirmAccessForCopy('a', 'cache'), isTrue);
        expect(daemon.attaches, 2);
        final latest = controller.peerRemoteServices['a']!.single;
        expect(latest.usableLocalAccessEndpoint!.localPort, 25432);
        if (web) expect(controller.remoteWebLaunchUri(latest)!.port, 25432);
      },
    );
    testWidgets(
      'detach and refresh never resurrect saved ${web ? 'Web' : 'TCP'} ports',
      (tester) async {
        daemon.blocked.complete();
        daemon.web = web;
        final opened = <String>[];
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/url_launcher'),
          (call) async {
            opened.add(call.arguments['url'] as String);
            return true;
          },
        );
        await tester.pumpWidget(
          GetMaterialApp(
            builder: FlutterSmartDialog.init(),
            home: const Scaffold(),
          ),
        );
        addTearDown(Get.reset);
        final result = await tester.runAsync(() async {
          await controller.refreshAvailableServicesData();
          final peer = controller.peerRemoteServices;
          expect(peer['a']!.single.accessAttached, isFalse);
          expect(controller.remoteWebLaunchUri(peer['a']!.single), isNull);
          Future<void> connect(String id) => web
              ? controller.openRemoteWebService(
                  peerId: id,
                  serviceName: 'cache',
                )
              : controller.attachRemoteServiceAccess(
                  peerId: id,
                  serviceName: 'cache',
                );
          await connect('b');
          await connect('a');
          await controller.refreshAvailableServicesData();
          expect(peer['a']!.single.accessAttached, isTrue);
          await controller.detachRemoteServiceAccess(
            peerId: 'a',
            serviceName: 'cache',
          );
          await controller.refreshAvailableServicesData();
          expect(peer['a']!.single.accessAttached, isFalse);
          expect(peer['a']!.single.canShowAddress, isFalse);
          expect(controller.remoteWebLaunchUri(peer['a']!.single), isNull);
          expect(peer['b']!.single.accessAttached, isTrue);
          daemon.port = 15500;
          await connect('a');
          expect(daemon.attaches, 3);
          expect(peer['a']!.single.usableLocalAccessEndpoint!.localPort, 15500);
          if (web) expect(opened.last, 'http://127.0.0.1:15500/health');
          // Let the unawaited post-attach inventory RPC finish before
          // leaving the real I/O zone and shutting down the test channel.
          while (controller.peerDeviceServicesLoading.values.any((v) => v)) {
            await Future<void>.delayed(const Duration(milliseconds: 5));
          }
          return true;
        });
        expect(result, isTrue);
        await tester.pumpAndSettle();
        for (var i = 0; i < 4 && Get.isSnackbarOpen; i++) {
          unawaited(Get.closeCurrentSnackbar());
          await tester.pumpAndSettle();
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
          await tester.pumpAndSettle();
        }
      },
    );
  }
}
