import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:motion_bridge/constants/app_styles.dart';
import '../logic/volume_provider.dart';

class VolumeSlider extends ConsumerWidget {
  final double width;
  final double height;
  final Axis axis;

  const VolumeSlider({
    super.key,
    this.width = 120,
    required this.height,
    this.axis = Axis.vertical,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(volumeProvider);
    final notifier = ref.read(volumeProvider.notifier);
    final theme = Theme.of(context);
    final isHorizontal = axis == Axis.horizontal;

    final sliderWidget = SliderTheme(
      data: SliderThemeData(
        trackHeight: isHorizontal ? height : width,
        activeTrackColor: theme.colorScheme.secondary.withValues(alpha: 0.55),
        inactiveTrackColor: Colors.transparent,
        thumbColor: state.isMuted
            ? theme.colorScheme.error
            : theme.colorScheme.primary,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 0),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 0),
        trackShape: _CustomTrackShape(),
        padding: EdgeInsets.zero,
      ),
      child: Slider(
        min: 0,
        max: 100,
        value: state.value,
        onChanged: notifier.updateVolume,
        onChangeEnd: (_) => notifier.flushVolume(),
      ),
    );

    return SizedBox(
      width: width,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(isHorizontal ? 22 : 32),
        child: BackdropFilter(
          filter: AppStyles.backdropFilter,
          child: Container(
            decoration: AppStyles.glassDecoration(context),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (isHorizontal)
                  Positioned.fill(child: sliderWidget)
                else
                  RotatedBox(quarterTurns: 3, child: sliderWidget),
                if (isHorizontal)
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          GestureDetector(
                            onTap: notifier.toggleMute,
                            behavior: HitTestBehavior.opaque,
                            child: Padding(
                              padding: const EdgeInsets.all(6.0),
                              child: Icon(
                                state.isMuted
                                    ? Icons.volume_off_rounded
                                    : Icons.volume_up_rounded,
                                color: state.isMuted
                                    ? theme.colorScheme.error
                                    : theme.colorScheme.onSurface,
                                size: 22,
                              ),
                            ),
                          ),
                          IgnorePointer(
                            child: Text(
                              state.isMuted
                                  ? 'MUTE'
                                  : '${state.value.toInt()}%',
                              style: TextStyle(
                                color: state.isMuted
                                    ? theme.colorScheme.error
                                    : theme.colorScheme.onSurface,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: EdgeInsets.only(
                        bottom: height < 180 ? 14.0 : 24.0,
                      ),
                      child: GestureDetector(
                        onTap: notifier.toggleMute,
                        behavior: HitTestBehavior.opaque,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              state.isMuted
                                  ? Icons.volume_off_rounded
                                  : Icons.volume_up_rounded,
                              color: state.isMuted
                                  ? theme.colorScheme.error
                                  : Colors.white,
                              size: width * 0.38,
                            ),
                            SizedBox(height: height < 180 ? 4 : 8),
                            Text(
                              state.isMuted ? 'MUTE' : '${state.value.toInt()}',
                              style: TextStyle(
                                color: state.isMuted
                                    ? theme.colorScheme.error
                                    : Colors.white,
                                fontSize: width * 0.28,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CustomTrackShape extends RoundedRectSliderTrackShape {
  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    final double trackHeight = sliderTheme.trackHeight ?? 0;
    final double trackLeft = offset.dx;
    final double trackTop =
        offset.dy + (parentBox.size.height - trackHeight) / 2;
    final double trackWidth = parentBox.size.width;
    return Rect.fromLTWH(trackLeft, trackTop, trackWidth, trackHeight);
  }
}
