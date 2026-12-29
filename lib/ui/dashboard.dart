import 'package:flutter/material.dart';

import '../protocol/telemetry.dart';
import '../state/battery_controller.dart';
import 'palette.dart';
import 'power_chart.dart';

class Dashboard extends StatelessWidget {
  const Dashboard({super.key, required this.controller});

  final BatteryController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final data = controller.latest;
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    _Header(controller: controller),
                    const SizedBox(height: 24),
                    if (data == null)
                      const _Waiting()
                    else ...[
                      _Charge(data: data),
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 150,
                        child: PowerChart(
                          values: controller.powerHistory,
                          capacity: BatteryController.historyLength,
                        ),
                      ),
                      const SizedBox(height: 20),
                      _Readings(data: data),
                      const SizedBox(height: 24),
                      _Cells(data: data),
                      const SizedBox(height: 20),
                      Text(
                        '${controller.framesReceived} frames received, '
                        '${controller.framesRejected} rejected by checksum',
                        style: const TextStyle(color: Palette.muted, fontSize: 13),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.controller});
  final BatteryController controller;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (controller.link) {
      LinkState.live => ('Live, simulated pack', Palette.charge),
      LinkState.connecting => ('Connecting', Palette.discharge),
      LinkState.disconnected => ('Disconnected', Palette.muted),
    };
    final offline = controller.link == LinkState.disconnected;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('VoltView',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
              Text(label, style: TextStyle(color: color, fontSize: 14)),
            ],
          ),
        ),
        OutlinedButton(
          onPressed: offline ? controller.connect : controller.disconnect,
          child: Text(offline ? 'Connect' : 'Disconnect'),
        ),
      ],
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 80),
        child: Text(
          'No readings yet. Connect to start receiving telemetry.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Palette.muted),
        ),
      );
}

class _Charge extends StatelessWidget {
  const _Charge({required this.data});
  final Telemetry data;

  @override
  Widget build(BuildContext context) {
    final charging = data.currentMilliamps >= 0;
    final color = charging ? Palette.charge : Palette.discharge;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text('${data.stateOfCharge}%',
                style: const TextStyle(
                    fontSize: 72, fontWeight: FontWeight.w700, height: 1.05)),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                '${charging ? 'Charging' : 'Discharging'} at '
                '${data.watts.abs().toStringAsFixed(0)} W',
                style: TextStyle(color: color, fontSize: 17, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: data.stateOfCharge / 100,
            minHeight: 8,
            color: color,
            backgroundColor: Palette.line,
          ),
        ),
        for (final alarm in data.alarms)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(children: [
              const Icon(Icons.warning_amber_rounded, color: Palette.alarm, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(_describe(alarm), style: const TextStyle(color: Palette.alarm)),
              ),
            ]),
          ),
      ],
    );
  }

  String _describe(PackAlarm alarm) => switch (alarm) {
        PackAlarm.cellOverVoltage => 'A cell is above its safe voltage',
        PackAlarm.cellUnderVoltage => 'A cell is below its safe voltage',
        PackAlarm.overTemperature => 'Pack temperature is too high',
        PackAlarm.overCurrent => 'Current is above the pack limit',
      };
}

class _Readings extends StatelessWidget {
  const _Readings({required this.data});
  final Telemetry data;

  @override
  Widget build(BuildContext context) {
    final items = {
      'Voltage': '${data.packVolts.toStringAsFixed(2)} V',
      'Current': '${data.amps.toStringAsFixed(1)} A',
      'Temperature': '${data.celsius.toStringAsFixed(1)} °C',
      'Imbalance': '${data.delta} mV',
    };
    return Column(
      children: [
        for (final MapEntry(:key, :value) in items.entries)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Palette.line)),
            ),
            child: Row(children: [
              Expanded(child: Text(key, style: const TextStyle(color: Palette.muted))),
              Text(value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontFeatures: [FontFeature.tabularFigures()],
                  )),
            ]),
          ),
      ],
    );
  }
}

class _Cells extends StatelessWidget {
  const _Cells({required this.data});
  final Telemetry data;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Cells', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 17)),
        const SizedBox(height: 10),
        GridView(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            mainAxisExtent: 54,
          ),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final (index, cell) in data.cellMillivolts.indexed)
              _Cell(number: index + 1, millivolts: cell, data: data),
          ],
        ),
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.number, required this.millivolts, required this.data});
  final int number;
  final int millivolts;
  final Telemetry data;

  @override
  Widget build(BuildContext context) {
    final position = data.delta == 0 ? 0.5 : (millivolts - data.lowestCell) / data.delta;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Color.lerp(Palette.surface, const Color(0xFF285A41), position),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text((millivolts / 1000).toStringAsFixed(3), maxLines: 1, softWrap: false,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          Text('Cell $number', maxLines: 1, softWrap: false,
              style: const TextStyle(color: Palette.muted, fontSize: 11)),
        ],
      ),
    );
  }
}
