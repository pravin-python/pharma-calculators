/// Media Change - Dissolution: 2-3 stage media change with a fresh volume per stage, optional carry-forward of
/// the earlier stage release, USP <711>. The screen is [MediaScreen] in change mode (see `media_screen.dart`).
library;

import 'package:flutter/material.dart';

import 'media_screen.dart';

class MediaChangeScreen extends StatelessWidget {
  const MediaChangeScreen({super.key});
  @override
  Widget build(BuildContext context) => const MediaScreen(mode: MediaMode.change);
}
