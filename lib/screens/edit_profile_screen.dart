import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';
import '../services/nav.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../theme/breakpoints.dart';
import '../widgets/account_menu.dart';
import '../widgets/app_button.dart';
import '../widgets/app_field.dart';
import '../widgets/app_icons.dart';
import '../widgets/app_shell.dart';
import '../widgets/app_toast.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/screen_title.dart';

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s.]+(?:\.[^@\s.]+)+$');
const _maxPhotoBytes = 5 * 1024 * 1024;
const _photoExtensions = {'jpg', 'jpeg', 'png', 'webp', 'gif'};
const _photoRefused = 'Tria una imatge JPEG, PNG, WebP o GIF de fins a 5 MB.';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  late final bool _demo;
  String _name = '';
  String? _photoUrl;
  String? _nameError;
  String? _emailError;
  bool _loadComplete = false;
  bool _saving = false;
  bool _choosingPhoto = false;
  bool _saveFailed = false;
  bool get _busy => _saving || _choosingPhoto;

  @override
  void initState() {
    super.initState();
    _demo = ApiService.demo;
    _load();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final phone = context.isPhone;
    return AppShell(
      title: 'Edita el perfil',
      leading: AppIconButton(AppIcons.back,
          label: 'Torna al perfil', onPressed: _toProfile),
      trailing: const [AccountMenu()],
      body: Container(
        width: 440,
        margin: EdgeInsets.only(top: context.isSide ? 0 : 22),
        decoration: c.cardShadow(),
        child: Container(
          decoration: BoxDecoration(
            color: c.glassBg,
            border: Border.all(color: c.glassBorder),
            borderRadius: BorderRadius.circular(kRadiusGlass),
          ),
          padding: phone
              ? const EdgeInsets.fromLTRB(kS20, kS20, kS20, kS8)
              : const EdgeInsets.fromLTRB(26, 26, 26, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ScreenTitle(
                'Edita el perfil',
                textAlign: TextAlign.start,
                style: Theme.of(context)
                    .textTheme
                    .headlineLarge!
                    .copyWith(fontSize: 26),
              ),
              const SizedBox(height: kS16),
              if (_loadComplete)
                _buildForm(context)
              else
                const Center(child: AppSpinner()),
            ],
          ),
        ),
      ),
    );
  }

  void _toProfile() => context.goApp('/profile');

  Future<void> _load() async {
    var name = '';
    var email = '';
    String? photo;
    try {
      final profile = await ApiService.getUserProfile();
      name = profile['nom'] as String? ?? '';
      email = profile['email'] as String? ?? '';
      photo = profile['url_foto'] as String?;
    } catch (_) {
      if (!_demo) {
        final prefs = await SharedPreferences.getInstance();
        name = prefs.getString('user_name') ?? '';
        email = prefs.getString('user_email') ?? '';
        photo = prefs.getString('user_photo_url');
      }
    }
    if (!mounted) return;
    _nameController.text = name;
    _emailController.text = email;
    setState(() {
      _name = name;
      _photoUrl = photo;
      _loadComplete = true;
    });
  }

  Widget _buildForm(BuildContext context) {
    final c = context.colors;
    return AutofillGroup(
      onDisposeAction: AutofillContextAction.cancel,
      child: DefaultTextStyle.merge(
        textAlign: TextAlign.start,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ProfileAvatar(name: _name, photoUrl: _photoUrl, demo: _demo),
                const SizedBox(width: kS16),
                Flexible(
                  child: AppButton(
                    'Canvia la foto',
                    kind: AppButtonKind.outline,
                    onPressed: _busy ? null : _pickAndUploadPhoto,
                  ),
                ),
              ],
            ),
            if (_saveFailed) ...[
              const SizedBox(height: kS16),
              _buildSaveAlert(context),
            ],
            const SizedBox(height: kS16),
            AppField(
              label: 'Nom',
              controller: _nameController,
              focusNode: _nameFocus,
              enabled: !_saving,
              error: _nameError,
              autofillHints: const [AutofillHints.name],
              textInputAction: TextInputAction.next,
              onChanged: (_) {
                if (_nameError != null) setState(() => _nameError = null);
              },
              onSubmitted: (_) => _emailFocus.requestFocus(),
            ),
            const SizedBox(height: kS16),
            AppField(
              label: 'Correu electrònic',
              controller: _emailController,
              focusNode: _emailFocus,
              enabled: !_saving,
              error: _emailError,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.email],
              helper: Text('Hi enviem els informes en PDF.',
                  style: appText(14, 500, color: c.textSecondary)),
              onChanged: (_) {
                if (_emailError != null) setState(() => _emailError = null);
              },
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 22),
            AppButton('Desa els canvis', onPressed: _busy ? null : _save),
            const SizedBox(height: kS4),
            AppButton('Cancel·la',
                kind: AppButtonKind.text, onPressed: _toProfile),
            const SizedBox(height: kS12),
          ],
        ),
      ),
    );
  }

  Widget _buildSaveAlert(BuildContext context) {
    final c = context.colors;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: kS12),
        decoration: BoxDecoration(
            color: c.lowBg, borderRadius: BorderRadius.circular(kRadiusMd)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIcon(AppIcons.warn, color: c.low),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'No s’han pogut desar els canvis. El que has escrit continua aquí: comprova la connexió i torna-ho a provar.',
                style: appText(15, 500, height: 1.4, color: c.low),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (_busy || !_loadComplete) return;
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    setState(() {
      _nameError = name.isEmpty
          ? 'Escriu el teu nom.'
          : name.runes.length < 2
              ? 'El nom ha de tenir com a mínim 2 caràcters.'
              : null;
      _emailError = _emailPattern.hasMatch(email)
          ? null
          : 'Escriu un correu com ara nom@exemple.cat.';
      _saveFailed = false;
    });
    if (_nameError != null || _emailError != null) {
      (_nameError != null ? _nameFocus : _emailFocus).requestFocus();
      return;
    }
    if (_demo) {
      showToast(context, 'Demo: els canvis no es desen');
      _toProfile();
      return;
    }

    setState(() => _saving = true);
    try {
      await ApiService.updateUserProfile(nom: name, email: email);
      if (!mounted) return;
      showToast(context, 'Canvis desats');
      _toProfile();
    } catch (_) {
      if (mounted) setState(() => _saveFailed = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickAndUploadPhoto() async {
    if (_busy || !_loadComplete) return;
    if (_demo) {
      showToast(context, 'La demo no puja fotos');
      return;
    }

    setState(() => _choosingPhoto = true);
    try {
      final choice = await FilePicker.platform.pickFiles(
          type: FileType.image, allowMultiple: false, withData: true);
      if (!mounted) return;
      final file = choice?.files.firstOrNull;
      if (file == null) return;
      final bytes = file.bytes;
      if (bytes == null ||
          bytes.isEmpty ||
          bytes.length > _maxPhotoBytes ||
          !_photoExtensions.contains(file.extension?.toLowerCase())) {
        showToast(context, _photoRefused);
        return;
      }
      final data = await ApiService.uploadProfilePicture(bytes, file.name);
      if (!mounted) return;
      final photo = data['url_foto'] as String?;
      if (photo != null) setState(() => _photoUrl = photo);
      showToast(context, 'S’ha canviat la foto');
    } catch (_) {
      if (mounted) showToast(context, 'No s’ha pogut pujar la foto. Torna-ho a provar.');
    } finally {
      if (mounted) setState(() => _choosingPhoto = false);
    }
  }
}
