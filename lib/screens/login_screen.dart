import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;

import '../main.dart' show kDevBypassLogin;
import '../services/api_service.dart';
import '../services/web_bridge.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import '../theme/breakpoints.dart';
import '../widgets/app_button.dart';
import '../widgets/app_field.dart';
import '../widgets/app_icons.dart';
import '../widgets/app_pressable.dart';
import '../widgets/app_shell.dart';
import '../widgets/screen_title.dart';

const _noConnection = 'No s’ha pogut connectar amb el servidor. Comprova la connexió i torna-ho a provar.';
const _wrongCredentials = 'El correu o la contrasenya no són correctes. Revisa’ls i torna-ho a provar.';
const _refused = 'No s’ha pogut crear el compte. Revisa les dades i torna-ho a provar.';
const _accountMade = 'S’ha creat el compte. Inicia sessió per continuar.';

/// What a new password needs.
const _criteria = [
  ('8 caràcters', r'.{8}'),
  ('Una majúscula', r'[A-Z]'),
  ('Una minúscula', r'[a-z]'),
  ('Un número', r'[0-9]'),
];

/// The addresses the browser's own e-mail field takes.
final _emailShape = RegExp(r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?"
    r'(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)*$');

/// Signing in and registering: one screen, the address says which.
class LoginScreen extends StatefulWidget {
  final bool initialSignUp;
  const LoginScreen({super.key, this.initialSignUp = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _consentFocus = FocusNode();

  var _agreed = false;
  var _obscure = true;
  var _sending = false;

  /// The fields are checked from the first try to send on.
  var _checked = false;

  /// What the last try to send ran into.
  String? _alert;

  /// The form is about to change to signing in, and keeps the address and the message.
  var _carryOver = false;
  var _switched = false;
  var _consentRing = false;

  bool get _signUp => widget.initialSignUp;

  @override
  void didUpdateWidget(LoginScreen old) {
    super.didUpdateWidget(old);
    if (old.initialSignUp == widget.initialSignUp) return;
    // Let go of the old form, so that the new title takes the focus.
    FocusManager.instance.primaryFocus?.unfocus();
    // The other form starts empty.
    _name.clear();
    _password.clear();
    if (!_carryOver) {
      _email.clear();
      _alert = null;
    }
    _carryOver = false;
    _agreed = false;
    _obscure = true;
    _checked = false;
    _switched = true;
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _consentFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final side = context.isSide;
    return AppShell(
      title: 'Accés',
      leading: AppIconButton(AppIcons.back, label: 'Torna a la portada', onPressed: () => context.go('/landing')),
      center: const SizedBox.shrink(),
      // Another form is another screen: it fades in like one.
      body: TweenAnimationBuilder<double>(
        key: ValueKey(_signUp),
        tween: Tween(begin: _switched ? 0 : 1, end: 1),
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 300),
        curve: Curves.ease,
        builder: (_, opacity, child) => Opacity(opacity: opacity, alwaysIncludeSemantics: true, child: child),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!side) _buildWordmark(context),
            Padding(
              padding: EdgeInsets.only(top: side ? 0 : 22),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: side ? 560 : 400),
                child: _buildCard(context),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: DefaultTextStyle.merge(
                style: appText(14, 600),
                child: AppLink('Entra a la demo sense compte', onPressed: () => context.go('/demo/home')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWordmark(BuildContext context) {
    final size = context.isPhone ? 32.0 : 34.0;
    return AppPressable(
      onPressed: () => context.go('/landing'),
      link: true,
      pressedScale: 1,
      radius: BorderRadius.circular(kRadiusMd),
      builder: (context, _) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: kTapTarget, minWidth: kTapTarget),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            'Entrevista’t',
            style: appText(size, 300,
                serif: true, height: 1.05, spacing: size * -.025, color: context.colors.textPrimary),
          ),
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context) {
    final c = context.colors;
    final phone = context.isPhone;
    final title = _signUp ? 'Crea un compte' : 'Inicia sessió';
    return DecoratedBox(
      decoration: c.cardShadow(),
      child: Container(
        width: double.infinity,
        padding: phone ? const EdgeInsets.fromLTRB(20, 20, 20, 8) : const EdgeInsets.fromLTRB(26, 26, 26, 14),
        decoration: BoxDecoration(
          color: c.glassBg,
          borderRadius: BorderRadius.circular(kRadiusGlass),
          border: Border.all(color: c.glassBorder),
        ),
        child: DefaultTextStyle.merge(
          textAlign: TextAlign.start,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: ScreenTitle(
                    title,
                    key: ValueKey(title),
                    style: appText(26, 400, serif: true, height: 1.15, spacing: 26 * -.015, color: c.textPrimary),
                  ),
                ),
                const SizedBox(height: kS4),
                Text(
                  _signUp ? 'Registra’t per començar a practicar.' : 'Et tornem a donar la benvinguda.',
                  style: appText(15, 500, height: 1.55, color: c.textSecondary),
                ),
                if (_alert != null) _buildAlert(context, _alert!),
                ..._buildFields(context),
                _buildSubmit(title),
                _buildSwitch(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAlert(BuildContext context, String message) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: kS16),
      child: Semantics(
        container: true,
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: kS12),
          decoration: BoxDecoration(color: c.lowBg, borderRadius: BorderRadius.circular(kRadiusMd)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(AppIcons.warn, color: c.low),
              const SizedBox(width: 10),
              Expanded(child: Text(message, style: appText(15, 500, height: 1.4, color: c.low))),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildFields(BuildContext context) {
    const gap = SizedBox(height: kS16);
    void recheck(String _) => setState(() {});
    void send(String _) => _submit();
    return [
      if (_signUp) ...[
        gap,
        AppField(
          label: 'Nom',
          controller: _name,
          focusNode: _nameFocus,
          error: _checked ? _nameError : null,
          enabled: !_sending,
          autofillHints: const [AutofillHints.name],
          onChanged: recheck,
          onSubmitted: send,
        ),
      ],
      gap,
      AppField(
        label: 'Correu electrònic',
        controller: _email,
        focusNode: _emailFocus,
        hint: 'nom@exemple.cat',
        error: _checked ? _emailError : null,
        enabled: !_sending,
        keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email],
        onChanged: recheck,
        onSubmitted: send,
      ),
      gap,
      AppField(
        label: 'Contrasenya',
        controller: _password,
        focusNode: _passwordFocus,
        obscureText: _obscure,
        error: _checked ? _passwordError : null,
        enabled: !_sending,
        autofillHints: [_signUp ? AutofillHints.newPassword : AutofillHints.password],
        onChanged: recheck,
        onSubmitted: send,
        suffix: AppIconButton(
          AppIcons.eye,
          label: 'Mostra la contrasenya',
          toggled: !_obscure,
          onPressed: _sending
              ? null
              : () {
                  setState(() => _obscure = !_obscure);
                  _passwordFocus.requestFocus();
                },
        ),
        helper: _signUp ? _buildCriteria(context) : null,
      ),
      if (_signUp) ..._buildConsent(context),
    ];
  }

  Widget _buildCriteria(BuildContext context) {
    final c = context.colors;
    return Column(
      children: [
        for (var row = 0; row < _criteria.length; row += 2)
          Row(
            children: [
              for (final (i, (name, pattern)) in _criteria.sublist(row, row + 2).indexed) ...[
                if (i > 0) const SizedBox(width: kS12),
                Expanded(child: _buildCriterion(c, name, RegExp(pattern).hasMatch(_password.text))),
              ],
            ],
          ),
      ],
    );
  }

  Widget _buildCriterion(AppColors c, String name, bool met) {
    final color = met ? c.good : c.textSecondary;
    return Semantics(
      container: true,
      label: '$name, ${met ? 'complert' : 'pendent'}',
      child: ExcludeSemantics(
        child: Row(
          children: [
            AppIcon(met ? AppIcons.check : AppIcons.dot, size: 18, color: color),
            const SizedBox(width: kS6),
            Flexible(child: Text(name, style: appText(14, 500, height: 1.55, color: color))),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildConsent(BuildContext context) {
    final c = context.colors;
    final missing = _checked && !_agreed;
    return [
      const SizedBox(height: kS8),
      // The words beside the box tick it too; screen readers have the box itself.
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: _sending ? null : () => setState(() => _agreed = !_agreed),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kTapTarget),
          child: Row(
            children: [
              _buildCheckbox(context),
              const SizedBox(width: kS12),
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: kS4,
                  children: [
                    ExcludeSemantics(
                      child: Text('Accepto la', style: appText(15, 500, color: c.textPrimary)),
                    ),
                    _buildPrivacyLink(context),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      if (missing)
        Semantics(
          liveRegion: true,
          child: Row(
            children: [
              AppIcon(AppIcons.warn, size: 18, color: c.low),
              const SizedBox(width: kS6),
              Expanded(child: Text('Per crear el compte cal acceptar la política.', style: appText(14, 500, color: c.low))),
            ],
          ),
        ),
    ];
  }

  /// 22 px: Material's box is 18 whatever the theme says, so it is scaled.
  Widget _buildCheckbox(BuildContext context) => Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (on) => setState(() => _consentRing = on && lastInputWasKey),
        child: CustomPaint(
          foregroundPainter:
              _consentRing ? FocusRing(context.colors.accent, BorderRadius.circular(kRadius4)) : null,
          child: SizedBox.square(
            dimension: 22,
            child: Transform.scale(
              scale: 22 / Checkbox.width,
              child: Checkbox(
                value: _agreed,
                focusNode: _consentFocus,
                semanticLabel: 'Accepto la política de privacitat',
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                overlayColor: const WidgetStatePropertyAll(Colors.transparent),
                onChanged: _sending ? null : (value) => setState(() => _agreed = value!),
              ),
            ),
          ),
        ),
      );

  /// A link inside a sentence, underlined as such.
  Widget _buildPrivacyLink(BuildContext context) => AppPressable(
        onPressed: () => context.go('/privacy'),
        link: true,
        pressedScale: 1,
        radius: BorderRadius.circular(kRadiusSm),
        builder: (context, _) {
          final accent = context.colors.accent;
          return ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kTapTarget),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                'política de privacitat',
                style: appText(15, 500, color: accent)
                    .copyWith(decoration: TextDecoration.underline, decorationColor: accent),
              ),
            ),
          );
        },
      );

  Widget _buildSubmit(String label) => Padding(
        padding: const EdgeInsets.only(top: 22),
        child: Stack(
          fit: StackFit.passthrough,
          alignment: Alignment.center,
          children: [
            AppButton(label, onPressed: _sending ? null : _submit),
            if (_sending)
              Positioned(
                left: kS20,
                child: Semantics(
                  container: true,
                  liveRegion: true,
                  label: 'S’està enviant…',
                  child: const SizedBox.square(dimension: 20, child: FittedBox(child: AppSpinner())),
                ),
              ),
          ],
        ),
      );

  Widget _buildSwitch(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: kS8),
        child: DefaultTextStyle.merge(
          style: appText(14, 500, color: context.colors.textSecondary),
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: kS4,
            children: [
              Text(_signUp ? 'Ja tens compte?' : 'No tens compte?'),
              AppLink(
                _signUp ? 'Inicia sessió' : 'Registra’t',
                onPressed: _sending ? null : () => context.go(_signUp ? '/login' : '/login?mode=register'),
              ),
            ],
          ),
        ),
      );

  String? get _nameError => _name.text.trim().isEmpty ? 'Escriu el teu nom.' : null;

  String? get _emailError =>
      _emailShape.hasMatch(_email.text.trim()) ? null : 'Escriu un correu com ara nom@exemple.cat.';

  String? get _passwordError {
    if (!_signUp) return _password.text.isEmpty ? 'Escriu la contrasenya.' : null;
    final met = _criteria.every((criterion) => RegExp(criterion.$2).hasMatch(_password.text));
    return met ? null : 'La contrasenya ha de complir els quatre criteris.';
  }

  Future<void> _submit() async {
    // Enter in a field and a second click both come here.
    if (_sending) return;
    if (kDevBypassLogin) {
      await ApiService.devBypassLogin(token: 'dev-bypass-token', name: 'John Doe', email: 'john@example.com');
      if (mounted) context.go('/home');
      return;
    }
    setState(() {
      _checked = true;
      _alert = null;
    });
    final wrong = [
      if (_signUp && _nameError != null) _nameFocus,
      if (_emailError != null) _emailFocus,
      if (_passwordError != null) _passwordFocus,
      if (_signUp && !_agreed) _consentFocus,
    ];
    if (wrong.isNotEmpty) {
      wrong.first.requestFocus();
      _reveal(wrong.first);
      return;
    }

    final signUp = _signUp;
    final from = FocusManager.instance.primaryFocus;
    setState(() => _sending = true);
    try {
      if (signUp) {
        await ApiService.register(_name.text.trim(), _email.text.trim(), _password.text);
      } else {
        await ApiService.login(_email.text.trim(), _password.text);
      }
      if (mounted) context.go('/home');
    } on http.ClientException {
      _fail(_noConnection, from);
    } catch (e) {
      // The text of an exception is never shown: it can be in English.
      if (!signUp) {
        _fail(_wrongCredentials, from);
      } else if ('$e'.contains('Compte creat')) {
        _fail(_accountMade, null);
        if (mounted) {
          _carryOver = true;
          context.go('/login');
        }
      } else {
        _fail(_refused, from);
      }
    }
  }

  /// Into the middle of the page when it is out of sight, as a browser does: its label and message show too.
  void _reveal(FocusNode node) => WidgetsBinding.instance.addPostFrameCallback((_) {
        final field = node.context;
        if (!mounted || field == null) return;
        final box = field.findRenderObject()! as RenderBox;
        final top = box.localToGlobal(Offset.zero).dy;
        // 90: the header and the label above the box.
        if (top < 90 || top + box.size.height > MediaQuery.sizeOf(context).height) {
          Scrollable.ensureVisible(field, alignment: .5);
        }
      });

  void _fail(String message, FocusNode? from) {
    if (!mounted) return;
    setState(() {
      _sending = false;
      _alert = message;
    });
    // A disabled field loses the focus. For the keyboard it goes back where it was.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && lastInputWasKey && from?.context != null) from!.requestFocus();
    });
  }
}
