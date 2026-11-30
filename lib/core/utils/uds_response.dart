import 'hex_parser.dart';

/// Result of a UDS/OBD service request, evaluated from the raw adapter reply.
/// Nothing is assumed: a request counts as accepted only if the ECU answered
/// with the positive response for that service (request SID + 0x40).
enum UdsOutcome { positive, negative, noResponse, notConnected }

class UdsResult {
  final UdsOutcome outcome;
  final String raw;
  final String? nrc; // negative response code, hex, when outcome == negative

  const UdsResult(this.outcome, this.raw, [this.nrc]);

  bool get isPositive => outcome == UdsOutcome.positive;

  /// Evaluate [rawReply] for a request whose first byte (service id) is [requestSid].
  factory UdsResult.evaluate(String rawReply, int requestSid) {
    final raw = rawReply.trim();
    if (raw.startsWith('ERROR: Not connected')) {
      return UdsResult(UdsOutcome.notConnected, raw);
    }
    final upper = raw.toUpperCase();
    final bytes = HexParser.extractBytes(raw);
    if (bytes.isEmpty ||
        upper.contains('TIMEOUT') ||
        upper.contains('ERROR') ||
        upper.contains('NO DATA') ||
        upper.contains('UNABLE TO CONNECT')) {
      return UdsResult(UdsOutcome.noResponse, raw);
    }

    final posSid = (requestSid + 0x40) & 0xFF;

    // Locate positive response SID at byte boundary (direct PDU byte 0, or CAN single-frame len byte 1..7 + posSid).
    final hasPositive = bytes[0] == posSid ||
        (bytes.length >= 2 &&
            bytes[0] >= 0x01 &&
            bytes[0] <= 0x07 &&
            bytes.length >= bytes[0] + 1 &&
            bytes[1] == posSid);

    // Check UDS negative response triplet: 0x7F <requestSid> <NRC>.
    // If NRC is 0x78 (ResponsePending) and a positive frame follows later in the same reply, accept positive.
    for (var i = 0; i + 2 < bytes.length; i++) {
      if (bytes[i] == 0x7F && bytes[i + 1] == requestSid) {
        final nrcByte = bytes[i + 2];
        if (nrcByte == 0x78 && bytes.length > i + 3) {
          final tail = bytes.sublist(i + 3);
          if (tail.isNotEmpty &&
              (tail[0] == posSid ||
                  (tail.length >= 2 && tail[0] >= 0x01 && tail[0] <= 0x07 && tail[1] == posSid))) {
            return UdsResult(UdsOutcome.positive, raw);
          }
        }
        final nrc = nrcByte.toRadixString(16).toUpperCase().padLeft(2, '0');
        return UdsResult(UdsOutcome.negative, raw, nrc);
      }
    }

    if (hasPositive) return UdsResult(UdsOutcome.positive, raw);
    return UdsResult(UdsOutcome.noResponse, raw);
  }
}
