import 'package:flutter/widgets.dart';

/// Physical-pixel width to decode a full-screen background image at.
///
/// Passed as `cacheWidth` on the scene/background `Image.asset`s so a large
/// source JPEG is decoded at (roughly) screen resolution instead of its native
/// resolution — cutting both decode time and the memory each decoded frame
/// holds, which keeps scene cross-fades and screen opens smooth. Screen width is
/// enough for a full-bleed portrait background.
int backgroundCacheWidth(BuildContext context) {
  return (MediaQuery.sizeOf(context).width *
          MediaQuery.devicePixelRatioOf(context))
      .round();
}
