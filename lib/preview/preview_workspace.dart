import 'package:flutter/material.dart';
import 'package:fungi_app/ui/widgets/directory_device_controls.dart';
import 'package:fungi_app/ui/widgets/service_directory_model.dart';
import 'package:fungi_app/ui/widgets/service_directory.dart';
import 'apply_preview.dart';
import 'sample_network.dart';

class PreviewWorkspace extends StatefulWidget {
  const PreviewWorkspace({
    super.key,
    this.initialScenario,
    this.unified = true,
    this.inlineDetails = false,
    this.exitFullScreen,
  });

  final Scenario? initialScenario;
  final bool unified, inlineDetails;
  final VoidCallback? exitFullScreen;
  @override
  State<PreviewWorkspace> createState() => _PreviewWorkspaceState();
}

class _PreviewWorkspaceState extends State<PreviewWorkspace> {
  late Scenario scenario;
  late List<SampleService> services;
  int revision = 0;
  int nextPort = 15432;
  late List<DirectoryDevice> devices;
  final trusted = <String, DirectoryDevice>{};
  @override
  void initState() {
    super.initState();
    resetNetwork(widget.initialScenario ?? Scenario.network);
  }

  void resetNetwork(Scenario value) {
    revision++;
    scenario = value;
    devices = switch (scenario) {
      Scenario.network => [local, home, studio, edge, archive],
      Scenario.offline => [local, archive],
      Scenario.empty => [local],
    };
    trusted.clear();
    if (scenario == Scenario.network) trusted[home.peer] = home;
    services = sampleServices()
        .where((s) => value != Scenario.empty && devices.contains(s.device))
        .toList();

    nextPort = 15432;
  }

  Future<DirectoryService?> apply(DirectoryDevice? scope) async {
    final service = await Navigator.push<SampleService>(
      context,
      MaterialPageRoute(
        builder: (_) => ApplyPreview(
          devices: devices,
          services: services,
          initial: scope ?? local,
        ),
      ),
    );

    if (!mounted || service == null) return null;
    setState(() => services.add(service));
    return entry(service);
  }

