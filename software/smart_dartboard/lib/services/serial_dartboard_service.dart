import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_libserialport/flutter_libserialport.dart';
import 'dartboard_service.dart';

class SerialDartboardService implements DartboardService {
  final _controller = StreamController<String>.broadcast();
  SerialPort? _port;
  SerialPortReader? _reader;
  String _buffer = "";

  @override
  Stream<String> get incomingData => _controller.stream;

/// Ne conserve que les vrais ports série USB (STM32, FTDI, CH340, CP210x, etc.)
static List<String> getAvailablePorts() {
    try {
      return SerialPort.availablePorts.where((port) {
        final p = port.toLowerCase();
        // Exclusion des périphériques Bluetooth et ports virtuels macOS
        if (p.contains('bluetooth') ||
            p.contains('casque') ||
            p.contains('airpods') ||
            p.contains('debug-console')) {
          return false;
        }
        // Priorité aux interfaces USB standard
        return p.contains('usb') || p.contains('tty.') || p.contains('cu.');
      }).toList();
    } catch (e) {
      return [];
    }
  }
  /// Démarre l'écoute sur un port donné (ex: "/dev/tty.usbmodem...")
  bool connect(String portName, {int baudRate = 115200}) {
    disconnect();

    try {
      _port = SerialPort(portName);

      if (!_port!.openReadWrite()) {
        print("Impossible d'ouvrir le port $portName : ${SerialPort.lastError}");
        return false;
      }

      final config = _port!.config;
      config.baudRate = baudRate;
      config.bits = 8;
      config.stopBits = 1;
      config.parity = SerialPortParity.none;
      _port!.config = config;

      _reader = SerialPortReader(_port!);
      _reader!.stream.listen(
        _handleRawBytes,
        onError: (err) => print("Erreur série : $err"),
      );

      print("Connecté au STM32 sur $portName à $baudRate bauds");
      return true;
    } catch (e) {
      print("Erreur de connexion série : $e");
      return false;
    }
  }

  /// Reconstitue les paquets ASCII coupés jusqu'au caractère de fin de ligne '\n'
  void _handleRawBytes(Uint8List bytes) {
    _buffer += String.fromCharCodes(bytes);

    while (_buffer.contains("\n")) {
      final index = _buffer.indexOf("\n");
      final message = _buffer.substring(0, index).trim();
      _buffer = _buffer.substring(index + 1);

      if (message.isNotEmpty) {
        _controller.add(message);
      }
    }
  }

  void disconnect() {
    _reader?.close();
    _reader = null;
    if (_port != null && _port!.isOpen) {
      _port!.close();
    }
    _port?.dispose();
    _port = null;
  }

  void dispose() {
    disconnect();
    _controller.close();
  }
}