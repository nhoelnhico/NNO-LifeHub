import 'package:flutter/material.dart';

import '../ascii/ascii_art_catalog.dart';
import '../theme/matrix_theme.dart';
import 'crt_frame.dart';

/// Matrix terminal security gate supporting PIN keypad or Password unlock.
class MatrixLockScreen extends StatefulWidget {
  const MatrixLockScreen({
    super.key,
    required this.isPasswordMode,
    required this.onVerify,
    required this.onUnlocked,
  });

  final bool isPasswordMode;
  final bool Function(String secret) onVerify;
  final VoidCallback onUnlocked;

  @override
  State<MatrixLockScreen> createState() => _MatrixLockScreenState();
}

class _MatrixLockScreenState extends State<MatrixLockScreen> {
  final TextEditingController _passwordCtrl = TextEditingController();
  String _pin = '';
  String? _error;

  @override
  void dispose() {
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _pressDigit(String digit) {
    if (_pin.length >= 6) return;
    setState(() {
      _pin += digit;
      _error = null;
    });
  }

  void _backspace() {
    if (_pin.isEmpty) return;
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = null;
    });
  }

  void _submit() {
    final secret = widget.isPasswordMode ? _passwordCtrl.text : _pin;
    if (secret.isEmpty) {
      setState(() => _error = 'ACCESS CODE REQUIRED');
      return;
    }
    if (widget.onVerify(secret)) {
      widget.onUnlocked();
    } else {
      setState(() {
        _error = 'ACCESS DENIED // INVALID CODE';
        _pin = '';
        _passwordCtrl.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final mx = context.mx;
    return Scaffold(
      backgroundColor: mx.canvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: CrtFrame(
                title: 'SECURITY GATE // NNO-LIFEHUB',
                invertedHeader: true,
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        AsciiArtCatalog.compactLogo,
                        style: MatrixTypography.mono(
                          size: 16,
                          weight: FontWeight.w800,
                          color: mx.primaryBright,
                          glow: mx.isDark,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.isPasswordMode
                          ? '> ENTER VAULT PASSWORD_'
                          : '> ENTER 4-6 DIGIT PIN_',
                      style: MatrixTypography.mono(
                        size: 11.5,
                        color: mx.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (widget.isPasswordMode) ...<Widget>[
                      TextField(
                        controller: _passwordCtrl,
                        obscureText: true,
                        onSubmitted: (_) => _submit(),
                        style: MatrixTypography.mono(
                          size: 14,
                          color: mx.textPrimary,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'PASSWORD',
                          hintText: '••••••••',
                        ),
                      ),
                      const SizedBox(height: 12),
                      CrtButton(
                        label: 'UNLOCK VAULT',
                        icon: Icons.lock_open,
                        filled: true,
                        expanded: true,
                        onTap: _submit,
                      ),
                    ] else ...<Widget>[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: mx.canvas,
                          border: Border.all(color: mx.borderBright, width: 1.2),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _pin.isEmpty
                              ? '_ _ _ _'
                              : List<String>.filled(_pin.length, '*').join(' '),
                          style: MatrixTypography.mono(
                            size: 20,
                            weight: FontWeight.w800,
                            letterSpacing: 4,
                            color: mx.primaryBright,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      GridView.count(
                        shrinkWrap: true,
                        crossAxisCount: 3,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 1.7,
                        physics: const NeverScrollableScrollPhysics(),
                        children: <Widget>[
                          for (final d in <String>['1', '2', '3', '4', '5', '6', '7', '8', '9'])
                            CrtButton(label: d, onTap: () => _pressDigit(d)),
                          CrtButton(label: 'DEL', onTap: _backspace),
                          CrtButton(label: '0', onTap: () => _pressDigit('0')),
                          CrtButton(label: 'OK', filled: true, onTap: _submit),
                        ],
                      ),
                    ],
                    if (_error != null) ...<Widget>[
                      const SizedBox(height: 12),
                      Text(
                        '! $_error',
                        style: MatrixTypography.mono(
                          size: 11,
                          weight: FontWeight.w700,
                          color: mx.danger,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
