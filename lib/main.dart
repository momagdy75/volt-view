import 'package:flutter/material.dart';

import 'state/battery_controller.dart';
import 'transport/simulated_battery.dart';
import 'ui/dashboard.dart';
import 'ui/palette.dart';

void main() => runApp(const VoltViewApp());

class VoltViewApp extends StatefulWidget {
  const VoltViewApp({super.key});

  @override
  State<VoltViewApp> createState() => _VoltViewAppState();
}

class _VoltViewAppState extends State<VoltViewApp> {
  final _controller = BatteryController(SimulatedBattery());

  @override
  void initState() {
    super.initState();
    _controller.connect();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VoltView',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'Inter',
        colorScheme: ColorScheme.fromSeed(
          seedColor: Palette.charge,
          brightness: Brightness.dark,
          surface: Palette.background,
          onSurface: Palette.text,
        ),
        scaffoldBackgroundColor: Palette.background,
      ),
      home: Dashboard(controller: _controller),
    );
  }
}
