import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

class UploadPhoto {
  UploadPhoto(this.bytes, this.filename);
  final Uint8List bytes;
  final String filename;
}

abstract interface class PhotoPicker {
  Future<UploadPhoto?> pick({bool camera = false});
}

class NativePhotoPicker implements PhotoPicker {
  @override
  Future<UploadPhoto?> pick({bool camera = false}) async {
    final image = await ImagePicker().pickImage(
      source: camera ? ImageSource.camera : ImageSource.gallery,
      requestFullMetadata: false,
      imageQuality: 90,
    );
    if (image == null) return null;
    if (await image.length() > 10 * 1024 * 1024) {
      throw const FormatException('Image too large.');
    }
    final bytes = await image.readAsBytes();
    final jpeg =
        bytes.length >= 3 &&
        bytes[0] == 255 &&
        bytes[1] == 216 &&
        bytes[2] == 255;
    final png =
        bytes.length >= 8 &&
        bytes[0] == 137 &&
        bytes[1] == 80 &&
        bytes[2] == 78 &&
        bytes[3] == 71;
    final webp =
        bytes.length >= 12 &&
        String.fromCharCodes(bytes.take(4)) == 'RIFF' &&
        String.fromCharCodes(bytes.skip(8).take(4)) == 'WEBP';
    if (!jpeg && !png && !webp) {
      throw const FormatException('Unsupported image.');
    }
    return UploadPhoto(
      bytes,
      'place.${jpeg
          ? 'jpg'
          : png
          ? 'png'
          : 'webp'}',
    );
  }
}

final photoPickerProvider = Provider<PhotoPicker>((ref) => NativePhotoPicker());

class LocationPoint {
  const LocationPoint(this.latitude, this.longitude);
  final double latitude, longitude;
}

abstract interface class OwnerLocationService {
  Future<List<LocationPoint>> search(String address);
  Future<LocationPoint> current();
  Future<bool> mapsConfigured();
}

class NativeOwnerLocationService implements OwnerLocationService {
  @override
  Future<List<LocationPoint>> search(String address) async =>
      (await Geocoding()
              .locationFromAddress(address)
              .timeout(const Duration(seconds: 12)))
          .take(5)
          .map((p) => LocationPoint(p.latitude, p.longitude))
          .toList();
  @override
  Future<LocationPoint> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw StateError('Location disabled.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (![
      LocationPermission.always,
      LocationPermission.whileInUse,
    ].contains(permission)) {
      throw StateError('Location denied.');
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        timeLimit: Duration(seconds: 12),
      ),
    );
    return LocationPoint(position.latitude, position.longitude);
  }

  @override
  Future<bool> mapsConfigured() async {
    try {
      return await const MethodChannel(
            'com.mudmar.owner/maps',
          ).invokeMethod<bool>('isConfigured') ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

final ownerLocationProvider = Provider<OwnerLocationService>(
  (ref) => NativeOwnerLocationService(),
);
