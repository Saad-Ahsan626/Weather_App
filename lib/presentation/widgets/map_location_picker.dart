import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/error/app_exception.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/theme/app_dimens.dart';
import 'package:weather_app/data/models/map_place.dart';
import 'package:weather_app/data/view_model/weather_view_model.dart';
import 'package:weather_app/presentation/widgets/glass_container.dart';
import 'package:weather_app/presentation/widgets/primary_button.dart';

/// Second way to add a city: an interactive Mapbox map. The user pans the map
/// under a fixed centre reticle (Uber-style) and/or searches for a place; the
/// location under the reticle is confirmed as a `"lat,lon"` query and flows
/// through the same load-and-save path as the text search.
///
/// Uses only the public Mapbox token (`pk.`): raster tiles via [flutter_map]
/// plus the Geocoding API — no native SDK or secret token required.
class MapLocationPicker extends ConsumerStatefulWidget {
  /// Where the camera starts (the user's already-resolved home coordinate).
  final LatLng initialCenter;

  /// Mirrors the screen's loading state — disables confirm while a fetch runs.
  final bool enabled;

  /// Called with `(query, save)` — both the `"lat,lon"` under the reticle — so
  /// the parent can reuse its existing fetch-weather-then-save flow.
  final void Function(String query, String save) onConfirm;

  const MapLocationPicker({
    super.key,
    required this.initialCenter,
    required this.enabled,
    required this.onConfirm,
  });

  @override
  ConsumerState<MapLocationPicker> createState() => _MapLocationPickerState();
}

