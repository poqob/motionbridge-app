import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:motion_bridge/constants/app_styles.dart';
import 'dimmer_view.dart';

class DimmerSlider extends ConsumerWidget {
  final double width;
  final double height;
  final Axis axis;

  const DimmerSlider({
    super.key,
    this.width = 120,
    required this.height,
    this.axis = Axis.vertical,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dimmerProvider);
    final notifier = ref.read(dimmerProvider.notifier);
    final theme = Theme.of(context);
    final isHorizontal = axis == Axis.horizontal;
    final pct = (state.value * 100).toInt();

    final sliderWidget = SliderTheme(
      data: SliderThemeData(
        trackHeight: isHorizontal ? height : width,
        activeTrackColor: theme.colorScheme.secondary.withValues(alpha: 0.55),
        inactiveTrackColor: Colors.transparent,
        thumbColor: theme.colorScheme.primary,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 0),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 0),
        trackShape: _CustomTrackShape(),
        padding: EdgeInsets.zero,
      ),
      child: Slider(
        value: state.value,
        onChanged: notifier.updateDimmer,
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
                    child: IgnorePointer(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.light_mode_rounded,
                              color: theme.colorScheme.onSurface,
                              size: 22,
                            ),
                            Text(
                              '$pct%',
                              style: TextStyle(
                                color: theme.colorScheme.onSurface,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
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
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.light_mode_rounded,
                            color: Colors.white,
                            size: width * 0.38,
                          ),
                          SizedBox(height: height < 180 ? 4 : 8),
                          Text(
                            '$pct',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: width * 0.28,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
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
