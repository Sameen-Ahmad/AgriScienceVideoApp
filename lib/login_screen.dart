import 'package:flutter/material.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _userIdController = TextEditingController();
  final TextEditingController _pinController = TextEditingController();

  bool _isButtonEnabled = false;

  void _validateFields() {
    setState(() {
      _isButtonEnabled =
          _userIdController.text.trim().isNotEmpty && _pinController.text.trim().isNotEmpty;
    });
  }

  @override
  void initState() {
    super.initState();
    _userIdController.addListener(_validateFields);
    _pinController.addListener(_validateFields);
  }

  @override
  void dispose() {
    _userIdController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  void _handleLogin() {
    final userId = _userIdController.text.trim();
    final pin = _pinController.text.trim();

    if (userId == 'sameer' && pin == '1234') {
      Navigator.pushReplacementNamed(
        context,
        '/home',
        arguments: userId,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid User ID or PIN'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8F4), // Leaf White
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const Icon(Icons.eco, size: 80, color: Color(0xFF668441)),
                const SizedBox(height: 8),
                const Text(
                  'AgriScience',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF668441),
                  ),
                ),
                const SizedBox(height: 40),

                // User ID Field
                TextField(
                  controller: _userIdController,
                  decoration: InputDecoration(
                    hintText: 'User ID',
                    filled: true,
                    fillColor: Colors.white,
                    hintStyle: const TextStyle(color: Color(0xFF8B5C38)),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFC8A76F)),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // PIN Field
                TextField(
                  controller: _pinController,
                  obscureText: true,
                  decoration: InputDecoration(
                    hintText: 'PIN',
                    filled: true,
                    fillColor: Colors.white,
                    hintStyle: const TextStyle(color: Color(0xFF8B5C38)),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFC8A76F)),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Login Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isButtonEnabled ? _handleLogin : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF668441),
                      disabledBackgroundColor: const Color(0xFFC8A76F),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'LOGIN',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Forgot PIN
                TextButton(
                  onPressed: () {
                    // Forgot PIN logic
                  },
                  child: const Text(
                    'Forgot PIN?',
                    style: TextStyle(
                      color: Color(0xFF3E5620),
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
