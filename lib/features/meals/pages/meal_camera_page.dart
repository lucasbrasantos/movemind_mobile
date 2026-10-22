import 'dart:async';
import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../app/app_images.dart';
import '../../../app/theme/app_feature_colors.dart';
import '../../../app/theme/app_tokens.dart';
import '../providers/meal_camera_store.dart';
import '../widgets/meal_camera_viewfinder.dart';

/// Light chrome over a scrim keeps contrast over any live image in both themes.
class MealCameraPage extends StatefulWidget {
  const MealCameraPage({super.key});
  @override
  State<MealCameraPage> createState() => _MealCameraPageState();
}

class _MealCameraPageState extends State<MealCameraPage>
    with WidgetsBindingObserver {
  MealCameraStore? _camera;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _camera = context.read<MealCameraStore>();
      unawaited(_camera!.setForeground(true));
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    unawaited(
      _camera?.setForeground(state == AppLifecycleState.resumed) ??
          Future.value(),
    );
  }

  Future<void> _capture() async {
    final photo = await _camera?.capture();
    if (mounted && photo != null) Navigator.pop(context, photo);
  }

  Future<void> _gallery() async {
    final photo = await _camera?.chooseGallery();
    if (mounted && photo != null) Navigator.pop(context, photo);
  }

  void _help() {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) {
        final theme = Theme.of(context);
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Uma boa foto ajuda',
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.lg),
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.crop_free_rounded),
                  title: Text('Mostre o prato inteiro'),
                  subtitle: Text(
                    'A moldura é um guia. A foto será mantida por inteiro, sem recorte.',
                  ),
                ),
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.wb_sunny_outlined),
                  title: Text('Prefira uma boa luz'),
                  subtitle: Text(
                    'Evite sombras fortes e mantenha a lente limpa.',
                  ),
                ),
                const ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.center_focus_strong_outlined),
                  title: Text('Fotografe de cima'),
                  subtitle: Text(
                    'Segure o celular firme e deixe os alimentos visíveis.',
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Entendi'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final camera = context.watch<MealCameraStore>();
    final accent = theme.extension<AppFeatureColors>()!.editorial;
    final padding = MediaQuery.paddingOf(context);
    final instructionStyle = theme.textTheme.bodyMedium?.copyWith(
      color: Colors.white,
      height: 1.35,
    );
    final busy =
        camera.capturing || camera.pickingGallery || camera.changingFlash;
    return PopScope(
      canPop: !busy,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
        ),
        child: Scaffold(
          backgroundColor: Colors.black,
          body: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth,
                  height = constraints.maxHeight;
              final landscape = width > height;
              final headerBottom = padding.top + 64;
              final footerHeight = 136.0 + padding.bottom;
              final availableWidth =
                  width - padding.horizontal - (landscape ? 160 : 48);
              final instruction = TextPainter(
                text: TextSpan(
                  text: 'Enquadre o prato inteiro\ne prefira uma boa luz.',
                  style: instructionStyle,
                ),
                textDirection: Directionality.of(context),
                textScaler: MediaQuery.textScalerOf(context),
              )..layout(maxWidth: math.max(1, availableWidth));
              final captionHeight = instruction.height + AppSpacing.md;
              instruction.dispose();
              final availableHeight =
                  height -
                  headerBottom -
                  (landscape ? padding.bottom + 16 : footerHeight) -
                  captionHeight -
                  24;
              final side = math.max(
                48.0,
                math.min(availableWidth, availableHeight),
              );
              final centerX =
                  padding.left +
                  (width - padding.horizontal - (landscape ? 144 : 0)) / 2;
              final top =
                  headerBottom + math.max(8.0, (availableHeight - side) / 2);
              final frame = Rect.fromLTWH(centerX - side / 2, top, side, side);
              return Stack(
                fit: StackFit.expand,
                children: [
                  if (camera.ready)
                    _LivePreview(controller: camera.controller!),
                  IgnorePointer(
                    child: CustomPaint(
                      key: const Key('meal.camera.viewfinder'),
                      painter: MealCameraViewfinder(frame: frame),
                    ),
                  ),
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: .20),
                            Colors.transparent,
                            Colors.transparent,
                            Colors.black.withValues(alpha: .55),
                          ],
                          stops: const [0, .22, .60, 1],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: padding.top + AppSpacing.sm,
                    left: padding.left + AppSpacing.md,
                    right: padding.right + AppSpacing.md,
                    child: Row(
                      children: [
                        _ChromeButton(
                          icon: Icons.arrow_back_rounded,
                          label: 'Voltar ao registro',
                          onPressed: busy ? null : () => Navigator.pop(context),
                        ),
                        Expanded(
                          child: Semantics(
                            namesRoute: true,
                            label: 'Fotografar refeição',
                            child: Image.asset(
                              AppImages.logoHorizontal(Brightness.dark),
                              height: 30,
                              semanticLabel: 'MoveMind',
                            ),
                          ),
                        ),
                        _ChromeButton(
                          icon: Icons.help_outline_rounded,
                          label: 'Dicas para fotografar',
                          onPressed: busy ? null : _help,
                        ),
                      ],
                    ),
                  ),
                  if (!camera.ready)
                    Positioned.fromRect(
                      rect: frame.deflate(AppSpacing.lg),
                      child: Center(
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (camera.initializing ||
                                  camera.pickingGallery) ...[
                                const CircularProgressIndicator(
                                  color: Colors.white,
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                Text(
                                  camera.pickingGallery
                                      ? 'Abrindo galeria…'
                                      : 'Abrindo câmera…',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: Colors.white,
                                  ),
                                ),
                              ] else ...[
                                const Icon(
                                  Icons.no_photography_outlined,
                                  color: Colors.white,
                                  size: 36,
                                ),
                                const SizedBox(height: AppSpacing.md),
                                Text(
                                  camera.error ?? 'Câmera pausada.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                TextButton(
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    backgroundColor: Colors.black54,
                                  ),
                                  onPressed: camera.retry,
                                  child: const Text('Tentar novamente'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    top: frame.bottom + AppSpacing.lg,
                    left: padding.left + AppSpacing.xl,
                    width: width - padding.horizontal - (landscape ? 160 : 48),
                    height: captionHeight,
                    child: Center(
                      child: Text(
                        'Enquadre o prato inteiro\ne prefira uma boa luz.',
                        textAlign: TextAlign.center,
                        style: instructionStyle,
                      ),
                    ),
                  ),
                  if (camera.ready && camera.error != null)
                    Positioned(
                      left: padding.left + AppSpacing.lg,
                      right: padding.right + (landscape ? 160 : AppSpacing.lg),
                      bottom: landscape ? padding.bottom + 4 : footerHeight + 8,
                      child: Semantics(
                        liveRegion: true,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.black87,
                            borderRadius: BorderRadius.circular(
                              AppRadii.control,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Text(
                              camera.error!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    left: landscape ? null : padding.left + AppSpacing.lg,
                    right: padding.right + AppSpacing.lg,
                    bottom: padding.bottom + AppSpacing.lg,
                    top: landscape ? headerBottom : null,
                    width: landscape ? 112 : null,
                    child: _CaptureControls(
                      camera: camera,
                      accent: accent,
                      vertical: landscape,
                      capture: _capture,
                      gallery: _gallery,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_camera?.setForeground(false) ?? Future.value());
    super.dispose();
  }
}

class _LivePreview extends StatelessWidget {
  const _LivePreview({required this.controller});
  final CameraController controller;
  @override
  Widget build(BuildContext context) {
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final size = controller.value.previewSize!;
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: landscape ? size.width : size.height,
          height: landscape ? size.height : size.width,
          child: Semantics(
            image: true,
            label: 'Prévia da câmera traseira',
            child: CameraPreview(controller),
          ),
        ),
      ),
    );
  }
}

class _ChromeButton extends StatelessWidget {
  const _ChromeButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
    style: IconButton.styleFrom(
      foregroundColor: Colors.white,
      backgroundColor: Colors.black38,
      disabledForegroundColor: Colors.white38,
      minimumSize: const Size.square(minimumTouchTarget),
    ),
    onPressed: onPressed,
    tooltip: label,
    icon: Icon(icon),
  );
}

class _CaptureControls extends StatelessWidget {
  const _CaptureControls({
    required this.camera,
    required this.accent,
    required this.vertical,
    required this.capture,
    required this.gallery,
  });
  final MealCameraStore camera;
  final Color accent;
  final bool vertical;
  final VoidCallback capture, gallery;
  @override
  Widget build(BuildContext context) {
    final busy =
        camera.capturing || camera.pickingGallery || camera.changingFlash;
    final controls = [
      _SideAction(
        icon: Icons.photo_library_outlined,
        label: 'Galeria',
        compact: vertical,
        tooltip: 'Escolher uma foto da galeria',
        onPressed: busy ? null : gallery,
      ),
      Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: SizedBox.square(
          dimension: vertical ? 88 : 104,
          child: IconButton.filled(
            key: const Key('meal.camera.capture'),
            tooltip: 'Fotografar refeição',
            style: IconButton.styleFrom(
              backgroundColor: accent,
              foregroundColor:
                  ThemeData.estimateBrightnessForColor(accent) ==
                      Brightness.dark
                  ? Colors.white
                  : Colors.black87,
              disabledBackgroundColor: Colors.white12,
              disabledForegroundColor: Colors.white38,
              side: const BorderSide(color: Colors.white70, width: 2),
            ),
            onPressed: camera.ready && !busy ? capture : null,
            icon: camera.capturing
                ? const SizedBox.square(
                    dimension: 32,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 3,
                    ),
                  )
                : const Icon(Icons.photo_camera_rounded, size: 42),
          ),
        ),
      ),
      _SideAction(
        icon: camera.flashEnabled
            ? Icons.flash_on_rounded
            : Icons.flash_off_rounded,
        label: 'Flash',
        compact: vertical,
        tooltip: camera.flashAvailable
            ? (camera.flashEnabled ? 'Desligar flash' : 'Ligar flash')
            : 'Flash indisponível',
        selected: camera.flashEnabled,
        onPressed: camera.ready && !busy && camera.flashAvailable
            ? camera.toggleFlash
            : null,
      ),
    ];
    return vertical
        ? Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: controls,
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Flexible(child: controls[0]),
              controls[1],
              Flexible(child: controls[2]),
            ],
          );
  }
}

class _SideAction extends StatelessWidget {
  const _SideAction({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onPressed,
    this.selected,
    this.compact = false,
  });
  final IconData icon;
  final String label, tooltip;
  final VoidCallback? onPressed;
  final bool? selected;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      toggled: selected,
      child: Tooltip(
        message: tooltip,
        child: TextButton(
          style: TextButton.styleFrom(
            foregroundColor: Colors.white,
            disabledForegroundColor: Colors.white38,
            minimumSize: const Size(64, 64),
            padding: EdgeInsets.all(compact ? AppSpacing.xs : AppSpacing.sm),
          ),
          onPressed: onPressed,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: compact ? 24 : 28),
              SizedBox(height: compact ? AppSpacing.xs : AppSpacing.sm),
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: onPressed == null ? Colors.white38 : Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
