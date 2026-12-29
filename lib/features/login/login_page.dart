import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import 'login_banner.dart';

class LoginPage extends StatefulWidget {
  const LoginPage(
      {super.key,
      required this.onGuest,
      required this.auth,
      required this.onLanguage,
      required this.tamil});

  final VoidCallback onGuest;
  final FirebaseAuth? auth;
  bool get firebaseEnabled => auth != null;
  final ValueChanged<bool> onLanguage;
  final bool tamil;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

enum _Step { login, signup, reset, phone, code }

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  final phone = TextEditingController();
  final code = TextEditingController();
  var step = _Step.login;
  bool hidden = true;
  bool busy = false;
  String? message;
  String? verificationId;
  int? resendToken;
  ConfirmationResult? webConfirmation;
  int attempt = 0;

  String tr(String en, String ta) => widget.tamil ? ta : en;
  bool get usesPassword => step == _Step.login || step == _Step.signup;
  bool get isPhone => step == _Step.phone || step == _Step.code;

  @override
  void dispose() {
    for (final field in [email, password, phone, code]) {
      field.dispose();
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(LoginPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.firebaseEnabled != widget.firebaseEnabled) {
      attempt++;
      busy = false;
      message = null;
      if (isPhone) step = _Step.phone;
      clearVerification();
    }
  }

  void clearVerification() {
    verificationId = null;
    webConfirmation = null;
    resendToken = null;
    code.clear();
  }

  void switchTo(_Step next) {
    FocusScope.of(context).unfocus();
    setState(() {
      attempt++;
      step = next;
      message = null;
      hidden = true;
      password.clear();
      clearVerification();
    });
  }

  String get number {
    final digits = phone.text.replaceAll(RegExp(r'[\s()-]'), '');
    if (RegExp(r'^\d{10}$').hasMatch(digits)) return '+91$digits';
    return digits;
  }

  String? validate() {
    if (step == _Step.phone) {
      return RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(number)
          ? null
          : 'invalid-phone-number';
    }
    if (step == _Step.code) {
      return code.text.length == 6 ? null : 'invalid-verification-code';
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.text.trim())) {
      return 'invalid-email';
    }
    if (usesPassword && password.text.isEmpty) return 'missing-password';
    if (step == _Step.signup && password.text.length < 6) {
      return 'short-password';
    }
    return null;
  }

  bool active(int id) => mounted && widget.firebaseEnabled && id == attempt;

  void finish(int id, [String? result]) {
    if (!active(id)) return;
    setState(() {
      attempt++;
      busy = false;
      message = result;
    });
  }

