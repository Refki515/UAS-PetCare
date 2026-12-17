import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

class MalangLocationException implements Exception {
  const MalangLocationException(this.message, {this.openSettings});
  final String message;
  final Future<bool> Function()? openSettings;
}

Future<bool> checkMalangLocation() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw const MalangLocationException(
      'Nyalakan lokasi perangkat untuk membuka komunitas.',
      openSettings: Geolocator.openLocationSettings,
    );
  }

  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.deniedForever) {
    throw const MalangLocationException(
      'Izinkan lokasi PetCare di pengaturan aplikasi.',
      openSettings: Geolocator.openAppSettings,
    );
  }
  if (permission != LocationPermission.whileInUse &&
      permission != LocationPermission.always) {
    throw const MalangLocationException(
      'PetCare perlu izin lokasi untuk memeriksa batas Kota Malang.',
    );
  }

  try {
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    if (!position.accuracy.isFinite || position.accuracy > 250) {
      throw const MalangLocationException(
        'Lokasi belum cukup akurat. Aktifkan lokasi presisi lalu coba lagi.',
      );
    }
    final boundary =
        jsonDecode(
              await rootBundle.loadString('assets/data/malang_boundary.json'),
            )
            as Map<String, dynamic>;
    return withinMalangBoundary(
      boundary,
      latitude: position.latitude,
      longitude: position.longitude,
    );
  } on TimeoutException {
    throw const MalangLocationException(
      'Lokasi belum ditemukan. Coba lagi setelah sinyal GPS tersedia.',
    );
  }
}

bool withinMalangBoundary(
  Map<String, dynamic> geometry, {
  required double latitude,
  required double longitude,
}) {
  final coordinates = geometry['coordinates'] as List;
  final polygons = switch (geometry['type']) {
    'Polygon' => [coordinates],
    'MultiPolygon' => coordinates.cast<List>(),
    _ => throw const FormatException(
      'Format batas Kota Malang tidak didukung.',
    ),
  };
  return polygons.any((polygon) {
    final rings = polygon.cast<List>();
    return _insideRing(rings.first, longitude, latitude) &&
        !rings.skip(1).any((ring) => _insideRing(ring, longitude, latitude));
  });
}

bool _insideRing(List ring, double longitude, double latitude) {
  var inside = false;
  for (var i = 0, previous = ring.length - 1; i < ring.length; previous = i++) {
    final [x1 as num, y1 as num] = ring[previous] as List;
    final [x2 as num, y2 as num] = ring[i] as List;
    if ((y1 > latitude) == (y2 > latitude)) continue;
    final edge = (x2 - x1) * (latitude - y1) / (y2 - y1) + x1;
    if (longitude < edge) inside = !inside;
  }
  return inside;
}
