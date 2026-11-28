import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:nearby_connections/nearby_connections.dart';
import 'package:permission_handler/permission_handler.dart';

import 'local_store.dart';
import 'tts_service.dart';

/// Offline / emergency mode: phones talk directly through Bluetooth + Wi-Fi Direct
/// (Google Nearby Connections). No internet or server is needed.
/// Infrared is NOT used: almost no modern phone has an IR blaster (explain this in the report).
class NearbyService {
  NearbyService._();
  static final NearbyService instance = NearbyService._();

  static const _serviceId = 'com.example.foundly_campus';
  final Strategy _strategy = Strategy.P2P_CLUSTER;

  /// Connected peers: endpointId -> nickname.
  final ValueNotifier<Map<String, String>> peers = ValueNotifier({});
  final ValueNotifier<String> status = ValueNotifier('Offline mode is off');
  final ValueNotifier<bool> running = ValueNotifier(false);

  /// Fires whenever a message arrives (screen refreshes its list).
  final StreamController<void> _incoming = StreamController<void>.broadcast();
  Stream<void> get onIncoming => _incoming.stream;

  String _name = 'Foundly user';
  final Set<String> _connecting = {};

  Future<bool> _askPermissions() async {
    final res = await [
      Permission.locationWhenInUse,
      Permission.bluetoothScan,
      Permission.bluetoothAdvertise,
      Permission.bluetoothConnect,
      Permission.nearbyWifiDevices,
    ].request();
    // Old Android versions do not know some of them (reported as denied/restricted): ignore those.
    final loc = res[Permission.locationWhenInUse]?.isGranted ?? false;
    return loc;
  }

  Future<void> start(String nickname) async {
    if (running.value) return;
    _name = nickname.isEmpty ? 'Foundly user' : nickname;
    if (!await _askPermissions()) {
      status.value = 'Permission denied: allow Location and Nearby devices in Settings.';
      return;
    }
    try {
      status.value = 'Searching for nearby phones...';
      await Nearby().startAdvertising(
        _name,
        _strategy,
        serviceId: _serviceId,
        onConnectionInitiated: _onInitiated,
        onConnectionResult: _onResult,
        onDisconnected: _onDisconnected,
      );
      await Nearby().startDiscovery(
        _name,
        _strategy,
        serviceId: _serviceId,
        onEndpointFound: (id, name, serviceId) {
          if (_connecting.add(id)) {
            Nearby().requestConnection(
              _name,
              id,
              onConnectionInitiated: _onInitiated,
              onConnectionResult: _onResult,
              onDisconnected: _onDisconnected,
            ).catchError((_) {
              _connecting.remove(id);
              return false;
            });
          }
        },
        onEndpointLost: (id) {
          if (id != null) _connecting.remove(id);
        },
      );
      running.value = true;
    } catch (e) {
      status.value = 'Could not start offline mode: $e';
      running.value = false;
    }
  }

  Future<void> stop() async {
    try {
      await Nearby().stopAdvertising();
      await Nearby().stopDiscovery();
      await Nearby().stopAllEndpoints();
    } catch (_) {}
    peers.value = {};
    _connecting.clear();
    running.value = false;
    status.value = 'Offline mode is off';
  }

  void _onInitiated(String id, ConnectionInfo info) {
    // Everyone is on the same campus app: accept automatically.
    Nearby().acceptConnection(
      id,
      onPayLoadRecieved: (endpointId, payload) => _onPayload(endpointId, payload),
      onPayloadTransferUpdate: (endpointId, update) {},
    );
    _pendingNames[id] = info.endpointName;
  }

  final Map<String, String> _pendingNames = {};

  void _onResult(String id, Status s) {
    if (s == Status.CONNECTED) {
      peers.value = {...peers.value, id: _pendingNames[id] ?? id};
      status.value = '${peers.value.length} phone(s) connected';
    } else {
      _connecting.remove(id);
    }
  }

  void _onDisconnected(String id) {
    final m = {...peers.value}..remove(id);
    peers.value = m;
    _connecting.remove(id);
    status.value = m.isEmpty ? 'Searching for nearby phones...' : '${m.length} phone(s) connected';
  }

  Future<void> _onPayload(String endpointId, Payload payload) async {
    if (payload.type != PayloadType.BYTES || payload.bytes == null) return;
    try {
      final m = jsonDecode(utf8.decode(payload.bytes!)) as Map<String, dynamic>;
      final kind = (m['kind'] ?? 'MSG') as String;
      final sender = (m['from'] ?? peers.value[endpointId] ?? 'Unknown') as String;
      final text = (m['text'] ?? '') as String;
      await LocalStore.instance.addInbox(kind, sender, text, incoming: true);
      _incoming.add(null);
      if (kind == 'SOS') {
        await TtsService.instance.speak('Emergency message from $sender. $text', force: true);
      } else {
        await TtsService.instance.speak('New offline message from $sender.');
      }
    } catch (e) {
      debugPrint('Bad offline payload: $e');
    }
  }

  /// Sends a message to every connected phone. Returns how many phones received it.
  Future<int> broadcast(String kind, String text) async {
    final data = Uint8List.fromList(utf8.encode(jsonEncode({'kind': kind, 'from': _name, 'text': text})));
    var n = 0;
    for (final id in peers.value.keys) {
      try {
        await Nearby().sendBytesPayload(id, data);
        n++;
      } catch (_) {}
    }
    await LocalStore.instance.addInbox(kind, _name, text, incoming: false);
    _incoming.add(null);
    return n;
  }
}
