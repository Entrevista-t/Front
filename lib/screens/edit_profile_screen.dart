import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import '../services/api_service.dart';
import '../services/nav.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../widgets/app_toast.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  bool _loading = false;
  bool _saved = false;
  bool _hoverSave = false;
  bool _hoverCamera = false;
  String? _photoUrl;
  final bool _demo = ApiService.demo;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final profile = await ApiService.getUserProfile();
      _nameController.text = profile['nom'] as String? ?? '';
      _emailController.text = profile['email'] as String? ?? '';
      _photoUrl = profile['url_foto'] as String?;
    } catch (_) {
      // In the demo the stored values would be a real account's.
      if (!_demo) {
        final prefs = await SharedPreferences.getInstance();
        _nameController.text = prefs.getString('user_name') ?? '';
        _emailController.text = prefs.getString('user_email') ?? '';
        _photoUrl = prefs.getString('user_photo_url');
      }
    }
    setState(() {});
  }

  Future<void> _save() async {
    if (_nameController.text.trim().isEmpty) return;
    if (_demo) {
      showToast(context, 'Demo: els canvis no es desen');
      return context.goApp('/profile');
    }
    setState(() { _loading = true; });
    try {
      await ApiService.updateUserProfile(
        nom: _nameController.text.trim(),
        email: _emailController.text.trim(),
      );
      setState(() { _loading = false; _saved = true; });
      await Future.delayed(const Duration(milliseconds: 800));
      if (mounted) context.goApp('/profile');
    } catch (e) {
      setState(() { _loading = false; });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadPhoto() async {
    if (_demo) return showToast(context, 'La demo no puja fotos');
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      if (file.bytes == null) return;
      setState(() { _loading = true; });
      final data = await ApiService.uploadProfilePicture(
        file.bytes!.toList(),
        file.name,
      );
      setState(() {
        _photoUrl = data['url_foto'] as String?;
        _loading = false;
      });
    } catch (e) {
      setState(() { _loading = false; });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.goApp('/profile'),
        ),
        title: const Text('Editar perfil'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(kS24),
        child: Column(
          children: [
            const SizedBox(height: kS12),
            Stack(
              children: [
                CircleAvatar(
                  radius: 52,
                  backgroundColor: kAccent.withValues(alpha: 0.08),
                  backgroundImage: !_demo && _photoUrl != null
                      ? NetworkImage('${ApiService.baseUrl}$_photoUrl')
                      : null,
                  child: _demo || _photoUrl == null
                      ? const Icon(Icons.person, color: kAccent, size: 56)
                      : null,
                ),
                Positioned(
                  bottom: 0, right: 0,
                  child: GestureDetector(
                    onTap: _pickAndUploadPhoto,
                    child: MouseRegion(
                      onEnter: (_) => setState(() => _hoverCamera = true),
                      onExit: (_) => setState(() => _hoverCamera = false),
                      cursor: SystemMouseCursors.click,
                      child: AnimatedScale(
                        scale: _hoverCamera ? 1.15 : 1.0,
                        duration: kDurationFast,
                        curve: kCurveHover,
                        child: Container(
                          width: 32, height: 32,
                          decoration: BoxDecoration(
                            color: kAccent,
                            shape: BoxShape.circle,
                            border: Border.all(color: context.colors.bgBase, width: 2),
                          ),
                          child: const Icon(Icons.camera_alt_outlined, color: Colors.white, size: 16),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: kS32),
            _buildField(context, 'Nom', _nameController, Icons.person_outline),
            const SizedBox(height: kS16),
            _buildField(context, 'Correu electrònic', _emailController, Icons.email_outlined,
                keyboardType: TextInputType.emailAddress),
            const SizedBox(height: kS32),
            MouseRegion(
              onEnter: (_) => setState(() => _hoverSave = true),
              onExit: (_) => setState(() => _hoverSave = false),
              child: AnimatedContainer(
                duration: kDurationFast,
                curve: kCurveHover,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(kRadiusMd),
                  boxShadow: _hoverSave ? kShadowGlow : [],
                ),
                child: ElevatedButton.icon(
                  onPressed: _loading ? null : _save,
                  icon: _loading
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : Icon(_saved ? Icons.check_rounded : Icons.save_outlined, size: 18),
                  label: Text(_saved ? 'Guardat!' : 'Guardar canvis'),
                  style: _saved
                      ? ElevatedButton.styleFrom(backgroundColor: kScoreGood)
                      : null,
                ),
              ),
            ),
            const SizedBox(height: kS12),
            TextButton(
              onPressed: () => context.goApp('/profile'),
              child: const Text('Cancel·lar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildField(BuildContext context, String label, TextEditingController ctrl, IconData icon,
      {TextInputType? keyboardType}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: context.colors.textSecondary, fontWeight: FontWeight.w600,
        )),
        const SizedBox(height: kS8),
        TextFormField(
          controller: ctrl,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 20),
          ),
        ),
      ],
    );
  }
}
