import 'package:app_ui/app_ui.dart';
import 'package:app_ui/src/previews/themed_preview.dart';
import 'package:material_ui/material_ui.dart';

/// Buttons, icon buttons and the icons.
@ThemedPreview(name: 'Buttons', group: 'Controls')
Widget buttonsPreview() => PreviewFrame(
  padding: const EdgeInsets.all(AppSpacing.gutter),
  builder: (context, palette) => Wrap(
    spacing: AppSpacing.s16,
    runSpacing: AppSpacing.s16,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      AppButton(label: 'Reintentar', onPressed: () {}),
      AppButton(
        label: 'Reintentar',
        variant: AppButtonVariant.outlined,
        onPressed: () {},
      ),
      const AppButton(label: 'Reintentar', onPressed: null),
      AppIconButton(
        icon: AppIcons.refresh,
        semanticLabel: 'Actualizar lista',
        onPressed: () {},
      ),
      AppIconButton(
        icon: AppIcons.back,
        semanticLabel: 'Volver al listado',
        onPressed: () {},
      ),
      for (final icon in AppIcons.values) AppIcon(icon),
    ],
  ),
);

/// What a control looks like while what it started is still going.
@ThemedPreview(name: 'Busy buttons', group: 'Controls')
Widget busyButtonsPreview() => PreviewFrame(
  padding: const EdgeInsets.all(AppSpacing.gutter),
  builder: (context, palette) => Wrap(
    spacing: AppSpacing.s16,
    runSpacing: AppSpacing.s16,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      AppButton(label: 'Reintentar', busy: true, onPressed: () {}),
      AppButton(
        label: 'Reintentar',
        variant: AppButtonVariant.outlined,
        busy: true,
        onPressed: () {},
      ),
      AppIconButton(
        icon: AppIcons.refresh,
        semanticLabel: 'Actualizar lista',
        busy: true,
        onPressed: () {},
      ),
      BusySpinner(color: AppColors.of(context).ink),
    ],
  ),
);

/// The switch between bars and radar: at its own size and filling the
/// width, as on a phone.
@ThemedPreview(name: 'Segmented switch', group: 'Controls')
Widget segmentedSwitchPreview() => PreviewFrame(
  padding: const EdgeInsets.all(AppSpacing.gutter),
  builder: (context, palette) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (expand, selected) in [(true, 'bars'), (false, 'radar')]) ...[
        SegmentedSwitch<String>(
          options: const {'bars': 'Barras', 'radar': 'Radar'},
          selected: selected,
          semanticLabel: 'Vista de las estadísticas',
          expand: expand,
          onChanged: (_) {},
        ),
        const SizedBox(height: AppSpacing.s16),
      ],
    ],
  ),
);

/// The info button. Press it to open its explanation.
@ThemedPreview(name: 'Info tip', group: 'Controls')
Widget infoTipPreview() => PreviewFrame(
  height: 220,
  padding: const EdgeInsets.all(AppSpacing.gutter),
  builder: (context, palette) => const Align(
    alignment: AlignmentDirectional.bottomStart,
    child: InfoTip(
      semanticLabel: 'Cómo leer el radar',
      title: 'Escala del radar',
      clearance: 0,
      rows: [
        (value: '50', label: 'línea interior'),
        (value: '100', label: 'línea media'),
        (value: '150', label: 'borde'),
      ],
    ),
  ),
);

/// The base of every control and the pieces that move it.
@ThemedPreview(name: 'Primitives', group: 'Controls')
Widget primitivesPreview() => PreviewFrame(
  padding: const EdgeInsets.all(AppSpacing.gutter),
  builder: (context, palette) {
    final colors = AppColors.of(context);
    final text = AppTextStyles.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Pressable(
          onPressed: () {},
          semanticLabel: 'Pulsar',
          builder: (context, states) => PressScale(
            pressed: states.contains(WidgetState.pressed),
            scale: 0.9,
            child: ColoredBox(
              color: states.contains(WidgetState.hovered)
                  ? colors.paperDeep
                  : colors.paperDim,
              child: const SizedBox.square(dimension: AppSizes.touchTarget),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.s16),
        Entrance(
          child: FitText(
            'Un nombre que se encoge hasta caber en el ancho',
            style: text.rowName.copyWith(color: colors.ink),
          ),
        ),
        const SizedBox(height: AppSpacing.s16),
        CountUp(value: 534, style: text.totalValue.copyWith(color: colors.ink)),
      ],
    );
  },
);
