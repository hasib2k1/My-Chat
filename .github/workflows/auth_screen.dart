import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  final _otp = TextEditingController();
  final _name = TextEditingController();
  final _auth = AuthService();
  bool _register = false, _phoneMode = false, _busy = false, _obscure = true;
  String? _verificationId;
  String? _notice;

  @override
  void dispose() {
    _email.dispose(); _password.dispose(); _phone.dispose();
    _otp.dispose(); _name.dispose();
    super.dispose();
  }

  Future<void> _emailSubmit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _busy = true; _notice = null; });
    try {
      final result = _register
          ? await _auth.registerEmail(_email.text, _password.text)
          : await _auth.signInEmail(_email.text, _password.text);
      if (_register) await result.user?.updateDisplayName(_name.text.trim());
      await ProfileService().ensureProfile(displayName: _name.text);
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? e.code);
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _requestOtp() async {
    if (_phone.text.trim().isEmpty) { _showError('Enter phone number with country code, e.g. +8801XXXXXXXXX'); return; }
    setState(() { _busy = true; _notice = null; });
    await _auth.verifyPhone(
      phoneNumber: _phone.text,
      onCodeSent: (id, token) {
        if (!mounted) return;
        setState(() { _verificationId = id; _notice = 'OTP sent. Enter the code received by SMS.'; });
      },
      onAutoVerified: (credential) async {
        try {
          await FirebaseAuth.instance.signInWithCredential(credential);
          await ProfileService().ensureProfile();
        } catch (e) { _showError(e.toString()); }
      },
      onFailed: (error) => _showError(error.message ?? error.code),
    );
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _confirmOtp() async {
    if (_verificationId == null || _otp.text.trim().length < 6) {
      _showError('Enter the 6-digit verification code.');
      return;
    }
    setState(() => _busy = true);
    try {
      await _auth.signInPhoneWithCode(verificationId: _verificationId!, smsCode: _otp.text);
      await ProfileService().ensureProfile();
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? e.code);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 430),
          child: Form(key: _formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Icon(Icons.forum_rounded, size: 66, color: Color(0xFF1769E0)),
            const SizedBox(height: 10),
            Text('My Chat', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Connect • Communicate • Share', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 28),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Email')),
                ButtonSegment(value: true, label: Text('Phone OTP')),
              ],
              selected: {_phoneMode},
              onSelectionChanged: (s) => setState(() => _phoneMode = s.first),
            ),
            const SizedBox(height: 18),
            if (!_phoneMode) ...[
              if (_register) TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Display name', border: OutlineInputBorder()), validator: (v) => _register && (v == null || v.trim().length < 2) ? 'Enter your name' : null),
              if (_register) const SizedBox(height: 12),
              TextFormField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email address', prefixIcon: Icon(Icons.email_outlined), border: OutlineInputBorder()), validator: (v) => v == null || !v.contains('@') ? 'Enter a valid email' : null),
              const SizedBox(height: 12),
              TextFormField(controller: _password, obscureText: _obscure, decoration: InputDecoration(labelText: 'Password (8+ characters)', prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(onPressed: () => setState(() => _obscure = !_obscure), icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off)), border: const OutlineInputBorder()), validator: (v) => v == null || v.length < 8 ? 'Use at least 8 characters' : null),
              const SizedBox(height: 16),
              FilledButton(onPressed: _busy ? null : _emailSubmit, child: Text(_busy ? 'Please wait…' : (_register ? 'Create account' : 'Sign in'))),
              TextButton(onPressed: () => setState(() => _register = !_register), child: Text(_register ? 'Already registered? Sign in' : 'New to My Chat? Create account')),
              if (!_register) TextButton(onPressed: () => _auth.sendPasswordReset(_email.text).then((_) { if (mounted) setState(() => _notice = 'Password reset email sent if the account exists.'); }).catchError((e) => _showError(e.toString())), child: const Text('Forgot password?')),
            ] else ...[
              TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone number with country code', hintText: '+8801XXXXXXXXX', prefixIcon: Icon(Icons.phone_android), border: OutlineInputBorder())),
              const SizedBox(height: 12),
              if (_verificationId != null) TextField(controller: _otp, keyboardType: TextInputType.number, maxLength: 6, decoration: const InputDecoration(labelText: '6-digit OTP', prefixIcon: Icon(Icons.password), border: OutlineInputBorder())),
              const SizedBox(height: 12),
              FilledButton(onPressed: _busy ? null : (_verificationId == null ? _requestOtp : _confirmOtp), child: Text(_busy ? 'Please wait…' : (_verificationId == null ? 'Send OTP' : 'Verify & sign in'))),
            ],
            if (_notice != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_notice!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.green))),
            const SizedBox(height: 12),
            const Text('Phone OTP availability depends on Firebase phone-auth setup, app verification, and regional SMS support.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.grey)),
          ])),
        ),
      ))),
    );
  }
}
