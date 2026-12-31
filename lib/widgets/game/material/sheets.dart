import 'dart:math';

import 'package:classic_15_puzzle/config/ui.dart';
import 'package:classic_15_puzzle/data/board.dart';
import 'package:classic_15_puzzle/l10n/generated/app_localizations.dart';
import 'package:classic_15_puzzle/theme/app_radii.dart';
import 'package:classic_15_puzzle/theme/app_spacing.dart';
import 'package:classic_15_puzzle/theme/app_typography.dart';
import 'package:classic_15_puzzle/theme/tile_theme.dart';
import 'package:classic_15_puzzle/widgets/game/board.dart';
import 'package:classic_15_puzzle/widgets/util/haptics_manager.dart';
import 'package:classic_15_puzzle/widgets/util/photo_theme_manager.dart';
import 'package:classic_15_puzzle/widgets/util/purchase_container.dart';
import 'package:classic_15_puzzle/widgets/util/theme_unlock_container.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Full-page settings screen, pushed onto the navigator so it gets a real
/// back button (a navigation stack) and its title sits below the status bar
/// in an AppBar. Tapping a grid size applies it and pops back to the game.
class SettingsPage extends StatelessWidget {
  final int currentGridSize;
  final void Function(int) onGridSizeSelected;

  const SettingsPage({
    super.key,
    required this.currentGridSize,
    required this.onGridSizeSelected,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final ui = ConfigUiContainer.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isThemeUnlocked =
        ThemeUnlockContainer.of(context)?.isUnlocked ?? false;
    final activeTheme = isThemeUnlocked
        ? TileTheme.byId(ui?.selectedTileThemeId ?? TileThemeId.classic)
        : TileTheme.classic;

    Widget createBoard({required int size}) {
      final isSelected = size == currentGridSize;

      return Column(
        children: <Widget>[
          Container(
            margin: const EdgeInsets.all(AppSpacing.xxs),
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: activeTheme.trayColor(isDark),
              borderRadius: BorderRadius.circular(AppRadii.sm),
              border: Border.all(
                color: isSelected
                    ? colorScheme.primary
                    : activeTheme.trayRimColor(isDark),
                width: isSelected ? 2.8 : 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Semantics(
              label: isSelected
                  ? l10n.gridSizeSelectedSemanticsLabel('$size')
                  : l10n.gridSizeSemanticsLabel('$size'),
              button: true,
              selected: isSelected,
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadii.xs),
                onTap: () {
                  HapticsManager.medium(context);
                  onGridSizeSelected(size);
                  Navigator.of(context).pop();
                },
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    LayoutBuilder(
                      builder:
                          (BuildContext context, BoxConstraints constraints) {
                        final puzzleSize = min(
                          min(constraints.maxWidth, constraints.maxHeight),
                          76.0,
                        );

                        return Semantics(
                          excludeSemantics: true,
                          child: IgnorePointer(
                            child: BoardWidget(
                              board: Board.createNormal(size),
                              onTap: null,
                              showNumbers: false,
                              theme: activeTheme,
                              size: puzzleSize,
                            ),
                          ),
                        );
                      },
                    ),
                    if (isSelected)
                      Positioned(
                        top: -10,
                        right: -10,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: colorScheme.primary,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: colorScheme.surfaceContainer,
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            Icons.check_rounded,
                            size: 12,
                            color: colorScheme.onPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.gridSizeLabel('$size'),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                  fontFeatures: AppTypography.tabular,
                  color: isSelected
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.settingsTitle,
          style: AppTypography.appBarTitle(context),
        ),
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        systemOverlayStyle:
            isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xs,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.settingsSubtitle,
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.lg),

              // --- Grid Size Group ---
              _SectionTitle(l10n.gridSizeSectionHeader),
              const SizedBox(height: AppSpacing.xs),
              _SettingsCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: <Widget>[
                    createBoard(size: 3),
                    createBoard(size: 4),
                    createBoard(size: 5),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // --- Themes & Photo Mode Group ---
              const _ThemesSection(),

              // --- Gameplay & Feel Group ---
              _SectionTitle(l10n.gameplaySectionHeader),
              const SizedBox(height: AppSpacing.xs),
              _SettingsCard(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Column(
                  children: [
                    _AppearancePickerRow(
                      useDarkTheme: ui?.useDarkTheme,
                      onChanged: (value) {
                        HapticsManager.selection(context);
                        ui?.setUseDarkTheme(value, save: true);
                      },
                    ),
                    const _CardDivider(),
                    _SettingsToggle(
                      icon: Icons.bolt_rounded,
                      label: l10n.speedRunModeLabel,
                      subtitle: l10n.speedRunModeSubtitle,
                      value: ui?.isSpeedRunModeEnabled ?? false,
                      onChanged: (value) {
                        HapticsManager.selection(context);
                        ui?.setSpeedRunModeEnabled(value, save: true);
                      },
                      infoTooltip: l10n.speedRunModeInfoTooltip,
                      onInfoTap: () {
                        HapticsManager.selection(context);
                        showDialog<void>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: Text(l10n.speedRunModeLabel),
                            content: Text(l10n.speedRunModeExplanation),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(context).pop(),
                                child: Text(l10n.close),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const _CardDivider(),
                    _SettingsToggle(
                      icon: Icons.volume_up_rounded,
                      label: l10n.soundEffectsLabel,
                      value: ui?.isSoundEnabled ?? true,
                      onChanged: (value) {
                        HapticsManager.selection(context);
                        ui?.setSoundEnabled(value, save: true);
                      },
                    ),
                    const _CardDivider(),
                    _SettingsToggle(
                      icon: Icons.vibration_rounded,
                      label: l10n.hapticFeedbackLabel,
                      subtitle: l10n.hapticFeedbackSubtitle,
                      value: ui?.isHapticsEnabled ?? true,
                      onChanged: (value) {
                        if (value) HapticFeedback.selectionClick();
                        ui?.setHapticsEnabled(value, save: true);
                      },
                    ),
                    const _CardDivider(),
                    _SettingsToggle(
                      icon: Icons.auto_awesome_rounded,
                      label: l10n.visualEffectsLabel,
                      subtitle: l10n.visualEffectsSubtitle,
                      value: ui?.isVisualEffectsEnabled ?? true,
                      onChanged: (value) {
                        HapticsManager.selection(context);
                        ui?.setVisualEffectsEnabled(value, save: true);
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.lg),
              const _RemoveAdsSection(),
              const _PrivacyOptionsRow(),
              if (kDebugMode) const _DebugThemeResetFooter(),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(text, style: AppTypography.sectionHeader(context)),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _SettingsCard({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: colorScheme.surfaceContainer,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.md),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(
            alpha: isDark ? 0.75 : 0.9,
          ),
        ),
      ),
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }
}

class _CardDivider extends StatelessWidget {
  const _CardDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      thickness: 0.8,
      color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.6),
    );
  }
}

class _SettingsToggle extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final VoidCallback? onInfoTap;
  final String? infoTooltip;

  const _SettingsToggle({
    required this.icon,
    required this.label,
    this.subtitle,
    required this.value,
    required this.onChanged,
    this.onInfoTap,
    this.infoTooltip,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 2),
      secondary: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: colorScheme.primary.withValues(alpha: 0.11),
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Icon(icon, color: colorScheme.primary, size: 19),
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
          ),
          if (onInfoTap != null) ...[
            const SizedBox(width: AppSpacing.xxs),
            Tooltip(
              message: infoTooltip ?? '',
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadii.xs),
                onTap: onInfoTap,
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: Icon(
                    Icons.help_outline_rounded,
                    size: 16,
                    color: colorScheme.outline,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                fontSize: 12.5,
              ),
            )
          : null,
      value: value,
      onChanged: onChanged,
    );
  }
}

/// Remove Ads purchase, Restore Purchases, and (debug builds only) a Reset
/// IAP control. Hidden entirely on platforms other than iOS.
class _RemoveAdsSection extends StatelessWidget {
  const _RemoveAdsSection();

  @override
  Widget build(BuildContext context) {
    final purchase = PurchaseContainer.of(context);
    if (purchase == null || !purchase.isSupported) {
      return const SizedBox.shrink();
    }

    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final isAdsRemoved = purchase.isAdsRemoved;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionTitle(l10n.accountSectionHeader),
          const SizedBox(height: AppSpacing.xs),
          _SettingsCard(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Column(
              children: [
                if (isAdsRemoved)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.check_circle_rounded,
                        color: colorScheme.primary),
                    title: Text(l10n.adsRemovedTitle,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(l10n.adsRemovedSubtitle),
                  )
                else
                  Semantics(
                    button: true,
                    label: l10n.removeAdsTitle,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading:
                          Icon(Icons.block_rounded, color: colorScheme.primary),
                      title: Text(l10n.removeAdsTitle,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(l10n.removeAdsSubtitle),
                      trailing: _RemoveAdsPrice(purchase: purchase),
                      onTap: purchase.isPurchasePending ||
                              purchase.isLoadingProduct
                          ? null
                          : () async {
                              HapticsManager.selection(context);
                              // Always re-query before buy — sandbox products can
                              // appear after ASC status flips to Waiting for Review.
                              if (purchase.removeAdsProduct == null) {
                                await purchase.loadProducts();
                              }
                              await purchase.buyRemoveAds();
                            },
                    ),
                  ),
                const _CardDivider(),
                Semantics(
                  button: true,
                  label: l10n.restorePurchasesTitle,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading:
                        Icon(Icons.restore_rounded, color: colorScheme.primary),
                    title: Text(l10n.restorePurchasesTitle,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    onTap: () {
                      HapticsManager.selection(context);
                      purchase.restorePurchases();
                    },
                  ),
                ),
                if (kDebugMode) ...[
                  const _CardDivider(),
                  _DebugResetIapTile(purchase: purchase),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Reopens the UMP ad-consent choices form. Only shown when the SDK reports
/// a privacy-options entry point is actually required (e.g. the user is in
/// the EEA/UK and has previously made a consent choice) — required by
/// Google's Consent Management Platform policy.
class _PrivacyOptionsRow extends StatefulWidget {
  const _PrivacyOptionsRow();

  @override
  State<_PrivacyOptionsRow> createState() => _PrivacyOptionsRowState();
}

class _PrivacyOptionsRowState extends State<_PrivacyOptionsRow> {
  bool _isRequired = false;

  @override
  void initState() {
    super.initState();
    ConsentInformation.instance
        .getPrivacyOptionsRequirementStatus()
        .then((status) {
      if (mounted) {
        setState(() {
          _isRequired = status == PrivacyOptionsRequirementStatus.required;
        });
      }
    }).catchError((_) {
      // Platform channel unavailable (e.g. desktop / widget tests).
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_isRequired) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return _SettingsCard(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Semantics(
        button: true,
        label: l10n.privacyOptionsTitle,
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.privacy_tip_rounded, color: colorScheme.primary),
          title: Text(l10n.privacyOptionsTitle,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () {
            HapticsManager.selection(context);
            ConsentForm.showPrivacyOptionsForm((FormError? formError) {});
          },
        ),
      ),
    );
  }
}

class _RemoveAdsPrice extends StatelessWidget {
  final PurchaseContainerState purchase;

  const _RemoveAdsPrice({required this.purchase});

  @override
  Widget build(BuildContext context) {
    if (purchase.isPurchasePending || purchase.isLoadingProduct) {
      return const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }

    final product = purchase.removeAdsProduct;
    if (product == null) {
      return Text(
        AppLocalizations.of(context)!.unavailableLabel,
        style: TextStyle(color: Theme.of(context).colorScheme.outline),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        product.price,
        style: TextStyle(
          fontWeight: FontWeight.w800,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}

/// Debug-only: clears the locally persisted entitlement so ads behave as if
/// never purchased. Compiled out of release builds entirely via [kDebugMode].
class _DebugResetIapTile extends StatelessWidget {
  final PurchaseContainerState purchase;

  const _DebugResetIapTile({required this.purchase});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.bug_report_rounded, color: Colors.red),
      title: const Text(
        'Reset Remove Ads (Debug)',
        style: TextStyle(fontWeight: FontWeight.w600, color: Colors.red),
      ),
      onTap: () => _confirmReset(context),
    );
  }

  void _confirmReset(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset Remove Ads (Debug)'),
        content: const Text(
          "This clears the locally cached Remove Ads entitlement and "
          "re-enables ads. It can't revoke your real App Store purchase — "
          'tapping Restore Purchases afterwards will legitimately restore '
          'it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              purchase.resetForDebug();
            },
            child: const Text('RESET'),
          ),
        ],
      ),
    );
  }
}

/// Tile palette swatches, a "watch an ad to unlock" row when not unlocked,
/// and a "Photo Mode" picker once unlocked.
class _ThemesSection extends StatelessWidget {
  const _ThemesSection();

  @override
  Widget build(BuildContext context) {
    final themeUnlock = ThemeUnlockContainer.of(context);
    final ui = ConfigUiContainer.of(context);
    if (themeUnlock == null || ui == null) {
      return const SizedBox.shrink();
    }

    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final isUnlocked = themeUnlock.isUnlocked;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionTitle(l10n.themesSectionHeader),
          const SizedBox(height: AppSpacing.xs),
          _SettingsCard(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: TileTheme.all
                      .map(
                        (theme) => _ThemeSwatch(
                          theme: theme,
                          displayName: themeDisplayName(l10n, theme.id),
                          isLocked:
                              !isUnlocked && theme.id != TileThemeId.classic,
                          isSelected: !ui.isPhotoModeEnabled &&
                              ui.selectedTileThemeId == theme.id,
                          onTap: () {
                            HapticsManager.selection(context);
                            ui.setSelectedTileTheme(theme.id, save: true);
                          },
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: AppSpacing.md),
                const _CardDivider(),
                if (!isUnlocked)
                  Semantics(
                    button: true,
                    label: l10n.unlockThemesTitle,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.palette_rounded,
                          color: colorScheme.primary),
                      title: Text(l10n.unlockThemesTitle,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(l10n.unlockThemesSubtitle),
                      trailing: _WatchAdTrailing(themeUnlock: themeUnlock),
                      onTap: themeUnlock.isShowingAd
                          ? null
                          : () {
                              HapticsManager.selection(context);
                              themeUnlock.watchAdToUnlock();
                            },
                    ),
                  )
                else
                  Semantics(
                    button: true,
                    label: l10n.photoModeTitle,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        ui.isPhotoModeEnabled
                            ? Icons.check_circle_rounded
                            : Icons.image_rounded,
                        color: colorScheme.primary,
                      ),
                      title: Text(l10n.photoModeTitle,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(l10n.photoModeSubtitle),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: colorScheme.outline,
                      ),
              onTap: () async {
                HapticsManager.selection(context);
                final filename = await PhotoThemeManager.pickAndSavePhoto();
                if (filename == null || !context.mounted) return;
                ui.setPhotoMode(true, filename: filename, save: true);
              },
            ),
          ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DebugResetThemeUnlockTile extends StatelessWidget {
  final ThemeUnlockContainerState themeUnlock;

  const _DebugResetThemeUnlockTile({required this.themeUnlock});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.bug_report_rounded, color: Colors.red),
      title: const Text(
        'Reset Theme Unlock (Debug)',
        style: TextStyle(fontWeight: FontWeight.w600, color: Colors.red),
      ),
      onTap: () => themeUnlock.resetForDebug(),
    );
  }
}

/// Looks up the localized display name for a tile palette.
String themeDisplayName(AppLocalizations l10n, TileThemeId id) {
  switch (id) {
    case TileThemeId.classic:
      return l10n.themeNameClassic;
    case TileThemeId.midnight:
      return l10n.themeNameMidnight;
    case TileThemeId.sunset:
      return l10n.themeNameSunset;
    case TileThemeId.mint:
      return l10n.themeNameMint;
  }
}

class _ThemeSwatch extends StatelessWidget {
  final TileTheme theme;
  final String displayName;
  final bool isLocked;
  final bool isSelected;
  final VoidCallback onTap;

  const _ThemeSwatch({
    required this.theme,
    required this.displayName,
    required this.isLocked,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    return Semantics(
      button: true,
      selected: isSelected,
      label: isLocked
          ? l10n.themeSwatchLockedLabel(displayName)
          : l10n.themeSwatchLabel(displayName),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadii.sm),
        onTap: isLocked ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Sculpted miniature 3D tile preview
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadii.sm + 2),
                  border: Border.all(
                    color: isSelected
                        ? colorScheme.primary
                        : Colors.transparent,
                    width: 2.2,
                  ),
                ),
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: theme.matchedLip,
                    borderRadius: BorderRadius.circular(AppRadii.xs),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.16),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 3.5),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [theme.matchedTop, theme.matchedBottom],
                        ),
                        borderRadius: BorderRadius.circular(AppRadii.xs - 1),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                          width: 0.8,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: isLocked
                          ? const Icon(
                              Icons.lock_rounded,
                              color: Colors.white,
                              size: 19,
                            )
                          : const Text(
                              '15',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                                fontFeatures: AppTypography.tabular,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                displayName,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight:
                          isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isSelected
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 3-way System / Light / Dark appearance picker inside the Gameplay card.
class _AppearancePickerRow extends StatelessWidget {
  final bool? useDarkTheme;
  final ValueChanged<bool?> onChanged;

  const _AppearancePickerRow({
    required this.useDarkTheme,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    final options = [
      (null, l10n.themeModeSystem),
      (false, l10n.themeModeLight),
      (true, l10n.themeModeDark),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.contrast_rounded,
                  color: colorScheme.primary,
                  size: 19,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                l10n.appearanceLabel,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                for (final (modeValue, label) in options)
                  Expanded(
                    child: _AppearanceSegment(
                      label: label,
                      selected: useDarkTheme == modeValue,
                      onTap: () => onChanged(modeValue),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppearanceSegment extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _AppearanceSegment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      decoration: selected
          ? BoxDecoration(
              color: colorScheme.surfaceContainer,
              borderRadius: BorderRadius.circular(9),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            )
          : null,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DebugThemeResetFooter extends StatelessWidget {
  const _DebugThemeResetFooter();

  @override
  Widget build(BuildContext context) {
    final themeUnlock = ThemeUnlockContainer.of(context);
    if (themeUnlock == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: _SettingsCard(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: _DebugResetThemeUnlockTile(themeUnlock: themeUnlock),
      ),
    );
  }
}

class _WatchAdTrailing extends StatelessWidget {
  final ThemeUnlockContainerState themeUnlock;

  const _WatchAdTrailing({required this.themeUnlock});

  @override
  Widget build(BuildContext context) {
    if (themeUnlock.isShowingAd) {
      return const SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }

    if (!themeUnlock.isAdAvailable) {
      return Text(
        AppLocalizations.of(context)!.unavailableLabel,
        style: TextStyle(color: Theme.of(context).colorScheme.outline),
      );
    }

    return Icon(
      Icons.play_circle_fill_rounded,
      color: Theme.of(context).colorScheme.primary,
    );
  }
}
