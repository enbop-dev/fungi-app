part of '../main_preview.dart';

enum _Mode { window, phone, full }

class PreviewLab extends StatelessWidget {
  const PreviewLab({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Fungi Preview',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff8b5a2b)),
      scaffoldBackgroundColor: const Color(0xffeae9e6),
      iconTheme: const IconThemeData(size: 20),
    ),
    home: const _Workbench(),
  );
}

class _Workbench extends StatefulWidget {
  const _Workbench();
  @override
  State<_Workbench> createState() => _WorkbenchState();
}

class _WorkbenchState extends State<_Workbench> {
  static const phones = [
    Size(320, 568),
    Size(360, 800),
    Size(390, 844),
    Size(430, 932),
  ];
  _Mode? mode;
  _Mode previous = _Mode.window;
  Size? window;
  Size phone = phones[2];
  bool landscape = false;
  bool unified = true;
  bool inlineDetails = false;
  Scenario scenario = Scenario.network;
  ThemeMode themeMode = ThemeMode.system;
  int generation = 0;

  void switchTo(_Mode next) {
    setState(() {
      if (next == _Mode.full && mode != _Mode.full) previous = mode!;
      mode = next;
    });
  }

  Widget modeSwitch(bool compact) {
    return SegmentedButton<_Mode>(
      key: ValueKey(compact),
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        side: const BorderSide(color: Color(0xffd8d5ce)),
        selectedBackgroundColor: const Color(0xfff2e7d9),
        selectedForegroundColor: const Color(0xff774316),
      ),
      segments: [
        for (final (value, label, icon) in const [
          (_Mode.window, 'Window', Icons.desktop_windows_outlined),
          (_Mode.phone, 'Phone', Icons.phone_iphone),
          (_Mode.full, 'Full screen', Icons.fullscreen),
        ])
          ButtonSegment(
            value: value,
            icon: Icon(icon, size: 18),
            label: compact ? null : Text(label),
            tooltip: label,
          ),
      ],
      selected: {mode!},
      onSelectionChanged: (selection) => switchTo(selection.single),
    );
  }

  Widget controls(double width) {
    final dark =
        themeMode == ThemeMode.dark ||
        themeMode == ThemeMode.system &&
            MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final small = width < 680;
    final navigation = PopupMenuButton<bool>(
      tooltip: 'Compare navigation',
      position: PopupMenuPosition.under,
      initialValue: unified,
      onSelected: (value) => setState(() => unified = value),
      itemBuilder: (_) => [
        CheckedPopupMenuItem(
          value: true,
          checked: unified,
          child: const Text('Unified'),
        ),
        CheckedPopupMenuItem(
          value: false,
          checked: !unified,
          child: const Text('Bottom tabs'),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (width >= 540)
              Text(
                unified ? 'Unified' : 'Bottom tabs',
                style: Theme.of(context).textTheme.labelLarge,
              )
            else
              Icon(
                unified
                    ? Icons.view_sidebar_outlined
                    : Icons.view_agenda_outlined,
                size: 19,
              ),
            const Icon(Icons.expand_more, size: 16),
          ],
        ),
      ),
    );
    final themeButton = IconButton(
      tooltip: dark ? 'Use light theme' : 'Use dark theme',
      icon: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
      onPressed: () =>
          setState(() => themeMode = dark ? ThemeMode.light : ThemeMode.dark),
    );
    final reset = IconButton(
      tooltip: 'Reset scenario',
      icon: const Icon(Icons.restart_alt),
      onPressed: () => setState(() => generation++),
    );
    final scenarios = DropdownButtonHideUnderline(
      child: DropdownButton<Scenario>(
        value: scenario,
        isExpanded: small,
        icon: const Icon(Icons.expand_more, size: 18),
        style: Theme.of(context).textTheme.labelLarge,
        items: [
          for (final item in Scenario.values)
            DropdownMenuItem(
              value: item,
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: (value) => setState(() {
          scenario = value!;
          generation++;
        }),
      ),
    );
    return Material(
      color: Colors.white,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: small ? 8 : 20, vertical: 4),
        child: Column(
          children: [
            Row(
              children: [
                if (width >= 980) ...[
                  Image.asset('assets/images/logo.png', height: 26),
                  const SizedBox(width: 9),
                  const Text(
                    'Fungi Preview',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Align(
                    alignment: width >= 980
                        ? Alignment.center
                        : Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: modeSwitch(
                        width < 560 || width >= 680 && width < 1100,
                      ),
                    ),
                  ),
                ),
                if (!small) ...[
                  navigation,
                  const SizedBox(width: 12),
                  scenarios,
                  const SizedBox(width: 12),
                ],
                themeButton,
                reset,
              ],
            ),
            if (small)
              Row(
                children: [
                  navigation,
                  const SizedBox(width: 6),
                  Expanded(child: scenarios),
                  const SizedBox(width: 6),
                  sizeControls(),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget sizeControls() {
    if (mode == _Mode.phone) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonHideUnderline(
            child: DropdownButton<Size>(
              value: phone,
              icon: const Icon(Icons.expand_more, size: 18),
              style: Theme.of(context).textTheme.labelLarge,
              items: [
                for (final preset in phones)
                  DropdownMenuItem(
                    value: preset,
                    child: Text(
                      dimensions(landscape ? preset.flipped : preset),
                    ),
                  ),
              ],
              onChanged: (size) => setState(() => phone = size!),
            ),
          ),
          IconButton(
            tooltip: 'Rotate phone',
            icon: const Icon(Icons.screen_rotation_outlined),
            onPressed: () => setState(() => landscape = !landscape),
          ),
        ],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          dimensions(window!),
          style: Theme.of(context).textTheme.labelLarge,
        ),
        IconButton(
          tooltip: 'Fit window',
          icon: const Icon(Icons.fit_screen_outlined),
          onPressed: () => setState(() => window = null),
        ),
      ],
    );
  }

  String dimensions(Size size) =>
      '${size.width.round()} × ${size.height.round()}';

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    mode ??= screen.width < 600 ? _Mode.full : _Mode.window;
    window ??= Size(
      (screen.width - 80).clamp(320, 1180).toDouble(),
      (screen.height - 158).clamp(320, 820).toDouble(),
    );
    final full = mode == _Mode.full;
    return CallbackShortcuts(
      bindings: {
        if (full)
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              switchTo(previous),
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          top: !full,
          bottom: !full,
          left: !full,
          right: !full,
          child: Column(
            children: [
              if (!full) controls(screen.width),
              Expanded(key: const ValueKey('stage'), child: stage(full)),
              if (!full && screen.width >= 680)
                SizedBox(
                  height: 48,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (mode == _Mode.window &&
                          window!.width >= 880 &&
                          window!.height >= 480) ...[
                        DropdownButtonHideUnderline(
                          child: DropdownButton<bool>(
                            value: inlineDetails,
                            style: Theme.of(context).textTheme.labelLarge,
                            items: const [
                              DropdownMenuItem(
                                value: false,
                                child: Text('Side panel'),
                              ),
                              DropdownMenuItem(
                                value: true,
                                child: Text('Inline'),
                              ),
                            ],
                            onChanged: (value) =>
                                setState(() => inlineDetails = value!),
                          ),
                        ),
                        const SizedBox(width: 24),
                      ],
                      sizeControls(),
                      if (mode == _Mode.window && screen.width >= 860)
                        const Text(
                          'Drag the edges to resize',
                          style: TextStyle(
                            color: Color(0xff695f57),
                            fontSize: 13,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget stage(bool full) => LayoutBuilder(
    builder: (context, constraints) {
      final space = constraints.biggest;
      final size = switch (mode!) {
        _Mode.full => space,
        _Mode.phone => landscape ? phone.flipped : phone,
        _Mode.window => window!,
      };
      final scale = full
          ? 1.0
          : math.min(
              1.0,
              math.min(
                math.max(1.0, space.width - 40) / size.width,
                math.max(1.0, space.height - 44) / size.height,
              ),
            );
      final frame = Rect.fromCenter(
        center: space.center(Offset.zero),
        width: size.width * scale,
        height: size.height * scale,
      );
      final radius = BorderRadius.circular(
        full
            ? 0
            : mode == _Mode.phone
            ? 22
            : 10,
      );
      final media = MediaQuery.of(context);
      final keyboard = (media.viewInsets.bottom - frame.top) / scale;
      final viewport = full
          ? media
          : media.copyWith(
              size: size,
              padding: EdgeInsets.zero,
              viewPadding: EdgeInsets.zero,
              viewInsets: EdgeInsets.only(
                bottom: keyboard.clamp(0.0, size.height - 200),
              ),
            );
      return Stack(
        children: [
          Positioned.fromRect(
            rect: frame,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                boxShadow: full
                    ? null
                    : const [
                        BoxShadow(
                          color: Color(0x19000000),
                          blurRadius: 20,
                          offset: Offset(0, 5),
                        ),
                        BoxShadow(color: Color(0x24000000), spreadRadius: 1),
                      ],
              ),
              child: ClipRRect(
                borderRadius: radius,
                child: FittedBox(
                  fit: BoxFit.fill,
                  child: SizedBox.fromSize(
                    size: size,
                    child: MediaQuery(
                      data: viewport,
                      child: FungiPreview(
                        key: ValueKey(generation),
                        scenario: scenario,
                        unified: unified,
                        inlineDetails: inlineDetails,
                        themeMode: themeMode,
                        exitFullScreen: full ? () => switchTo(previous) : null,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (mode == _Mode.window) ...handles(frame, scale),
        ],
      );
    },
  );

  List<Widget> handles(Rect frame, double scale) {
    Widget grip(
      Rect area,
      MouseCursor cursor, {
      bool horizontal = false,
      bool vertical = false,
      required Widget child,
    }) {
      return Positioned.fromRect(
        rect: area,
        child: MouseRegion(
          cursor: cursor,
          child: GestureDetector(
            key: ValueKey('resize-$horizontal-$vertical'),
            behavior: HitTestBehavior.opaque,
            onPanUpdate: (event) {
              // The frame stays centered, so each edge moves half the size delta.
              final delta = event.delta * (2 / scale);
              setState(
                () => window = Size(
                  (window!.width + (horizontal ? delta.dx : 0))
                      .clamp(320, 2560)
                      .roundToDouble(),
                  (window!.height + (vertical ? delta.dy : 0))
                      .clamp(320, 1600)
                      .roundToDouble(),
                ),
              );
            },
            child: Center(child: child),
          ),
        ),
      );
    }

    Widget bar(double w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: const Color(0xff938e85),
        borderRadius: BorderRadius.circular(4),
      ),
    );
    return [
      grip(
        Rect.fromLTWH(
          frame.right,
          frame.top,
          20,
          math.max(1.0, frame.height - 12),
        ),
        SystemMouseCursors.resizeLeftRight,
        horizontal: true,
        child: bar(4, 40),
      ),
      grip(
        Rect.fromLTWH(
          frame.left,
          frame.bottom,
          math.max(1.0, frame.width - 12),
          22,
        ),
        SystemMouseCursors.resizeUpDown,
        vertical: true,
        child: bar(40, 4),
      ),
      grip(
        Rect.fromLTWH(frame.right - 10, frame.bottom - 10, 30, 30),
        SystemMouseCursors.resizeUpLeftDownRight,
        horizontal: true,
        vertical: true,
        child: Transform.rotate(
          angle: -math.pi / 4,
          child: const Icon(
            Icons.drag_handle,
            size: 18,
            color: Color(0xff736f68),
          ),
        ),
      ),
    ];
  }
}
