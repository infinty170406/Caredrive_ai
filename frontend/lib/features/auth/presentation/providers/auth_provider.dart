import 'package:flutter_riverpod/flutter_riverpod.dart';

final authStateProvider = StreamProvider<Map<String, dynamic>?>((ref) {
  return Stream.value(null);
});

final phoneNumberProvider = StateProvider<String>((ref) => '');

final isSendingOTPProvider = StateProvider<bool>((ref) => false);

final isVerifyingOTPProvider = StateProvider<bool>((ref) => false);
