import 'package:flutter/material.dart';

import '../../constants/colors.dart';
import '../../services/routing_api_service.dart';

class ServerConfigScreen extends StatefulWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;

  const ServerConfigScreen({super.key, required this.scaffoldKey});

  @override
  State<ServerConfigScreen> createState() => _ServerConfigScreenState();
}

class _ServerConfigScreenState extends State<ServerConfigScreen> {
  final TextEditingController _urlController = TextEditingController();
  bool _checking = false;
  String? _statusMessage;
  bool _isSuccess = false;

  @override
  void initState() {
    super.initState();
    _loadUrl();
  }

  Future<void> _loadUrl() async {
    final url = await RoutingApiService.getBaseUrl();
    if (!mounted) return;
    _urlController.text = url;
  }

  Future<void> _saveAndTest() async {
    setState(() {
      _checking = true;
      _statusMessage = null;
    });
    await RoutingApiService.setBaseUrl(_urlController.text);
    try {
      final res = await RoutingApiService.checkHealth();
      if (!mounted) return;
      setState(() {
        _checking = false;
        _isSuccess = true;
        _statusMessage =
            'Conectado: ${res['nodes']} nodos, ${res['edges']} aristas';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _isSuccess = false;
        _statusMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Servidor Backend'),
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => widget.scaffoldKey.currentState?.openDrawer(),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'URL del API FastAPI (Local o Azure)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 6),
            const Text(
              'Usa http://10.0.2.2:8000 en emulador Android, '
              'http://127.0.0.1:8000 en iOS Simulator, o la URL HTTPS de Azure.',
              style: TextStyle(fontSize: 12.5, color: grey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _urlController,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                hintText: 'http://10.0.2.2:8000',
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _checking ? null : _saveAndTest,
                icon: _checking
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: white,
                        ),
                      )
                    : const Icon(Icons.cloud_done),
                label: const Text('Guardar y probar conexión (/health)'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            if (_statusMessage != null) ...[
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _isSuccess
                      ? successColor.withValues(alpha: 0.12)
                      : errorColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _isSuccess ? successColor : errorColor,
                  ),
                ),
                child: Text(
                  _statusMessage!,
                  style: TextStyle(
                    color: _isSuccess ? successColor : errorColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
