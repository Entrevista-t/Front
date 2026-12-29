import 'dart:async';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show DeviceOrientation;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/interview_models.dart';
import '../services/api_service.dart';
import '../services/nav.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../theme/breakpoints.dart';
import '../theme/motion.dart';
import '../widgets/app_button.dart';
import '../widgets/app_icons.dart';
import '../widgets/app_pressable.dart';
import '../widgets/app_shell.dart';
import '../widgets/app_toast.dart';
import '../widgets/message_view.dart';
import '../widgets/onboarding_dialog.dart';
import '../widgets/screen_title.dart';

part 'interview_view.dart';

class InterviewScreen extends StatefulWidget {
  final String categoryId;
  final String? categoryName;

  const InterviewScreen({
    super.key,
    required this.categoryId,
    this.categoryName,
  });

  /// The demo stores nothing, so it remembers its tutorial for as long as the page lives.
  @visibleForTesting
  static bool demoTutorialSeen = false;

  @override
  State<InterviewScreen> createState() => _InterviewScreenState();
}

class _InterviewScreenState extends State<InterviewScreen> {
  static const _tutorialKey = 'interview_onboarding_shown';
  // Report IDs in DemoData, indexed by category.
  static const _demoReportByCategory = {'1': '3', '2': '8', '3': '1', '4': '6', '5': '9', '6': '10'};

