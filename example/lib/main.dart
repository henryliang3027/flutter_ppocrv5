import 'dart:async';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_ppocrv5/flutter_ppocrv5.dart';

late List<CameraDescription> _cameras;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _cameras = await availableCameras();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PPOCRv5 Demo',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const OcrDemoPage(),
    );
  }
}

class OcrDemoPage extends StatefulWidget {
  const OcrDemoPage({super.key});

  @override
  State<OcrDemoPage> createState() => _OcrDemoPageState();
}

class _OcrDemoPageState extends State<OcrDemoPage> {
  final _ocr = FlutterPpocrv5();
  CameraController? _cameraController;

  bool _modelLoaded = false;
  bool _isDetecting = false;
  bool _isStreamMode = false;
  List<OcrResult> _results = [];
  String _statusText = 'Initializing...';

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    // Initialize camera
    if (_cameras.isEmpty) {
      setState(() => _statusText = 'No cameras found');
      return;
    }

    _cameraController = CameraController(
      _cameras[0],
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.nv21,
    );

    await _cameraController!.initialize();
    if (!mounted) return;

    // Load OCR model
    setState(() => _statusText = 'Loading model...');
    final ok = await _ocr.loadModel();
    setState(() {
      _modelLoaded = ok;
      _statusText = ok ? 'Model loaded. Ready.' : 'Failed to load model';
    });
  }

  Future<void> _takePictureAndDetect() async {
    if (!_modelLoaded || _isDetecting) return;

    setState(() {
      _isDetecting = true;
      _statusText = 'Taking picture...';
    });

    final file = await _cameraController!.takePicture();

    setState(() => _statusText = 'Detecting...');
    final results = await _ocr.detectFromFile(file.path);

    if (!mounted) return;
    setState(() {
      _results = results;
      _isDetecting = false;
      _statusText = 'Found ${results.length} text region(s)';
    });
  }

  void _toggleStreamMode() {
    if (_isStreamMode) {
      _cameraController!.stopImageStream();
      setState(() {
        _isStreamMode = false;
        _statusText = 'Stream stopped.';
      });
    } else {
      setState(() {
        _isStreamMode = true;
        _statusText = 'Streaming...';
      });
      _cameraController!.startImageStream(_onCameraImage);
    }
  }

  void _onCameraImage(CameraImage image) {
    if (_isDetecting || !_modelLoaded) return;
    _isDetecting = true;

    final Uint8List bytes = image.planes[0].bytes;
    final int width = image.width;
    final int height = image.height;
    final int rotation = _cameraController!.description.sensorOrientation;

    _ocr.detectFromImage(bytes, width, height, rotation: rotation).then((
      results,
    ) {
      if (!mounted) return;
      setState(() {
        _results = results;
        _statusText = 'Stream: ${results.length} text region(s)';
      });
      _isDetecting = false;
    });
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        appBar: AppBar(title: const Text('PPOCRv5 Demo')),
        body: Column(
          children: [
            // Camera preview
            Expanded(
              flex: 3,
              child:
                  _cameraController != null &&
                      _cameraController!.value.isInitialized
                  ? CameraPreview(_cameraController!)
                  : const Center(child: CircularProgressIndicator()),
            ),
            // Status bar
            Container(
              padding: const EdgeInsets.all(8),
              color: Colors.grey[200],
              width: double.infinity,
              child: Text(_statusText, style: const TextStyle(fontSize: 14)),
            ),
            // Results list
            Expanded(
              flex: 2,
              child: _results.isEmpty
                  ? const Center(child: Text('No results yet'))
                  : ListView.builder(
                      itemCount: _results.length,
                      itemBuilder: (context, index) {
                        final r = _results[index];
                        return ListTile(
                          title: Text(r.text),
                          subtitle: Text(
                            'conf: ${r.confidence.toStringAsFixed(2)} | '
                            'pos: (${r.x.toStringAsFixed(0)}, ${r.y.toStringAsFixed(0)}) '
                            'size: ${r.width.toStringAsFixed(0)}x${r.height.toStringAsFixed(0)}',
                          ),
                          dense: true,
                        );
                      },
                    ),
            ),
          ],
        ),
        bottomNavigationBar: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _modelLoaded && !_isStreamMode
                      ? _takePictureAndDetect
                      : null,
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Capture'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _modelLoaded ? _toggleStreamMode : null,
                  icon: Icon(_isStreamMode ? Icons.stop : Icons.videocam),
                  label: Text(_isStreamMode ? 'Stop' : 'Stream'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
