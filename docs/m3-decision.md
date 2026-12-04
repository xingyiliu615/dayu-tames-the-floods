# F4.5 M3E èƒ½åŠ›è£å†³ï¼ˆ2026-12-03ï¼‰

## 1a ç¯å¢ƒ
- Flutter 3.50.1 stable / Dart 3.14.0ï¼›pubspec å·²ç”¨å®˜æ–¹ `material_ui: ^1.1.0`ï¼ˆè§£æ 1.12.0ï¼‰ï¼Œlib 31 ä¸ªæ–‡ä»¶å…¨éƒ¨ import `package:material_ui`ï¼Œ`package:flutter/material.dart` 0 å¤„ â†’ æ¢åŒ…æ— éœ€æ‰¹é‡æ›¿æ¢ã€‚

## 1b å®˜æ–¹æœ‰æ— ï¼ˆgrep -rliï¼šmaterial_ui-1.12.0/lib + SDK packages/flutter/lib/src/materialï¼‰
| å…³é”®å­— | å®˜æ–¹ | ä½ç½® |
|---|---|---|
| FabMenu / FloatingActionButtonMenu | æ—  | â€” |
| ButtonGroup | æ—  | â€” |
| SplitButton | æ—  | â€” |
| LoadingIndicator | æ—  | â€” |
| wavy | æ—  | ä»… text_field.dart çš„æ— å…³å­—æ®µ |
| FloatingToolbar | æ—  | â€” |
| MaterialShapes / RoundedPolygon | æœ‰ | lib/src/material_shapes.dartã€material_shape_border.dart |
| DynamicSchemeVariant | æœ‰ | color_scheme.dart |
| Durations | æœ‰ | lib/src/generated/motion_defaults_m3.g.dartã€m3e.g.dart |
| Easing | æœ‰ | curves.dartã€motion_defaults_m3.g.dart |
| PredictiveBack | æœ‰ | predictive_back_page_transitions_builder.dart |

## 1c/1d é€‰å®šåŒ…
- é€‰å®šï¼šmaterial_3_expressive 1.2.3ï¼ˆMITï¼Œ2026-11-18 å‘å¸ƒï¼Œpub è¯„åˆ† 160/160ï¼Œ30 å¤©ä¸‹è½½ 9719ï¼‰ã€‚
- çº¦æŸï¼šsdk ^3.13.0 / flutter >=3.47.0ï¼›ä¾èµ– motor 1.1.0ã€collectionã€material_ui ^1.11.1ã€cupertino_ui ^1.1.7ã€dynamic_color ^2.1.0ã€material_new_shapes 1.0.0ï¼›ä¸´æ—¶å·¥ç¨‹ `flutter pub add` è§£ææˆåŠŸã€‚
- è¦†ç›–ï¼šM3EFabMenuã€M3EButtonGroup/M3ESegmentedButtonã€M3ESplitButtonã€M3EProgressIndicator.linearWavy/circularWavyã€M3ELoadingIndicator/M3EExpressiveLoadingIndicatorã€M3ENavigationBarã€M3EToolbar.floatingã€M3ERefreshIndicatorã€M3EThemeã€‚
- ç†ç”±ï¼šå”¯ä¸€åŒæ—¶æ»¡è¶³ã€Œå½“å‰ Flutter å¯è§£æ + MIT/BSD/Apache + 12 ä¸ªæœˆå†…å‘å¸ƒ + äº”é¡¹ç»„ä»¶å…¨è¦†ç›–ã€ï¼ŒæŒ‰é¡ºåºç¬¬ä¸€ä¸ªå³é€šè¿‡ï¼Œåç»­å€™é€‰ä¸å†è¯„ä¼°ã€‚
- é£é™©ï¼šç¤¾åŒºåŒ…ï¼ˆé Google/Flutter å›¢é˜Ÿï¼‰ï¼Œ44 ä¸ª M3E* ç»„ä»¶å‡ä¸ºä½œè€…å®ç°ï¼›æœªæ¥ç‰ˆæœ¬å¯èƒ½ä¸ material_ui å†²çªï¼Œæ•…å›ºå®š 1.2.3 å¹¶è½åœ° third_partyï¼›M3ETheme èƒ½å¦æ¥ç®¡å…¨åº”ç”¨ä¸»é¢˜ç•™æ­¥éª¤ 4 å®æµ‹ã€‚

- ²Ëµ¥£ºmaterial_3_expressive Ìá¹© M3EMenu/M3EMenuEntry/M3EMenuPopup£¬ÒÑÌæ»»È«Õ¾ PopupMenuButton£¨Éè±¸Òç³ö²Ëµ¥¡¢ÕËºÅ²Ëµ¥£©£¬Î´±£Áô¹Ù·½ PopupMenuButton¡£

- NAV_STYLE = **floating**£¨Ğü¸¡´óÔ²½Çµ×À¸£©£º²ÉÓÃµÚ 3 ÖÖÊµÏÖ¡£ÀíÓÉ£º¢Ù M3ENavigationBar Ö»ÓĞ padding/safeArea£¬Ã»ÓĞÍâ±ß¾à/Ğü¸¡ÈİÆ÷/Ô²½Ç²ÎÊı£»¢Ú M3EToolbar.floating ÓĞ ctiveIndex/onActiveIndexChanged£¬µ« M3EToolbarAction.label **½öÔÚ active Ê±**ÏÔÊ¾£¨Î´Ñ¡ÖĞÖ»ÓĞÍ¼±ê£©£¬²»Âú×ã¡¸Í¼±ê£«±êÇ©¡¹£¬ÇÒÃ»ÓĞ¹Ù·½ 	ab ½ÇÉ«Óë¡¸µÚ x ¸ö±êÇ©£¬¹² 3 ¸ö¡¹ÓïÒå£»¢Û ¹ÊÓÃ¹Ù·½×é¼ş×éºÏ£ºSafeArea + Padding(16) + Material(StadiumBorder, surfaceContainer) + ¹Ù·½ NavigationBar£¨Í¸Ã÷±³¾°£©£¬Âú×ãĞü¸¡¡¢ÎŞÄ£ºı¡¢¡İ48dp¡¢¹Ù·½ tab ÓïÒå¡£
