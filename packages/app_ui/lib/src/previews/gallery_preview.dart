import 'package:app_ui/src/previews/controls_preview.dart';
import 'package:app_ui/src/previews/detail_preview.dart';
import 'package:app_ui/src/previews/images_preview.dart';
import 'package:app_ui/src/previews/list_preview.dart';
import 'package:app_ui/src/previews/states_preview.dart';
import 'package:app_ui/src/previews/stats_preview.dart';
import 'package:app_ui/src/previews/tokens_preview.dart';
import 'package:flutter/widgets.dart';

/// Every preview of the package, by family and name.
///
/// The Widget Previewer finds the previews by their annotation; this list
/// is for the tests, which draw every one of them in both themes.
const Map<String, Map<String, Widget Function()>> gallery = {
  'tokens': {'colors': colorsPreview, 'typography': typographyPreview},
  'controls': {
    'buttons': buttonsPreview,
    'segmented_switch': segmentedSwitchPreview,
    'info_tip': infoTipPreview,
    'primitives': primitivesPreview,
  },
  'loading': {
    'busy_buttons': busyButtonsPreview,
    'list_loading': listLoadingPreview,
    'poster_loading': posterLoadingPreview,
  },
  'list': {
    'masthead': mastheadPreview,
    'entry_rows': entryRowsPreview,
    'list_footers': listFootersPreview,
    'connection_notice': connectionNoticePreview,
    'storage_notice': storageNoticePreview,
    'compact_list': compactListPreview,
  },
  'detail': {
    'poster': posterPreview,
    'poster_landscape': posterLandscapePreview,
    'poster_art': posterArtPreview,
    'poster_bar': posterBarPreview,
    'detail_data': detailDataPreview,
    'compact_detail_data': compactDetailDataPreview,
  },
  'stats': {
    'stat_bars': statBarsPreview,
    'stat_radar': statRadarPreview,
    'stat_radar_over_scale': statRadarOverScalePreview,
    'compact_stats': compactStatsPreview,
  },
  'images': {
    'image_loader': imageLoaderPreview,
    'sprite_flight': spriteFlightPreview,
  },
  'states': {
    'failure_state': failureStatePreview,
    'empty_state': emptyStatePreview,
    'not_found_state': notFoundStatePreview,
    'offline_state': offlineStatePreview,
    'state_motifs': stateMotifsPreview,
    'cover': coverPreview,
    'cover_previewing': coverPreviewingPreview,
    'key_cap': keyCapPreview,
  },
};