class _MapLocationPickerState extends ConsumerState<MapLocationPicker> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  Timer? _debounce;

  // Settled search query, updated after a short debounce (same pattern as the
  // text-search field), so the geocoder isn't hit on every keystroke.
  String _query = '';

  // Read once: the public token authenticates both the tiles and the search.
  final String _token = dotenv.isInitialized
      ? (dotenv.env['MAP_BOX_API_KEY'] ?? '')
      : '';

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() => _query = value.trim());
    });
  }

  // Fly the camera to a chosen place and dismiss the results — the reticle now
  // sits over it, ready to confirm or fine-tune by panning.
  void _selectPlace(MapPlace place) {
    _debounce?.cancel();
    _searchFocus.unfocus();
    _mapController.move(LatLng(place.lat, place.lon), 13);
    setState(() {
      _query = '';
      _searchController.clear();
    });
  }

  void _confirm() {
    if (!widget.enabled) return;
    // The location is whatever the reticle is over — the live camera centre.
    final center = _mapController.camera.center;
    final q = '${center.latitude},${center.longitude}';
    _searchFocus.unfocus();
    widget.onConfirm(q, q);
  }

  @override
  Widget build(BuildContext context) {
    if (_token.isEmpty) {
      return _unavailable();
    }

    // Full-bleed: the map fills the whole area (no rounded frame / side gaps).
    // FlutterMap clips its own tiles, so no outer ClipRRect is needed.
    return Stack(
      children: [
        _map(),
        _centerReticle(),
        Positioned(
          top: AppSpacing.md,
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          child: _searchArea(),
        ),
        Positioned(right: AppSpacing.lg, bottom: 156, child: _zoomControls()),
        Positioned(
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          bottom: AppSpacing.lg,
          child: _bottomBar(),
        ),
      ],
    );
  }

  Widget _map() {
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: widget.initialCenter,
        initialZoom: 11,
        minZoom: 2,
        maxZoom: 18,
        // Rotation off — a fixed north-up map is simpler to aim the reticle.
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
        onTap: (_, _) => _searchFocus.unfocus(),
      ),
      children: [
        TileLayer(
          // Retina 512px tiles (tileSize 512 + zoomOffset -1) on the dark style
          // to match the app's palette. The public token goes straight in the
          // URL — that's the intended use for a `pk.` token.
          urlTemplate:
              'https://api.mapbox.com/styles/v1/mapbox/dark-v11/tiles/512/{z}/{x}/{y}@2x?access_token=$_token',
          tileDimension: 512,
          zoomOffset: -1,
          userAgentPackageName: 'com.codrax.roomtemp',
          // A failed tile just leaves the backdrop showing — never crash.
          errorTileCallback: (_, _, _) {},
        ),
      ],
    );
  }

  void _zoomBy(double delta) {
    final camera = _mapController.camera;
    final zoom = (camera.zoom + delta).clamp(2.0, 18.0);
    _mapController.move(camera.center, zoom);
  }

  Widget _zoomControls() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(AppRadii.md),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _zoomButton(CupertinoIcons.add, 'Zoom in', () => _zoomBy(1)),
            Container(
              height: 1,
              width: 28,
              color: Colors.white.withValues(alpha: 0.12),
            ),
            _zoomButton(CupertinoIcons.minus, 'Zoom out', () => _zoomBy(-1)),
          ],
        ),
      ),
    );
  }

  Widget _zoomButton(IconData icon, String label, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        // Icon-only control: without this a screen reader announces nothing.
        child: Semantics(
          button: true,
          label: label,
          child: SizedBox(
            width: 46,
            height: 46,
            child: Icon(icon, color: Colors.white, size: 22),
          ),
        ),
      ),
    );
  }

  // Non-interactive pin locked to screen centre. The icon is lifted by half its
  // height so its pointed tip — not its middle — marks the exact centre.
  Widget _centerReticle() {
    return IgnorePointer(
      child: Center(
        child: Transform.translate(
          offset: const Offset(0, -22),
          child: const Icon(
            CupertinoIcons.location_solid,
            size: 44,
            color: AppColors.accentPurple,
            shadows: [
              Shadow(
                color: Colors.black54,
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _searchArea() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _searchField(),
        if (_query.length >= 2) ...[
          const SizedBox(height: AppSpacing.sm),
          _resultsDropdown(),
        ],
      ],
    );
  }

  Widget _searchField() {
    return TextField(
      controller: _searchController,
      focusNode: _searchFocus,
      style: const TextStyle(color: Colors.white),
      textInputAction: TextInputAction.search,
      onChanged: _onSearchChanged,
      decoration: InputDecoration(
        hintText: AppStrings.mapSearchHint,
        hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
        filled: true,
        fillColor: Colors.black.withValues(alpha: 0.55),
        prefixIcon: const Icon(CupertinoIcons.search, color: Colors.white70),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.md),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _resultsDropdown() {
    final async = ref.watch(mapSearchProvider(_query));
    return GlassContainer(
      borderRadius: AppRadii.md,
      blur: AppBlur.medium,
      color: Colors.black.withValues(alpha: 0.55),
      padding: EdgeInsets.zero,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 240),
        child: async.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(AppSpacing.lg),
            child: Center(
              child: SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              ),
            ),
          ),
          error: (e, _) => _dropdownMessage(asAppException(e).message),
          data: (list) {
            if (list.isEmpty) {
              return _dropdownMessage(AppStrings.searchNoResults);
            }
            return ListView.separated(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              itemCount: list.length,
              separatorBuilder: (_, _) => Divider(
                height: 1,
                color: Colors.white.withValues(alpha: 0.08),
              ),
              itemBuilder: (_, i) => _resultTile(list[i]),
            );
          },
        ),
      ),
    );
  }

  Widget _dropdownMessage(String text) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white54, fontSize: 14),
      ),
    );
  }

  Widget _resultTile(MapPlace place) {
    return InkWell(
      onTap: () => _selectPlace(place),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            const Icon(
              CupertinoIcons.location_solid,
              color: Colors.white54,
              size: 18,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    place.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (place.subtitle.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        place.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomBar() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _attribution(),
        const SizedBox(height: AppSpacing.sm),
        // Small hint so the fixed-reticle interaction is discoverable.
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(AppRadii.pill),
          ),
          child: const Text(
            AppStrings.mapPinHint,
            style: TextStyle(color: Colors.white70, fontSize: 12.5),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        PrimaryButton(
          label: AppStrings.mapUseLocation,
          icon: CupertinoIcons.checkmark_alt,
          onPressed: widget.enabled ? _confirm : null,
        ),
      ],
    );
  }

  /// Mapbox's feedback link, carrying the camera so a report lands on the spot
  /// the user is looking at (docs.mapbox.com/help/getting-started/attribution).
  String _feedbackUrl() {
    final camera = _mapController.camera;
    return 'https://apps.mapbox.com/feedback/#/'
        '${camera.center.longitude.toStringAsFixed(5)}/'
        '${camera.center.latitude.toStringAsFixed(5)}/'
        '${camera.zoom.round()}';
  }

  // Mapbox's terms require its logo plus visible "© Mapbox" and
  // "© OpenStreetMap" credits and an "Improve this map" link wherever its map
  // tiles are shown. Kept left-aligned so it stays clear of the zoom controls.
  Widget _attribution() {
    const style = TextStyle(
      color: Colors.white,
      fontSize: 11.5,
      fontWeight: FontWeight.w500,
    );
    Widget link(String label, String Function() url) => InkWell(
      onTap: () =>
          launchUrl(Uri.parse(url()), mode: LaunchMode.externalApplication),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Text(label, style: style),
      ),
    );
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(AppRadii.sm),
        ),
        child: Wrap(
          // Tight enough to stay on one line on a narrow phone; it wraps
          // rather than clipping if the text ever outgrows the width.
          spacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            // The official wordmark, required alongside the text credits —
            // Mapbox's light-on-dark variant (from the logo they ship in
            // mapbox-gl.css), which suits this dark pill. If the asset ever
            // goes missing the text credits still show, not a broken image.
            Image.asset(
              'assets/legal/mapbox_logo.png',
              height: 14,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
            link('© Mapbox', () => 'https://www.mapbox.com/about/maps/'),
            link(
              '© OpenStreetMap',
              () => 'https://www.openstreetmap.org/copyright',
            ),
            link('Improve this map', _feedbackUrl),
          ],
        ),
      ),
    );
  }

  Widget _unavailable() {
    return Center(
      child: GlassContainer(
        borderRadius: AppRadii.md,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              CupertinoIcons.map,
              size: 42,
              color: Colors.white.withValues(alpha: 0.4),
            ),
            const SizedBox(height: AppSpacing.md),
            const Text(
              AppStrings.mapUnavailable,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white70,
                fontSize: 15,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
