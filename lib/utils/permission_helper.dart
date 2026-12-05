import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/material.dart';

@immutable
class PermissionHelper {
  const PermissionHelper._();

  static Future<bool> requestStorageAndMediaPermissions() async {
    PermissionStatus storageStatus;
    PermissionStatus photoStatus;

    if (Platform.isAndroid) {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      if (androidInfo.version.sdkInt >= 33) {
        photoStatus = await Permission.photos.status;
        if (!photoStatus.isGranted) {
          photoStatus = await Permission.photos.request();
        }

        return photoStatus.isGranted;
      } else {
        storageStatus = await Permission.storage.status;
        if (!storageStatus.isGranted) {
          storageStatus = await Permission.storage.request();
        }
        return storageStatus.isGranted;
      }
    } else if (Platform.isIOS) {
      photoStatus = await Permission.photos.status;
      if (!photoStatus.isGranted) {
        photoStatus = await Permission.photos.request();
      }

      return photoStatus.isGranted;
    }
    return true;
  }

  static Future<bool> openAppSettingsPage() async {
    return await openAppSettings();
  }

  /// Download permission handler - only requests notification permission for Android 13+
  /// Since we're downloading to app's external storage, no storage permissions needed
  /// Returns whether optional download notifications can be shown.
  static Future<bool> requestDownloadPermissions() async {
    if (!Platform.isAndroid) return false;
    final androidInfo = await DeviceInfoPlugin().androidInfo;
    final sdkInt = androidInfo.version.sdkInt;

    if (sdkInt >= 33) {
      // Android 13+ - Only request notification permission for download notifications
      final notification = await Permission.notification.status;
      if (notification.isDenied) {
        final result = await Permission.notification.request();
        return result.isGranted;
      }
      return notification.isGranted;
    }
    // Android 12 and below - No permissions needed for app external storage
    return true;
  }
}
