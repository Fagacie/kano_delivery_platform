import 'package:flutter/material.dart';
import 'package:api_client/api_client.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Customer API Test',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const TestScreen(),
    );
  }
}

class TestScreen extends StatefulWidget {
  const TestScreen({super.key});

  @override
  State<TestScreen> createState() => _TestScreenState();
}

class _TestScreenState extends State<TestScreen> {
  final ApiClient _apiClient = ApiClient();
  String _status = 'Ready';

  Future<void> _checkHealth() async {
    setState(() => _status = 'Checking health...');
    final isHealthy = await _apiClient.checkHealth();
    setState(() {
      _status = isHealthy ? 'Backend is Healthy!' : 'Backend is unreachable';
    });
  }

  Future<void> _testAuth() async {
    setState(() => _status = 'Testing login...');
    try {
      final response = await _apiClient.auth.login(
        phone: '+2348000000000',
        password: 'wrongpassword',
      );
      setState(() => _status = 'Login success (unexpected): $response');
    } catch (e) {
      // We expect a failure because the user doesn't exist or wrong password,
      // but we just want to see if the API actually responds with a 401 or 400.
      setState(() => _status = 'Login failed (as expected): $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('API Test Harness')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Status:\n$_status',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: _checkHealth,
                child: const Text('Check Backend Health'),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _testAuth,
                child: const Text('Test Authentication API'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
