import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Photos and the song are either bundled assets (`assets/...`) or files the
/// app downloaded from Supabase. These helpers load either kind.
bool isAssetPath(String path) => path.startsWith('assets/');

ImageProvider mediaImage(String path) => isAssetPath(path) ? AssetImage(path) : FileImage(File(path));

Future<Uint8List> mediaBytes(String path) async =>
    isAssetPath(path) ? (await rootBundle.load(path)).buffer.asUint8List() : File(path).readAsBytes();
