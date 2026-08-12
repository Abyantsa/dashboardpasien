import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Backend contract for realtime change notifications on the `patients` table.
abstract class RealtimeService {
  /// Emits whenever a `patients` row changes (insert/update/delete).
  Stream<void> get onPatientsChanged;

  /// Stops listening and releases any held resources.
  void dispose();
}

/// Supabase-backed implementation using postgres_changes on `patients`.
class SupabaseRealtimeService implements RealtimeService {
  SupabaseRealtimeService({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client {
    _channel = _client
        .channel('patients-changes')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'patients',
          callback: (_) => _controller.add(null),
        )
        .subscribe();
  }

  final SupabaseClient _client;
  final StreamController<void> _controller = StreamController<void>.broadcast();
  late final RealtimeChannel _channel;

  @override
  Stream<void> get onPatientsChanged => _controller.stream;

  @override
  void dispose() {
    _controller.close();
    _client.removeChannel(_channel);
  }
}
