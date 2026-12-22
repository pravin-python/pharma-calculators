/// Media Addition - Dissolution: sequential 2-3 media added to the same vessel, drug carried forward, USP <711>.
/// The screen is [MediaScreen] in addition mode (see `media_screen.dart`).
library;

import 'package:flutter/material.dart';

import 'media_screen.dart';

class MediaAdditionScreen extends StatelessWidget {
  const MediaAdditionScreen({super.key});
  @override
  Widget build(BuildContext context) => const MediaScreen(mode: MediaMode.addition);
}
