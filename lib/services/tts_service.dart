import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';
import '/secrets.dart';
import 'package:flutter/foundation.dart';

class TTSService {
  static final TTSService _instance = TTSService._internal();
  factory TTSService() => _instance;
  TTSService._internal();

  AudioPlayer? _player;
  bool _isSpeaking = false;

  static const String _apiKey = Secrets.googleTtsApiKey;

  //   CONFIGURACIÓN PARA ESPAÑOL (MÉXICO) Y VOZ ARCHENAR
  static const String _languageCode = 'es-US';
  
  // Nombre identificador según el catálogo de voces de Google
  static const String _voz = 'es-US-Chirp3-HD-Zephyr'; 

  Future<bool> speak(String texto) async {
    try {
      final textoLimpio = _limpiarTexto(texto);
      if (textoLimpio.isEmpty) return false;

      //   Si ya está hablando, detener y esperar
      if (_isSpeaking) {
        await stop();
        await Future.delayed(const Duration(milliseconds: 300));
      }

      //   Crear un nuevo AudioPlayer cada vez
      _player = AudioPlayer();    
      _isSpeaking = true;
      debugPrint('🔊 Enviando texto a Google TTS (es-MX / Archenar): $textoLimpio');

      final response = await http.post(
        Uri.parse('https://texttospeech.googleapis.com/v1/text:synthesize?key=$_apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'input': {'text': textoLimpio},
          'voice': {
            'languageCode': _languageCode,
            'name': _voz,
          },
          'audioConfig': {
            'audioEncoding': 'MP3',
            'speakingRate': 0.90, // Ajuste sutil para mejor pronunciación
            'pitch': 0.0,
          },
        }),
      );

      if (response.statusCode != 200) {
        debugPrint('❌ Status Code: ${response.statusCode}');
        debugPrint('❌ Error completo: ${response.body}');
        _isSpeaking = false;
        _player?.dispose();
        _player = null;
        return false;
      }

      final data = jsonDecode(response.body);
      final audioBytes = base64Decode(data['audioContent']);

      //   Reproducir el audio
      await _player!.play(BytesSource(audioBytes));

      //   Escuchar cuando termine
      _player!.onPlayerStateChanged.listen((state) {
        if (state == PlayerState.stopped || state == PlayerState.completed) {
          _isSpeaking = false;
          debugPrint('🔊 TTS finalizado: $state');
          _player?.dispose();
          _player = null;
        }
      });

      return true;
    } catch (e) {
      debugPrint('❌ Error en TTS: $e');
      _isSpeaking = false;
      _player?.dispose();
      _player = null;
      return false;
    }
  }

  Future<void> stop() async {
    try {
      if (_player != null) {
        await _player!.stop();
        await _player!.dispose();
        _player = null;
      }
    } catch (e) {
      debugPrint('❌ Error al detener: $e');
    }
    _isSpeaking = false;
  }

  bool get isSpeaking => _isSpeaking;

  String _limpiarTexto(String texto) {
    final regex = RegExp(
      r'[^A-Za-zÁÉÍÓÚáéíóúÑñÜü\s.,;:!?¡¿0-9]',
      unicode: true,
    );
    String limpio = texto.replaceAll(regex, '');
    limpio = limpio.replaceAll(RegExp(r'\n+'), '. ');
    limpio = limpio.replaceAll(RegExp(r'\s+'), ' ');
    return limpio.trim();
  }

  void dispose() {
    stop();
  }
}