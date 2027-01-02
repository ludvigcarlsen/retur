import 'dart:async';
import 'dart:io';

enum NetworkFailureKind { offline, generic }

class NetworkFailure implements Exception {
  final NetworkFailureKind kind;
  const NetworkFailure(this.kind);
}

bool isOfflineFailure(Object? error) =>
    error is NetworkFailure && error.kind == NetworkFailureKind.offline;

const _requestTimeout = Duration(seconds: 12);

Future<T> guardNetwork<T>(Future<T> Function() request) async {
  try {
    return await request().timeout(_requestTimeout);
  } on SocketException {
    throw const NetworkFailure(NetworkFailureKind.offline);
  } on TimeoutException {
    throw const NetworkFailure(NetworkFailureKind.generic);
  } catch (_) {
    throw const NetworkFailure(NetworkFailureKind.generic);
  }
}