  Future<void> submit(
      {bool resend = false, PhoneAuthCredential? automatic}) async {
    if (!widget.firebaseEnabled || busy) return;
    FocusScope.of(context).unfocus();
    final error = resend || automatic != null ? null : validate();
    if (error != null) {
      setState(() => message = error);
      return;
    }
    final id = ++attempt;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      final auth = widget.auth!;
      final address = email.text.trim();
      if (automatic != null) {
        await auth.signInWithCredential(automatic);
      } else if (step == _Step.phone || resend) {
        await requestCode(auth, id);
        return; // Native verification completes through callbacks.
      } else if (step == _Step.code) {
        if (kIsWeb) {
          await webConfirmation!.confirm(code.text);
        } else {
          await auth.signInWithCredential(PhoneAuthProvider.credential(
              verificationId: verificationId!, smsCode: code.text));
        }
      } else if (step == _Step.reset) {
        await auth.sendPasswordResetEmail(email: address);
        finish(id, 'reset-sent');
        return;
      } else if (step == _Step.signup) {
        await auth.createUserWithEmailAndPassword(
            email: address, password: password.text);
      } else {
        await auth.signInWithEmailAndPassword(
            email: address, password: password.text);
      }
      finish(id);
    } on FirebaseAuthException catch (e) {
      finish(
          id,
          step == _Step.reset && e.code == 'user-not-found'
              ? 'reset-sent'
              : e.code);
    } catch (_) {
      finish(id, 'unavailable');
    }
  }

  Future<void> requestCode(FirebaseAuth auth, int id) async {
    void sent({String? verification, int? token, ConfirmationResult? web}) {
      if (!active(id)) return;
      setState(() {
        verificationId = verification;
        resendToken = token;
        webConfirmation = web;
        code.clear();
        busy = false;
        step = _Step.code;
      });
    }

    if (kIsWeb) {
      sent(web: await auth.signInWithPhoneNumber(number));
      return;
    }
    await auth.verifyPhoneNumber(
      phoneNumber: number,
      forceResendingToken: resendToken,
      codeSent: (verification, token) =>
          sent(verification: verification, token: token),
      verificationFailed: (error) => finish(id, error.code),
      verificationCompleted: (credential) {
        if (!active(id)) return;
        busy = false;
        submit(automatic: credential);
      },
      codeAutoRetrievalTimeout: (verification) {
        if (active(id) && busy) sent(verification: verification);
      },
    );
  }

  String get feedback => switch (message) {
        'invalid-email' => tr('Enter a valid email address.',
            'சரியான மின்னஞ்சல் முகவரியை உள்ளிடுங்கள்.'),
        'missing-password' =>
          tr('Enter your password.', 'கடவுச்சொல்லை உள்ளிடுங்கள்.'),
        'short-password' =>
          tr('Use at least 6 characters.', 'குறைந்தது 6 எழுத்துகள் தேவை.'),
        'weak-password' => tr('Choose a stronger password.',
            'வலுவான கடவுச்சொல்லைத் தேர்ந்தெடுங்கள்.'),
        'email-already-in-use' => tr(
            'This email is already registered. Try logging in.',
            'இந்த மின்னஞ்சல் ஏற்கெனவே பதிவாகியுள்ளது. உள்நுழையுங்கள்.'),
        'wrong-password' ||
        'user-not-found' ||
        'invalid-credential' when !isPhone =>
          tr('Check your email and password.',
              'மின்னஞ்சலையும் கடவுச்சொல்லையும் சரிபாருங்கள்.'),
        'invalid-phone-number' => tr(
            'Enter 10 digits or include the country code.',
            '10 இலக்க எண்ணை அல்லது நாட்டுக் குறியீட்டுடன் எண்ணை உள்ளிடுங்கள்.'),
        'invalid-verification-code' => tr(
            'Check the 6-digit code and try again.',
            '6 இலக்கக் குறியீட்டைச் சரிபார்த்து மீண்டும் முயலுங்கள்.'),
        'session-expired' || 'invalid-verification-id' => tr(
            'Code expired. Request a new one.',
            'குறியீடு காலாவதியானது. புதிய குறியீட்டைக் கோருங்கள்.'),
        'too-many-requests' || 'quota-exceeded' => tr(
            'Please wait before trying again.',
            'சிறிது நேரம் கழித்து மீண்டும் முயலுங்கள்.'),
        'network-request-failed' =>
          tr('Check your internet connection.', 'இணைய இணைப்பைச் சரிபாருங்கள்.'),
        'reset-sent' => tr(
            'If an account exists, check your email for a reset link.',
            'கணக்கு இருந்தால், கடவுச்சொல்லை மாற்றும் இணைப்பு மின்னஞ்சலில் வரும்.'),
        'operation-not-allowed' || 'app-not-authorized' => tr(
            'This sign-in method is not enabled.',
            'இந்த உள்நுழைவு முறை செயல்படுத்தப்படவில்லை.'),
        _ => tr(
            'Could not complete your request. Try again or continue as guest.',
            'மீண்டும் முயலுங்கள் அல்லது விருந்தினராகத் தொடருங்கள்.'),
      };

  @override
  Widget build(BuildContext context) {
    final (title, action) = switch (step) {
      _Step.login => (
          tr('Welcome Back', 'மீண்டும் வருக'),
          tr('Log In / உள்நுழைக', 'உள்நுழைக')
        ),
      _Step.signup => (
          tr('Create an account', 'கணக்கை உருவாக்குங்கள்'),
          tr('Sign Up', 'பதிவு செய்க')
        ),
      _Step.reset => (
          tr('Reset password', 'கடவுச்சொல் மாற்றம்'),
          tr('Send reset link', 'இணைப்பை அனுப்புக')
        ),
      _Step.phone => (
          tr('Mobile number', 'கைபேசி எண்'),
          tr('Send OTP', 'OTP அனுப்புக')
        ),
      _Step.code => (
          tr('Check your SMS', 'குறுஞ்செய்தியைப் பாருங்கள்'),
          tr('Verify OTP', 'OTP சரிபார்க்கவும்')
        ),
    };
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
          body: Center(
              child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(children: [
            const LoginBanner(),
            SafeArea(
                top: false,
                minimum: const EdgeInsets.all(22),
                child: panel(title, action)),
          ]),
        ),
      ))),
    );
  }

  Widget panel(String title, String action) {
    final enabled = widget.firebaseEnabled && !busy;
    final login = step == _Step.login;
    final success = message == 'reset-sent';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
            child: Text(title,
                style: TextStyle(
                    fontSize: widget.tamil ? 21 : 26,
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepTeal))),
        TextButton.icon(
            onPressed: () => widget.onLanguage(!widget.tamil),
            icon: const Icon(Icons.translate_rounded, size: 18),
            label: Text(tr('தமிழ்', 'English'))),
      ]),
      if (!widget.firebaseEnabled)
        Text(tr('Sign-in isn’t configured. You can continue as a guest.',
            'உள்நுழைவு அமைக்கப்படவில்லை. விருந்தினராகத் தொடரலாம்.')),
      const SizedBox(height: 14),
      if (isPhone) phoneField() else ...emailFields(),
      if (login)
        Align(
            alignment: Alignment.centerRight,
            child: TextButton(
                onPressed: enabled ? () => switchTo(_Step.reset) : null,
                child:
                    Text(tr('Forgot password?', 'கடவுச்சொல் மறந்துவிட்டதா?')))),
      if (message != null)
        Semantics(
            liveRegion: true,
            child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(feedback,
                    style: TextStyle(
                        color: success
                            ? AppColors.primary
                            : Theme.of(context).colorScheme.error)))),
      if (!login) const SizedBox(height: 16),
      FilledButton(
          style: FilledButton.styleFrom(
              minimumSize: const Size(0, 52),
              backgroundColor: AppColors.primaryContainer),
          onPressed: enabled ? submit : null,
          child: busy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : Text(action)),
      if (login) ...[
        const SizedBox(height: 12),
        if (const bool.fromEnvironment('ENABLE_PHONE_AUTH'))
          OutlinedButton.icon(
              onPressed: enabled ? () => switchTo(_Step.phone) : null,
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 50),
                  side: const BorderSide(color: AppColors.seaFoam)),
              icon: const Icon(Icons.phone_android_rounded, size: 20),
              label: Text(tr('Use phone OTP', 'கைபேசி OTP மூலம் உள்நுழைக'))),
        Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(tr('New to Kathiravan?', 'புதிய பயனரா?')),
              TextButton(
                  onPressed: enabled ? () => switchTo(_Step.signup) : null,
                  child: Text(tr('Sign Up', 'பதிவு செய்க'))),
            ]),
      ] else ...[
        if (step == _Step.code)
          Wrap(alignment: WrapAlignment.spaceBetween, children: [
            TextButton(
                onPressed: enabled ? () => switchTo(_Step.phone) : null,
                child: Text(tr('Change number', 'எண்ணை மாற்றுக'))),
            TextButton(
                onPressed: enabled ? () => submit(resend: true) : null,
                child: Text(tr('Resend OTP', 'OTP மீண்டும் அனுப்புக'))),
          ]),
        TextButton(
            onPressed: busy ? null : () => switchTo(_Step.login),
            child: Text(tr('Back to login', 'உள்நுழைவுக்குத் திரும்புக'))),
      ],
      const Divider(),
      TextButton.icon(
          onPressed: () {
            attempt++;
            FocusScope.of(context).unfocus();
            widget.onGuest();
          },
          icon: const Icon(Icons.person_outline_rounded),
          label: Text(tr('Continue as guest', 'விருந்தினராகத் தொடரவும்'))),
    ]);
  }

  List<Widget> emailFields() => [
        TextFormField(
            controller: email,
            readOnly: busy,
            decoration: InputDecoration(
                labelText: tr('Email address', 'மின்னஞ்சல் முகவரி'),
                prefixIcon: const Icon(Icons.mail_outline_rounded)),
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            autofillHints: const [AutofillHints.email],
            textInputAction:
                usesPassword ? TextInputAction.next : TextInputAction.done,
            onFieldSubmitted: usesPassword ? null : (_) => submit()),
        if (usesPassword) ...[
          const SizedBox(height: 16),
          TextFormField(
              controller: password,
              readOnly: busy,
              obscureText: hidden,
              autocorrect: false,
              enableSuggestions: false,
              autofillHints: [
                step == _Step.signup
                    ? AutofillHints.newPassword
                    : AutofillHints.password
              ],
              decoration: InputDecoration(
                  labelText: tr('Password', 'கடவுச்சொல்'),
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                      tooltip: hidden
                          ? tr('Show password', 'கடவுச்சொல்லைக் காட்டு')
                          : tr('Hide password', 'கடவுச்சொல்லை மறை'),
                      icon: Icon(
                          hidden
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 20),
                      onPressed: () => setState(() => hidden = !hidden))),
              onFieldSubmitted: (_) => submit()),
        ],
      ];

  Widget phoneField() {
    final otp = step == _Step.code;
    return TextFormField(
        key: ValueKey(step),
        controller: otp ? code : phone,
        readOnly: busy,
        keyboardType: otp ? TextInputType.number : TextInputType.phone,
        autofillHints: [
          otp ? AutofillHints.oneTimeCode : AutofillHints.telephoneNumber
        ],
        inputFormatters: otp
            ? [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6)
              ]
            : null,
        decoration: InputDecoration(
            labelText: otp
                ? tr('6-digit OTP', '6 இலக்க OTP')
                : tr('Phone number', 'கைபேசி எண்'),
            prefixIcon:
                Icon(otp ? Icons.sms_outlined : Icons.phone_android_rounded),
            helperMaxLines: 3,
            helperText: otp
                ? tr('Code sent to $number',
                    '$number எண்ணுக்கு OTP அனுப்பப்பட்டது')
                : tr(
                    'India: 10 digits. Elsewhere: include the country code (+).',
                    'இந்தியா: 10 இலக்கங்கள். பிற நாடுகள்: நாட்டுக் குறியீட்டுடன் (+).')),
        onFieldSubmitted: (_) => submit());
  }
}
