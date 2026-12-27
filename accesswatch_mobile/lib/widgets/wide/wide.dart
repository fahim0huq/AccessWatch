// The wide-screen layout: when it applies, and what differs from the phone one.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../router.dart';

/// Window size from which the list sits beside the map instead of on its own tab.
const wideMinWidth = 1000.0;
const wideMinHeight = 540.0;

/// The side panel; it grows a little with the text size.
const widePanelWidth = 400.0;

bool isWide(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return size.width >= wideMinWidth && size.height >= wideMinHeight;
}

/// To the Map tab on a phone. On a wide screen the map is already in view, so
/// the open panel stays.
void showMap(BuildContext context) {
  if (!isWide(context)) context.go(AppRoutes.map);
}

/// One page of the shell: [wide] in the side panel, or [narrow] as its own screen.
class AdaptivePage extends StatelessWidget {
  final Widget wide, narrow;

  const AdaptivePage({super.key, required this.wide, required this.narrow});

  @override
  Widget build(BuildContext context) => isWide(context) ? wide : narrow;
}
