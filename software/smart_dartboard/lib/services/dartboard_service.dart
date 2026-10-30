abstract class DartboardService {
  // Expose un flux (Stream) de textes reçus
  Stream<String> get incomingData;
}