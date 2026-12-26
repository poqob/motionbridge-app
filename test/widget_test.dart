import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motion_bridge/features/air_mouse/logic/air_mouse_provider.dart';
import 'package:motion_bridge/features/dimmer/ui/dimmer_slider.dart';
import 'package:motion_bridge/features/volume/logic/volume_provider.dart';
import 'package:motion_bridge/features/volume/ui/volume_slider.dart';
import 'package:motion_bridge/main.dart';
import 'package:motion_bridge/utils/network_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('App loads and opens iOS dock portrait control hub', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 2280);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const ProviderScope(child: MotionBridgeApp()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(MotionScreen), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();

    expect(find.text('CONTROLLERS'), findsNothing);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    expect(find.byIcon(Icons.lock_rounded), findsOneWidget);
    expect(find.byIcon(Icons.air_rounded), findsOneWidget);
    expect(find.byType(DimmerSlider), findsOneWidget);
    expect(find.byType(VolumeSlider), findsOneWidget);

    final dimmer = tester.widget<DimmerSlider>(find.byType(DimmerSlider));
    final volume = tester.widget<VolumeSlider>(find.byType(VolumeSlider));
    expect(dimmer.axis, Axis.horizontal);
    expect(volume.axis, Axis.horizontal);
  });

  test('Invalid QR payload returns false without throwing', () async {
    expect(await NetworkManager().connectFromQrPayload('not-json'), isFalse);
    expect(
      await NetworkManager().connectFromQrPayload('{"type":"other"}'),
      isFalse,
    );
    expect(
      await NetworkManager().connectFromQrPayload(
        '{"type":"motionbridge_qr","ips":[]}',
      ),
      isFalse,
    );
  });

  group('AirMouse gravity-aligned physics', () {
    test('flat portrait: wrist sweep moves X, pitch moves Y, barrel-roll ignored', () {
      // Sweep right around world vertical Z (negative wz)
      final rightSweep = projectAirMouseGyro(
        wx: 0,
        wy: 0,
        wz: -1.5,
        gx: 0,
        gy: 0,
        gz: 9.81,
        orientation: DeviceOrientation.portrait,
      );
      expect(rightSweep.dx, greaterThan(0.3));
      expect(rightSweep.dy.abs(), lessThan(0.01));

      // Tilt top up around +X (positive wx) -> cursor moves up (-Y)
      final upPitch = projectAirMouseGyro(
        wx: 1.5,
        wy: 0,
        wz: 0,
        gx: 0,
        gy: 0,
        gz: 9.81,
        orientation: DeviceOrientation.portrait,
      );
      expect(upPitch.dy, lessThan(-0.3));
      expect(upPitch.dx.abs(), lessThan(0.01));

      // Barrel-roll around Y axis produces zero horizontal/vertical drift
      final barrelRoll = projectAirMouseGyro(
        wx: 0,
        wy: 1.5,
        wz: 0,
        gx: 0,
        gy: 0,
        gz: 9.81,
        orientation: DeviceOrientation.portrait,
      );
      expect(barrelRoll, Offset.zero);
    });

    test('45-degree tilted hold: natural wrist sweep moves X cleanly', () {
      // Held at 45 deg: gravity = (0, 6.93, 6.93).
      // Sweeping right rotates around -g_hat -> wy=-1.0, wz=-1.0
      final sweep = projectAirMouseGyro(
        wx: 0,
        wy: -1.0,
        wz: -1.0,
        gx: 0,
        gy: 6.93,
        gz: 6.93,
        orientation: DeviceOrientation.portrait,
      );
      expect(sweep.dx, greaterThan(0.3));
      expect(sweep.dy.abs(), lessThan(0.01));

      // Twisting around the 45-deg pointing axis (0, 1, -1) produces zero drift
      final twist = projectAirMouseGyro(
        wx: 0,
        wy: 1.2,
        wz: -1.2,
        gx: 0,
        gy: 6.93,
        gz: 6.93,
        orientation: DeviceOrientation.portrait,
      );
      expect(twist, Offset.zero);
    });

    test('landscape tilted hold: vertical pitch moves Y cleanly regardless of orientation label', () {
      // Held in LandscapeLeft tilted 45 deg: +X is top, +Z is normal -> g = (6.93, 0, 6.93).
      // Tilting top up rotates positively around -Y -> wy = -1.5 -> cursor moves UP (-Y)
      final landscapePitchUp = projectAirMouseGyro(
        wx: 0,
        wy: -1.5,
        wz: 0,
        gx: 6.93,
        gy: 0,
        gz: 6.93,
        orientation: DeviceOrientation.landscapeRight, // even if label was mismatched
      );
      expect(landscapePitchUp.dy, lessThan(-0.3));
      expect(landscapePitchUp.dx.abs(), lessThan(0.01));
    });
  });

  test('VolumeNotifier unmutes when volume slider is adjusted', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(volumeProvider.notifier);
    notifier.toggleMute();
    expect(container.read(volumeProvider).isMuted, isTrue);

    notifier.updateVolume(65);
    expect(container.read(volumeProvider).isMuted, isFalse);
    expect(container.read(volumeProvider).value, 65);
  });
}
