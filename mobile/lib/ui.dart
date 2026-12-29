import 'package:flutter/material.dart';
import 'api.dart';

const ink = Color(0xFF1F2A5C), paper = Color(0xFFF3F5FC), red = Color(0xFFD7263D),
    green = Color(0xFF1B8A6B), yellow = Color(0xFFFFD447);

Widget header(String title, String sub) => Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
      decoration: const BoxDecoration(color: ink, borderRadius: BorderRadius.only(bottomRight: Radius.circular(48))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(sub, style: const TextStyle(color: yellow, fontSize: 15)),
      ]),
    );

Widget tile({required Widget leading, required String title, String? sub, Widget? trailing, VoidCallback? onTap}) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          leading: leading,
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: ink)),
          subtitle: sub == null ? null : Text(sub),
          trailing: trailing,
          onTap: onTap,
        ),
      ),
    );

Widget errorState(Object? error, {VoidCallback? onRetry}) {
  IconData icon = Icons.error_outline;
  Color color = red;
  String msg = 'Une erreur est survenue.';
  if (error is ApiException) {
    msg = error.message;
    if (error.isNetwork) {
      icon = Icons.wifi_off;
    } else if (error.isUnauthorized) {
      icon = Icons.lock_clock;
      color = ink;
    } else if (error.isForbidden) {
      icon = Icons.block;
    }
  } else if (error != null) {
    msg = '$error';
  }
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 48, color: color),
        const SizedBox(height: 12),
        Text(msg, textAlign: TextAlign.center, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: color)),
        if (onRetry != null) ...[
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: ink, foregroundColor: Colors.white),
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ],
      ]),
    ),
  );
}

/// Affiche chargement, erreur, liste vide ou données
Widget load<T>(Future<T> f, Widget Function(T) build, {VoidCallback? onRetry}) => FutureBuilder<T>(
      future: f,
      builder: (_, s) {
        if (s.hasError) return errorState(s.error, onRetry: onRetry);
        if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
        final d = s.data as T;
        if (d is List && d.isEmpty) return const Center(child: Text('Rien pour le moment.'));
        return build(d);
      },
    );