  late final bool _demo = ApiService.demo;
  bool _demoBack = false;
  bool _onboardingOpen = false;
  Timer? _demoSending;
  CameraController? _camera;
  List<CameraDescription> _cameras = [];
  int _selectedCameraIndex = 0;
  Question? _question;
  String? _category;
  bool _recording = false;
  bool _loading = true;
  bool _switching = false;
  bool _starting = false;
  bool _uploading = false;
  bool _permissionsGranted = false;
  bool _questionFailed = false;
  String? _error;
  Duration _elapsed = Duration.zero;
  Timer? _timer;
  final _stopFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    if (_demo) {
      // The demo asks for neither camera nor microphone.
      _loadDemo();
    } else {
      _init();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _demoSending?.cancel();
    _stopFocus.dispose();
    unawaited(_camera?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      title: 'Entrevista',
      leading: _recording || _uploading || _starting
          ? null
          : AppIconButton(
              AppIcons.close,
              label: 'Surt de l’entrevista',
              onPressed: _goHome,
            ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_uploading) {
      return _InterviewStatus(
        title: 'S’està enviant la resposta',
        body: _demo
            ? 'És una simulació: no s’ha gravat ni es puja cap vídeo.'
            : 'No tanquis la pàgina fins que acabi la pujada.',
        sending: true,
      );
    }
    if (_loading) {
      if (_demo) return const AppSpinner();
      return const _InterviewStatus(
        title: 'Inicialitzant la càmera…',
        body: 'Si el navegador et demana permís per a la càmera i el micròfon, accepta’l.',
      );
    }
    if (_questionFailed) {
      return _buildError(
        'No s’ha pogut carregar la pregunta',
        'Comprova la connexió i torna-ho a provar.',
        _demo ? _loadDemo : _init,
      );
    }
    if (!_permissionsGranted && !_demo) {
      return _buildError(
        'Cal accés a la càmera i al micròfon',
        'Sense aquests permisos no es pot gravar la resposta. Activa’ls a la configuració del navegador o del dispositiu i torna-ho a provar.',
        _init,
        icon: AppIcons.camoff,
      );
    }
    if (_error case final error?) {
      return _buildError('No s’ha pogut començar la gravació', error, _init);
    }
    return _buildRecorder(_question!);
  }

  void _goHome() => context.goApp('/home');

  Widget _buildError(String title, String body, VoidCallback retry, {AppIcons icon = AppIcons.warn}) {
    return MessageView(
      icon: icon,
      title: title,
      body: body,
      alert: true,
      actions: [
        AppButton('Torna-ho a provar', onPressed: retry),
        AppButton('Torna a l’inici', kind: AppButtonKind.text, onPressed: _goHome),
      ],
    );
  }

  Widget _buildRecorder(Question question) {
    final side = context.isSide;
    final size = MediaQuery.sizeOf(context);
    final titleSize = side ? 26.0 : (size.width * .03).clamp(28.0, 42.0);
    final prompt = Column(
      children: [
        if (_category case final category?) ...[
          Semantics(
            label: 'Categoria: $category',
            excludeSemantics: true,
            child: Text(category, style: appText(14, 500, color: context.colors.textSecondary)),
          ),
          const SizedBox(height: kS6),
        ],
        ScreenTitle(
          question.text,
          style: appText(titleSize, 300, serif: true, height: 1.15, spacing: -.02 * titleSize),
        ),
        SizedBox(height: side ? 10 : 14),
        AppPressable(
          onPressed: _recording || _starting ? null : _openOnboarding,
          builder: (context, states) {
            final c = context.colors;
            final hover = states.contains(WidgetState.hovered);
            return AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 200),
              constraints: const BoxConstraints(minHeight: kTapTarget),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                color: c.mark.withValues(alpha: hover ? .15 : .08),
                borderRadius: BorderRadius.circular(kRadiusPill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(AppIcons.help, size: 18, color: c.accent),
                  const SizedBox(width: 10),
                  Flexible(child: Text('Com funciona?', style: appText(15, 600, color: c.accent))),
                ],
              ),
            );
          },
        ),
      ],
    );
    final frame = LayoutBuilder(
      builder: (context, limits) {
        final phone = context.isPhone;
        final aspect = context.isTiny ? 4 / 3 : (phone ? 1.0 : 16 / 9);
        final width = side
            ? limits.maxWidth
            : math.min(
                limits.maxWidth,
                phone
                    ? math.max(240.0, size.height - 446)
                    : ((size.height - 496) * 16 / 9).clamp(300.0, 560.0),
              );
        final height = side ? math.min(width / aspect, size.height - 200) : width / aspect;
        final lens = _camera?.description.lensDirection;
        return Center(
          child: _CameraFrame(
            width: width,
            height: height,
            camera: _camera,
            demo: _demo,
            recording: _recording,
            back: _demo ? _demoBack : lens == CameraLensDirection.back,
            showSwitch: _demo || _cameras.length > 1,
            onSwitch: _recording || _starting || _switching ? null : _switchCamera,
          ),
        );
      },
    );
    final progress = LayoutBuilder(
      builder: (context, limits) => SizedBox(
        width: math.min(side ? 200 : 320, limits.maxWidth * .8),
        child: _RecordingBar(recording: _recording, elapsed: _elapsed),
      ),
    );
    final controls = _RecordControls(
      recording: _recording,
      elapsed: _elapsed,
      onStart: _starting || _switching ? null : _startRecording,
      onStop: _stopAndSubmit,
      stopFocus: _stopFocus,
    );
    return Column(
      children: [
        if (side) ...[
          Row(
            children: [
              Expanded(flex: 5, child: prompt),
              const SizedBox(width: 28),
              Expanded(flex: 4, child: frame),
            ],
          ),
          const SizedBox(height: kS8),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 18,
            children: [controls, progress],
          ),
        ] else ...[
          prompt,
          const SizedBox(height: 18),
          frame,
          const SizedBox(height: kS16),
          progress,
          const SizedBox(height: kS4),
          controls,
        ],
      ],
    );
  }

  Future<void> _loadDemo() async {
    if (!await _loadPrompt() || !mounted) return;
    if (!_demoReportByCategory.containsKey(widget.categoryId)) {
      setState(() => _questionFailed = true);
      return;
    }
    await _openOnboarding(onlyFirst: true);
  }

  Future<void> _openOnboarding({bool onlyFirst = false}) async {
    if (_onboardingOpen || _recording || _starting) return;
    _onboardingOpen = true;
    try {
      final prefs = _demo ? null : await SharedPreferences.getInstance();
      if (!mounted || _recording || _starting || _uploading) return;
      final seen = prefs == null ? InterviewScreen.demoTutorialSeen : prefs.getBool(_tutorialKey) ?? false;
      if (onlyFirst && seen) return;
      if (prefs == null) {
        InterviewScreen.demoTutorialSeen = true;
      } else {
        unawaited(prefs.setBool(_tutorialKey, true));
      }
      await showOnboardingDialog(context);
    } finally {
      _onboardingOpen = false;
    }
  }

  Future<bool> _loadPrompt() async {
    setState(() {
      _loading = true;
      _questionFailed = false;
    });
    final category = widget.categoryName;
    final categoryFuture = category != null && category.isNotEmpty
        ? Future<String?>.value(category)
        : _findCategory();
    try {
      final results = await (
        ApiService.getRandomQuestion(widget.categoryId),
        categoryFuture,
      ).wait;
      if (!mounted) return false;
      if (results.$1.text.trim().isEmpty) throw StateError('Empty question');
      setState(() {
        _question = results.$1;
        _category = results.$2;
        if (_demo) _loading = false;
      });
      return true;
    } catch (_) {
      if (!mounted) return false;
      setState(() {
        _questionFailed = true;
        _loading = false;
      });
      return false;
    }
  }

  Future<String?> _findCategory() async {
    try {
      final categories = await ApiService.getCategories();
      for (final category in categories) {
        if (category.id == widget.categoryId) return category.name;
      }
    } catch (_) {
      // The question can still be answered if the category label is unavailable.
    }
    return null;
  }

  Future<void> _init() async {
    if (!await _loadPrompt() || !mounted) return;
    setState(() => _error = null);
    try {
      await _requestPermissions();
      if (!mounted) return;
      await _initCamera();
      if (!mounted) return;
      if (_camera != null) unawaited(_openOnboarding(onlyFirst: true));
    } catch (e) {
      if (mounted) setState(() => _error = 'Error inicialitzant: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _requestPermissions() async {
    try {
      final statuses = await [Permission.camera, Permission.microphone].request();
      if (!mounted) return;
      _permissionsGranted = statuses.values.every((s) => s.isGranted);
    } catch (_) {
      // Some web browsers prompt when getUserMedia is called.
      if (mounted) _permissionsGranted = true;
    }
  }

  Future<void> _initCamera() async {
    if (!_permissionsGranted) return;
    final cameras = await availableCameras();
    if (!mounted) return;
    _cameras = cameras;
    if (_cameras.isEmpty) {
      _error = 'No s’ha trobat cap càmera.';
      return;
    }
    final front = _cameras.indexWhere((c) => c.lensDirection == CameraLensDirection.front);
    _selectedCameraIndex = front < 0 ? 0 : front;
    await _initCameraController(_cameras[_selectedCameraIndex]);
  }

  Future<void> _initCameraController(CameraDescription description) async {
    final previous = _camera;
    _camera = null;
    await previous?.dispose();
    if (!mounted) return;
    final controller = CameraController(
      description,
      ResolutionPreset.medium,
      enableAudio: true,
    );
    try {
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      _camera = controller;
    } catch (_) {
      await controller.dispose();
      rethrow;
    }
  }

  Future<void> _switchCamera() async {
    if (_recording || _starting || _switching) return;
    if (_demo) {
      setState(() => _demoBack = !_demoBack);
      showToast(context, _demoBack ? 'Càmera del darrere' : 'Càmera frontal');
      return;
    }
    if (_cameras.length < 2) return;
    setState(() => _switching = true);
    final nextIndex = (_selectedCameraIndex + 1) % _cameras.length;
    final next = _cameras[nextIndex];
    try {
      await _initCameraController(next);
      if (!mounted) return;
      _selectedCameraIndex = nextIndex;
      showToast(context, next.lensDirection == CameraLensDirection.back ? 'Càmera del darrere' : 'Càmera frontal');
    } catch (e) {
      if (mounted) _error = 'Error canviant de càmera: $e';
    } finally {
      if (mounted) setState(() => _switching = false);
    }
  }

  Future<void> _startRecording() async {
    if (_recording || _starting || _switching || _onboardingOpen) return;
    if (_demo) {
      _beginClock();
      return;
    }
    final camera = _camera;
    if (camera == null || !camera.value.isInitialized) return;
    setState(() => _starting = true);
    try {
      await camera.startVideoRecording();
      if (!mounted) return;
      _beginClock();
    } catch (e) {
      if (mounted) _error = 'Error iniciant la gravació: $e';
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  void _beginClock() {
    setState(() {
      _recording = true;
      _elapsed = Duration.zero;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _elapsed = Duration(seconds: timer.tick));
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _recording) _stopFocus.requestFocus();
    });
  }

  Future<void> _stopAndSubmit() async {
    if (!_recording) return;
    if (_demo) {
      _timer?.cancel();
      setState(() {
        _recording = false;
        _uploading = true;
      });
      _demoSending = Timer(const Duration(milliseconds: 3200), () {
        if (mounted) context.goApp('/report-sent/${_demoReportByCategory[widget.categoryId]!}');
      });
      return;
    }
    final camera = _camera;
    final question = _question;
    if (camera == null || question == null) {
      setState(() => _error = 'No s’ha pogut enviar: càmera o pregunta no disponible.');
      return;
    }
    _timer?.cancel();
    setState(() {
      _recording = false;
      _uploading = true;
    });
    try {
      final file = await camera.stopVideoRecording();
      if (!mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      // Web cameras typically record WebM; ensure filename has a valid extension.
      var name = file.name;
      if (!RegExp(r'\.(mp4|webm|avi|mov|mkv|m4v|wmv)$', caseSensitive: false).hasMatch(name)) {
        name = 'recording.webm';
      }
      final interviewId = await ApiService.submitInterview(
        questionId: question.id,
        questionText: question.text,
        videoBytes: bytes,
        fileName: name,
      );
      if (mounted) context.goApp('/report-sent/$interviewId');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _error = 'Error en enviar la gravació: $e';
      });
    }
  }
}
