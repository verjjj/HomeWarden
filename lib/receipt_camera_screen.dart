import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tesseract_ocr/flutter_tesseract_ocr.dart';
import 'package:image_picker/image_picker.dart';

import 'tess_data_refresh.dart';

/// Экран ИИ-камеры для чека. Возвращает распознанный текст через [Navigator.pop].
class ReceiptCameraScreen extends StatefulWidget {
  const ReceiptCameraScreen({super.key});

  @override
  State<ReceiptCameraScreen> createState() => _ReceiptCameraScreenState();
}

class _ReceiptCameraScreenState extends State<ReceiptCameraScreen> {
  File? _imageFile;
  String _recognizedText = '';
  bool _isProcessing = false;

  final ImagePicker _imagePicker = ImagePicker();

  Future<void> _pickImage(ImageSource source) async {
    try {
      final pickedFile = await _imagePicker.pickImage(source: source);
      if (pickedFile == null || !mounted) return;

      if (kIsWeb) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('На веб-версии распознавание чека пока не поддерживается.'),
          ),
        );
        return;
      }

      setState(() {
        _imageFile = File(pickedFile.path);
        _recognizedText = '';
        _isProcessing = true;
      });

      await _recognizeText(pickedFile);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка: $e')),
      );
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _recognizeText(XFile imageFile) async {
    try {
      await refreshTessDataCache();
      final text = await FlutterTesseractOcr.extractText(
        imageFile.path,
        language: 'rus+eng',
        args: const {
          'psm': '6',
          'preserve_interword_spaces': '1',
        },
      );

      if (!mounted) return;
      setState(() {
        _recognizedText = text.trim().isEmpty
            ? 'Текст не распознан. Попробуйте другое фото.'
            : text.trim();
        _isProcessing = false;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка распознавания: $e')),
      );
      setState(() => _isProcessing = false);
    }
  }

  void _applyToResources() {
    if (_recognizedText.isEmpty ||
        _recognizedText.startsWith('Текст не распознан')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сначала сделайте фото и дождитесь распознавания')),
      );
      return;
    }
    Navigator.pop(context, _recognizedText);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Фото чека'),
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
        actions: [
          TextButton(
            onPressed: _isProcessing ? null : _applyToResources,
            child: const Text(
              'В ресурсы',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 2,
            child: _imageFile == null
                ? Container(
                    color: Colors.grey[200],
                    width: double.infinity,
                    child: const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Нажмите кнопку камеры и сфотографируйте чек',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                  )
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.file(_imageFile!, fit: BoxFit.cover),
                      if (_isProcessing)
                        Container(
                          color: Colors.black54,
                          child: const Center(
                            child: CircularProgressIndicator(color: Colors.white),
                          ),
                        ),
                    ],
                  ),
          ),
          Expanded(
            flex: 1,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: Colors.grey[100],
              child: _isProcessing
                  ? const Center(child: CircularProgressIndicator())
                  : _recognizedText.isEmpty
                      ? const Center(
                          child: Text(
                            'Распознанный текст появится здесь',
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      : SingleChildScrollView(
                          child: Text(_recognizedText, style: const TextStyle(fontSize: 15)),
                        ),
            ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton.extended(
            heroTag: 'receipt_camera',
            onPressed: _isProcessing ? null : () => _pickImage(ImageSource.camera),
            backgroundColor: const Color(0xFF6366F1),
            icon: const Icon(Icons.camera_alt),
            label: const Text('Сделать фото'),
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'receipt_gallery',
            onPressed: _isProcessing ? null : () => _pickImage(ImageSource.gallery),
            tooltip: 'Галерея',
            child: const Icon(Icons.photo_library),
          ),
        ],
      ),
    );
  }
}