  DirectoryService entry(SampleService s) {
    final online = s.device.online;
    final connected = s.localPort != null;
    final web = s.kind == 'Web';
    final localAddress = s.device.isLocal && s.running && !web
        ? s.port
        : s.localPort;
    return DirectoryService(
      device: s.device,
      name: s.name,
      reference: '${s.name}@${s.device.host}',
      kind: s.kind,
      port: s.port,
      running: s.running,
      hint: online && s.running && !web && s.port == null
          ? 'No access endpoint configured.'
          : null,
      addresses: [
        if (localAddress != null)
          (label: 'Local address', value: '127.0.0.1:$localAddress'),
      ],
      onStart: online && !s.running
          ? () => setState(() => s.running = true)
          : null,
      onOpen: online && s.running && web
          ? () => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Web launch simulated for ${s.name}')),
            )
          : null,
      onConnect:
          online && s.running && !web && localAddress == null && s.port != null
          ? () => setState(() => s.localPort = nextPort++)
          : null,
      onDisconnect: connected ? () => setState(() => s.localPort = null) : null,
      onStop: online && s.running
          ? () => setState(() {
              s.running = false;
              s.localPort = null;
            })
          : null,
      onRemove: online && (!s.running || !s.device.isLocal)
          ? () => setState(() => services.remove(s))
          : null,
    );
  }

  Future<DirectoryDevice?> addDevice() async {
    final result = await showDevicePanel<DeviceInput>(
      context,
      DeviceEditor(
        devices: devices,
        nearby: [if (!devices.contains(nearbyDevice)) nearbyDevice],
      ),
    );
    if (!mounted || result == null) return null;
    final discovered = result.peer == nearbyDevice.peer;
    final device = DirectoryDevice(
      result.name,
      discovered ? nearbyDevice.host : result.peer,
      result.peer,
      online: discovered,
    );
    setState(() {
      devices.add(device);
      if (trusted.containsKey(device.peer)) trusted[device.peer] = device;
      if (discovered) services.add(SampleService(device, 'Files', 'Web', 3000));
    });
    return device;
  }

  Future<bool> changeTrust(DirectoryDevice device, bool grant) async {
    final confirmed = await confirmDeviceAction(
      context,
      device,
      grant ? 'Trust' : 'Revoke trust for',
      grant
          ? 'Only trust a device if you recognize its ID.'
          : 'This will not change your saved devices.',
      confirmLabel: grant ? 'Trust' : 'Revoke trust',
    );
    if (!mounted || !confirmed) return false;
    setState(() {
      if (grant) {
        trusted[device.peer] = device;
      } else {
        trusted.remove(device.peer);
      }
    });
    return true;
  }

  Future<void> inspect(DirectoryDevice device) async {
    final savedTrust = trusted.containsKey(device.peer);
    final action = await showDevicePanel<DeviceAction>(
      context,
      DeviceDetails(
        device: device,
        trusted: savedTrust,
        serviceCount: services.where((s) => s.device == device).length,
        diagnostics: {
          if (device.online)
            'OS': device == studio || device.isLocal ? 'macOS' : 'Linux',
          if (device.online)
            'Private IP': '192.0.2.${10 + devices.indexOf(device)}',
          if (!device.isLocal)
            'Connections': !device.online
                ? 'None'
                : device == edge
                ? 'Relay · 54 ms'
                : 'Direct · 8 ms',
        },
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case DeviceAction.rename:
        final edit = await showDevicePanel<DeviceInput>(
          context,
          DeviceEditor(device: device, devices: devices),
        );
        if (!mounted || edit == null) return;
        final updated = DirectoryDevice(
          edit.name,
          device.host,
          device.peer,
          online: device.online,
        );
        setState(() {
          devices[devices.indexOf(device)] = updated;
          if (savedTrust) trusted[updated.peer] = updated;
          for (final s in services.where((s) => s.device == device)) {
            s.device = updated;
          }
        });
      case DeviceAction.remove:
        final confirmed = await confirmDeviceAction(
          context,
          device,
          'Remove',
          savedTrust
              ? 'Remove from saved devices? Trust stays active until revoked in Settings.'
              : 'Remove this device and its services from this directory?',
        );
        if (!mounted || !confirmed) return;
        setState(() {
          devices.remove(device);
          services.removeWhere((s) => s.device == device);
        });
      case DeviceAction.trust:
      case DeviceAction.revoke:
        await changeTrust(device, action == DeviceAction.trust);
      case DeviceAction.refresh:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              device.online
                  ? 'Sample services refreshed for ${device.name}'
                  : 'Still offline. Showing last known services.',
            ),
          ),
        );
    }
  }

  Widget settings() => PopupMenuButton<String>(
    tooltip: 'Settings',
    icon: const Icon(Icons.settings_outlined),
    position: PopupMenuPosition.under,
    itemBuilder: (_) => const [
      PopupMenuItem(value: 'local', child: Text('This device')),
      PopupMenuItem(value: 'trust', child: Text('Trusted devices')),
    ],
    onSelected: (value) {
      if (value == 'local') {
        inspect(local);
      } else {
        showDevicePanel<void>(
          context,
          DeviceTrustList(
            devices: devices,
            trusted: trusted,
            onChange: changeTrust,
          ),
        );
      }
    },
  );

  @override
  Widget build(BuildContext context) {
    final exit = widget.exitFullScreen == null
        ? null
        : IconButton(
            tooltip: 'Exit full screen',
            icon: const Icon(Icons.fullscreen_exit),
            onPressed: widget.exitFullScreen,
          );

    return ServiceDirectory(
      key: ValueKey(revision),
      devices: devices,
      services: services.map(entry).toList(),
      initialDevice: switch (scenario) {
        Scenario.network => null,
        Scenario.offline => archive,
        Scenario.empty => local,
      },
      initialFavorites: {
        for (final s in services)
          if (s.favorite) s.device.serviceId(s.name),
      },
      onApply: apply,
      devicePageBuilder: widget.unified ? null : deviceList,
      onAddDevice: widget.unified ? addDevice : null,
      onInspectDevice: widget.unified ? inspect : null,
      inlineDetails: widget.inlineDetails,
      title: Row(
        children: [
          Image.asset('assets/images/logo.png', height: 24),
          const SizedBox(width: 8),
          const Flexible(child: Text('Fungi')),
        ],
      ),
      actions: [
        if (exit != null) exit,
        if (widget.unified) settings(),
        if (widget.initialScenario == null)
          PopupMenuButton<Scenario>(
            tooltip: 'Preview scenario',
            icon: const Icon(Icons.tune_outlined),
            initialValue: scenario,
            onSelected: (value) => setState(() => resetNetwork(value)),
            itemBuilder: (_) => [
              for (final s in Scenario.values)
                CheckedPopupMenuItem(
                  value: s,
                  checked: s == scenario,
                  child: Text(s.label),
                ),
            ],
          ),
      ],
    );
  }

  Widget deviceList(ValueChanged<DirectoryDevice> chooseDevice) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text('Devices', style: Theme.of(context).textTheme.headlineSmall),
      for (final d in devices)
        ExpansionTile(
          title: Text(d.name),
          subtitle: Text(
            '${d.host} · ${d == local
                ? 'Local'
                : d.online
                ? 'Online'
                : 'Offline'}',
          ),
          children: [
            ListTile(
              title: const Text('Peer ID'),
              subtitle: SelectableText(d.peer),
            ),
            ListTile(
              title: Text(
                d.online ? 'View services' : 'View last known services',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => chooseDevice(d),
            ),
          ],
        ),
    ],
  );
}
