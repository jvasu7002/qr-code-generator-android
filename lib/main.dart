import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

void main() => runApp(const QrGeneratorApp());

class QrGeneratorApp extends StatelessWidget {
  const QrGeneratorApp({super.key});

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xFF1769E0);
    return MaterialApp(
      title: 'QR Code Generator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: blue, brightness: Brightness.light),
        scaffoldBackgroundColor: const Color(0xFFF4F7FC),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF4F7FC),
          foregroundColor: Color(0xFF17243A),
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF7F9FC),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFE3EAF4))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: blue, width: 1.5)),
        ),
      ),
      home: const QrGeneratorPage(),
    );
  }
}

class QrGeneratorPage extends StatefulWidget {
  const QrGeneratorPage({super.key});

  @override
  State<QrGeneratorPage> createState() => _QrGeneratorPageState();
}

class _QrGeneratorPageState extends State<QrGeneratorPage> {
  final _controller = TextEditingController();
  String? _qrData;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _generate() {
    final value = _controller.text.trim();
    if (value.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Enter some text or a URL first.')));
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _qrData = value);
  }

  
Future<Uint8List> _qrImage(String value) async {
  const double size = 1024;
  const double margin = size * 0.15;
  const double qrSize = size - (margin * 2);

  final painter = QrPainter(
    data: value,
    version: QrVersions.auto,
    errorCorrectionLevel: QrErrorCorrectLevel.Q,
    gapless: true,
    eyeStyle: const QrEyeStyle(
      eyeShape: QrEyeShape.square,
      color: Color(0xFF000000),
    ),
    dataModuleStyle: const QrDataModuleStyle(
      dataModuleShape: QrDataModuleShape.square,
      color: Color(0xFF000000),
    ),
  );

  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);

  // Pure white background
  canvas.drawColor(Colors.white, ui.BlendMode.src);

  // Reserve white space around the QR code
  canvas.translate(margin, margin);
  painter.paint(canvas, const ui.Size(qrSize, qrSize));

  final picture = recorder.endRecording();
  final image = await picture.toImage(
    size.toInt(),
    size.toInt(),
  );

  try {
    final data = await image.toByteData(
      format: ui.ImageByteFormat.png,
    );

    if (data == null) {
      throw StateError('Could not render QR code.');
    }

    return data.buffer.asUint8List();
  } finally {
    image.dispose();
    picture.dispose();
  }
}


  
Future<void> _save() async {
  final value = _qrData;
  if (value == null || _busy) return;

  setState(() => _busy = true);

  try {
    final bytes = await _qrImage(value);

    final hasAccess = await Gal.hasAccess(toAlbum: false) ||
        await Gal.requestAccess(toAlbum: false);

    if (!hasAccess) {
      _message('Gallery permission denied. Please allow access.');
      return;
    }

    await Gal.putImageBytes(
      bytes,
      name: 'qr-code-${DateTime.now().millisecondsSinceEpoch}',
    );

    _message('QR code saved successfully!');
  } catch (e, stackTrace) {
    debugPrint('QR SAVE ERROR: $e');
    debugPrint('STACK TRACE: $stackTrace');

    _message('Save failed: $e');
  } finally {
    if (mounted) {
      setState(() => _busy = false);
    }
  }
}


 
Future<void> _share() async {
  final value = _qrData;

  if (value == null || _busy) return;

  setState(() => _busy = true);

  try {
    final bytes = await _qrImage(value);

    await Share.shareXFiles(
      [
        XFile.fromData(
          bytes,
          mimeType: 'image/png',
          name: 'qr-code.png',
        ),
      ],
      text: 'My QR Code',
      subject: 'QR Code',
    );
  } catch (e) {
    _message('Could not share the QR code. Please try again.');
  } finally {
    if (mounted) {
      setState(() => _busy = false);
    }
  }
}


  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final qrData = _qrData;
    return Scaffold(
      appBar: AppBar(
        title: const Text('QR Code Generator', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          if (_controller.text.isNotEmpty)
            IconButton(
              tooltip: 'Clear input',
              onPressed: () => setState(() {
                _controller.clear();
                _qrData = null;
              }),
              icon: const Icon(Icons.close_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            const Text('Make it scannable.', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Color(0xFF17243A))),
            const SizedBox(height: 6),
            Text('Turn any text or link into a QR code.', style: TextStyle(fontSize: 15, color: Colors.blueGrey.shade600)),
            const SizedBox(height: 24),
            _CardSection(
              title: 'Your content',
              subtitle: 'Paste a link or type any message',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _controller,
                    minLines: 3,
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      hintText: 'https://example.com or your text…',
                      alignLabelWithHint: true,
                      contentPadding: EdgeInsets.all(16),
                    ),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _generate(),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _busy ? null : _generate,
                    icon: const Icon(Icons.qr_code_2_rounded),
                    label: const Text('Generate QR code'),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  ),
                ],
              ),
            ),
            if (qrData != null) ...[
              const SizedBox(height: 20),
              _CardSection(
                title: 'Your QR code',
                subtitle: 'Ready to scan, save, or share',
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFE7EDF5))),
                      child: QrImageView(
  key: ValueKey(qrData),
  data: qrData,
  version: QrVersions.auto,
  errorCorrectionLevel: QrErrorCorrectLevel.Q,
  size: 220,
  gapless: true,
  backgroundColor: Colors.white,
  eyeStyle: const QrEyeStyle(
    eyeShape: QrEyeShape.square,
    color: Colors.black,
  ),
  dataModuleStyle: const QrDataModuleStyle(
    dataModuleShape: QrDataModuleShape.square,
    color: Colors.black,
  ),
),
                    ),
                    const SizedBox(height: 12),
                    Text(qrData, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 13)),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _busy ? null : _save,
                            icon: const Icon(Icons.download_rounded),
                            label: const Text('Save'),
                            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: _busy ? null : _share,
                            icon: const Icon(Icons.share_rounded),
                            label: const Text('Share'),
                            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                          ),
                        ),
                      ],
                    ),
                    if (_busy) ...[
                      const SizedBox(height: 14),
                      const LinearProgressIndicator(),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CardSection extends StatelessWidget {
  const _CardSection({required this.title, required this.subtitle, required this.child});

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: Color(0xFFE9EEF5))),
        child: Padding(
          padding: const EdgeInsets.all(34),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Padding(padding: const EdgeInsets.only(bottom: 16), child: Text(subtitle, style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 13))),
              child,
            ],
          ),
        ),
      );
}
