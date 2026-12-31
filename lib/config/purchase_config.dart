/// Configuration for the Remove Ads in-app purchase (iOS App Store only).
///
/// Product ID must match App Store Connect exactly
/// (`Apps → Classic 15 Puzzle → Monetization → In-App Purchases`).
/// If StoreKit returns this ID in `notFoundIDs` / the UI shows Unavailable,
/// check the IAP **state** in ASC — Rejected / Missing Metadata products are
/// not returned by the store on device.
abstract final class PurchaseConfig {
  static const String removeAdsProductId =
      'com.appsbay.classic15Puzzle.remove_ads';
}
