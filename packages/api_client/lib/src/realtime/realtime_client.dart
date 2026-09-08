import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:flutter/foundation.dart';

class RealtimeClient {
  final String baseUrl;
  IO.Socket? _socket;
  
  // Stream controller for broadcasting events
  final _eventController = StreamController<Map<String, dynamic>>.broadcast();
  
  Stream<Map<String, dynamic>> get deliveryEventStream => _eventController.stream;

  RealtimeClient({required this.baseUrl});

  void connect(String token) {
    if (_socket != null && _socket!.connected) return;

    // Convert http to ws or just use http URL for socket.io
    // Socket.io handles the handshake over HTTP then upgrades.
    _socket = IO.io(
      '$baseUrl/realtime',
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .setAuth({'token': token})
          .build(),
    );

    _socket!.onConnect((_) {
      debugPrint('RealtimeClient connected');
    });

    _socket!.onDisconnect((_) {
      debugPrint('RealtimeClient disconnected');
    });

    _socket!.onConnectError((err) {
      debugPrint('RealtimeClient connect error: $err');
    });

    _socket!.onError((err) {
      debugPrint('RealtimeClient error: $err');
    });

    // Listen to all delivery events
    _setupEventListeners();

    _socket!.connect();
  }

  void _setupEventListeners() {
    final events = [
      'DELIVERY_CONFIRMED',
      'RIDER_SEARCH_STARTED',
      'RIDER_ASSIGNED',
      'RIDER_ARRIVING',
      'DELIVERY_PICKED_UP',
      'DELIVERY_IN_TRANSIT',
      'DELIVERY_DELIVERED',
      'DELIVERY_CANCELLED',
      'RIDER_LOCATION_UPDATED'
    ];

    for (final event in events) {
      _socket!.on(event, (data) {
        debugPrint('Received event $event: $data');
        if (data is Map<String, dynamic>) {
          _eventController.add({
            'type': event,
            'payload': data,
          });
        }
      });
    }
  }

  void joinDelivery(String deliveryId) {
    if (_socket != null && _socket!.connected) {
      _socket!.emit('join_delivery', {'deliveryId': deliveryId});
      debugPrint('Joining delivery room $deliveryId');
    } else {
      debugPrint('Cannot join delivery, socket not connected');
    }
  }

  void leaveDelivery(String deliveryId) {
    if (_socket != null && _socket!.connected) {
      _socket!.emit('leave_delivery', {'deliveryId': deliveryId});
      debugPrint('Leaving delivery room $deliveryId');
    }
  }

  void disconnect() {
    if (_socket != null) {
      _socket!.disconnect();
      _socket!.dispose();
      _socket = null;
    }
  }

  void dispose() {
    disconnect();
    _eventController.close();
  }
}
