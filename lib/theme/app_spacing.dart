import 'package:flutter/material.dart';

// ── 8px spacing grid ─────────────────────────────────────────────────────────
const kS4 = 4.0;
const kS6 = 6.0;
const kS8 = 8.0;
const kS12 = 12.0;
const kS16 = 16.0;
const kS20 = 20.0;
const kS24 = 24.0;
const kS32 = 32.0;
const kS48 = 48.0;

// ── Border radius tokens ─────────────────────────────────────────────────────
const kRadius4 = 4.0; // progress bar
const kRadius6 = 6.0; // range and part bars, dots
const kRadiusSm = 8.0;
const kRadius10 = 10.0; // menu items
const kRadius14 = 14.0; // category icon tile, tutorial picture
const kRadius18 = 18.0; // spotlight hole, category card in landscape
const kRadiusMd = 12.0; // inputs, small cards — default
const kRadiusLg = 16.0; // modals, large containers
const kRadiusXl = 20.0; // hero cards, showcase areas
const kRadiusGlass = 24.0; // glassmorphism cards
const kRadiusPill = 100.0; // pills / chips
const kRadiusFull = 9999.0; // fully rounded buttons

// ── Control sizes ────────────────────────────────────────────────────────────
const kButtonHeight = 48.0;
const kButtonHeightCompact = 44.0; // dialogs, rows, tabs
const kTapTarget = 44.0; // icon buttons, smallest target
const kInputHeight = 48.0;
const kIconSize = 20.0;
const kFocusWidth = 2.0;
const kFocusOffset = 3.0;
const kDisabledOpacity = 0.45;

// ── Common page horizontal padding ───────────────────────────────────────────
const kPagePadding = 20.0;

// ── Glassmorphism constants ──────────────────────────────────────────────────
const kBlurGlass = 24.0;

// ── Shadow presets ───────────────────────────────────────────────────────────
const kShadowSm = [
  BoxShadow(color: Color(0x08000000), blurRadius: 4, offset: Offset(0, 1)),
];

const kShadowMd = [
  BoxShadow(color: Color(0x0D000000), blurRadius: 8, offset: Offset(0, 2)),
  BoxShadow(color: Color(0x08000000), blurRadius: 4, offset: Offset(0, 1)),
];

const kShadowLg = [
  BoxShadow(color: Color(0x14000000), blurRadius: 16, offset: Offset(0, 4)),
  BoxShadow(color: Color(0x0A000000), blurRadius: 6, offset: Offset(0, 2)),
];

const kShadowGlass = [
  BoxShadow(color: Color(0x0A000000), blurRadius: 32, offset: Offset(0, 8)),
];

const kShadowCorner = [ // buttons in the corners of the page
  BoxShadow(color: Color.fromRGBO(72, 75, 106, .08), blurRadius: 12, offset: Offset(0, 4)),
];

const kShadowTab = [ // selected tab
  BoxShadow(color: Color.fromRGBO(72, 75, 106, .06), blurRadius: 8, offset: Offset(0, 2)),
];

const kShadowGlow = [
  BoxShadow(color: Color(0x306366F1), blurRadius: 20, spreadRadius: 2),
];

// ── Duration presets ─────────────────────────────────────────────────────────
const kDurationFast = Duration(milliseconds: 150);
const kDurationNormal = Duration(milliseconds: 300);
const kDurationSlow = Duration(milliseconds: 500);
const kDurationEntrance = Duration(milliseconds: 600);
const kDurationFloat = Duration(seconds: 12);

// ── Curve presets ────────────────────────────────────────────────────────────
const kCurveEntrance = Curves.easeOutCubic;
const kCurveHover = Curves.easeOut;
