import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Waha'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navScan.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get navScan;

  /// No description provided for @navCart.
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get navCart;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navStores.
  ///
  /// In en, this message translates to:
  /// **'Stores'**
  String get navStores;

  /// No description provided for @landingHeadline.
  ///
  /// In en, this message translates to:
  /// **'Scan your products to begin'**
  String get landingHeadline;

  /// No description provided for @landingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No account, no waiting — pick items off the shelf and scan.'**
  String get landingSubtitle;

  /// No description provided for @ctaStartScanning.
  ///
  /// In en, this message translates to:
  /// **'Start Scanning'**
  String get ctaStartScanning;

  /// No description provided for @ctaContinueShopping.
  ///
  /// In en, this message translates to:
  /// **'Continue Shopping'**
  String get ctaContinueShopping;

  /// No description provided for @cartTitle.
  ///
  /// In en, this message translates to:
  /// **'Current sale'**
  String get cartTitle;

  /// No description provided for @cartEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Start a sale'**
  String get cartEmptyTitle;

  /// No description provided for @cartEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Scan a barcode or tap a product.'**
  String get cartEmptySubtitle;

  /// No description provided for @cartSubtotal.
  ///
  /// In en, this message translates to:
  /// **'Subtotal'**
  String get cartSubtotal;

  /// No description provided for @cartTax.
  ///
  /// In en, this message translates to:
  /// **'Tax'**
  String get cartTax;

  /// No description provided for @cartDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get cartDiscount;

  /// No description provided for @cartOffer.
  ///
  /// In en, this message translates to:
  /// **'Offer'**
  String get cartOffer;

  /// No description provided for @cartZeroDueHint.
  ///
  /// In en, this message translates to:
  /// **'Add more items to benefit from the offer'**
  String get cartZeroDueHint;

  /// No description provided for @cartTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get cartTotal;

  /// No description provided for @checkoutButton.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get checkoutButton;

  /// No description provided for @devicePinDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Device Settings'**
  String get devicePinDialogTitle;

  /// No description provided for @devicePinSignedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as'**
  String get devicePinSignedInAs;

  /// No description provided for @devicePinLabel.
  ///
  /// In en, this message translates to:
  /// **'Enter device PIN'**
  String get devicePinLabel;

  /// No description provided for @devicePinIncorrect.
  ///
  /// In en, this message translates to:
  /// **'Incorrect PIN'**
  String get devicePinIncorrect;

  /// No description provided for @devicePinUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get devicePinUnlock;

  /// No description provided for @commonOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// No description provided for @scanFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan failed'**
  String get scanFailedTitle;

  /// No description provided for @scanNotFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'No product found for barcode {barcode}'**
  String scanNotFoundMessage(String barcode);

  /// No description provided for @scanNotSellableMessage.
  ///
  /// In en, this message translates to:
  /// **'This product is not available for sale right now.'**
  String get scanNotSellableMessage;

  /// No description provided for @scanFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Scan failed: {error}'**
  String scanFailedMessage(String error);

  /// No description provided for @scanBlockedUnpaidTitle.
  ///
  /// In en, this message translates to:
  /// **'Order not paid yet'**
  String get scanBlockedUnpaidTitle;

  /// No description provided for @scanBlockedUnpaidMessage.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t paid for this order yet. Please complete payment first.'**
  String get scanBlockedUnpaidMessage;

  /// No description provided for @settingsShowCartMenuKiosk.
  ///
  /// In en, this message translates to:
  /// **'Show cart menu in Kiosk mode'**
  String get settingsShowCartMenuKiosk;

  /// No description provided for @payButton.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get payButton;

  /// No description provided for @payRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry Payment'**
  String get payRetry;

  /// No description provided for @paymentDeclined.
  ///
  /// In en, this message translates to:
  /// **'Payment declined'**
  String get paymentDeclined;

  /// No description provided for @payNoMethods.
  ///
  /// In en, this message translates to:
  /// **'No payment methods available'**
  String get payNoMethods;

  /// No description provided for @payNoMethodsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Please contact support or try again later.'**
  String get payNoMethodsSubtitle;

  /// No description provided for @payAlreadyPaid.
  ///
  /// In en, this message translates to:
  /// **'Order Already Paid'**
  String get payAlreadyPaid;

  /// No description provided for @successPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get successPaid;

  /// No description provided for @successNewOrder.
  ///
  /// In en, this message translates to:
  /// **'New Order'**
  String get successNewOrder;

  /// No description provided for @successInvoiceQrLabel.
  ///
  /// In en, this message translates to:
  /// **'Scan to view your e-invoice'**
  String get successInvoiceQrLabel;

  /// No description provided for @receiptTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get receiptTitle;

  /// No description provided for @settingsAppMode.
  ///
  /// In en, this message translates to:
  /// **'App mode'**
  String get settingsAppMode;

  /// No description provided for @modeNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get modeNormal;

  /// No description provided for @modeKiosk.
  ///
  /// In en, this message translates to:
  /// **'Kiosk'**
  String get modeKiosk;

  /// No description provided for @modeShopping.
  ///
  /// In en, this message translates to:
  /// **'Shopping'**
  String get modeShopping;

  /// No description provided for @settingsKioskTimers.
  ///
  /// In en, this message translates to:
  /// **'Kiosk idle-recovery timers'**
  String get settingsKioskTimers;

  /// No description provided for @settingsSaveTimers.
  ///
  /// In en, this message translates to:
  /// **'Save Timers'**
  String get settingsSaveTimers;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @navBrowse.
  ///
  /// In en, this message translates to:
  /// **'Browse'**
  String get navBrowse;

  /// No description provided for @browseTitle.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get browseTitle;

  /// No description provided for @browseEmpty.
  ///
  /// In en, this message translates to:
  /// **'No products found for this store.'**
  String get browseEmpty;

  /// No description provided for @browseLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load products.'**
  String get browseLoadError;

  /// No description provided for @browseRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get browseRetry;

  /// No description provided for @browseLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load More'**
  String get browseLoadMore;

  /// No description provided for @productDetailAddToCart.
  ///
  /// In en, this message translates to:
  /// **'Add to Cart'**
  String get productDetailAddToCart;

  /// No description provided for @productDetailUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not currently available'**
  String get productDetailUnavailable;

  /// No description provided for @authUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get authUsername;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authRegisterTitle.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get authRegisterTitle;

  /// No description provided for @authLoginTitle.
  ///
  /// In en, this message translates to:
  /// **'Log In'**
  String get authLoginTitle;

  /// No description provided for @authRegisterCta.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get authRegisterCta;

  /// No description provided for @authLoginCta.
  ///
  /// In en, this message translates to:
  /// **'Log In'**
  String get authLoginCta;

  /// No description provided for @authSwitchToLogin.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Log in'**
  String get authSwitchToLogin;

  /// No description provided for @authSwitchToRegister.
  ///
  /// In en, this message translates to:
  /// **'New here? Create an account'**
  String get authSwitchToRegister;

  /// No description provided for @authRequiredError.
  ///
  /// In en, this message translates to:
  /// **'Username and password are required'**
  String get authRequiredError;

  /// No description provided for @authPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone Number'**
  String get authPhoneLabel;

  /// No description provided for @authSendOtp.
  ///
  /// In en, this message translates to:
  /// **'Send OTP'**
  String get authSendOtp;

  /// No description provided for @authAdminLogin.
  ///
  /// In en, this message translates to:
  /// **'Admin Login'**
  String get authAdminLogin;

  /// No description provided for @authDeviceLogin.
  ///
  /// In en, this message translates to:
  /// **'Device Login'**
  String get authDeviceLogin;

  /// No description provided for @authPinCode.
  ///
  /// In en, this message translates to:
  /// **'PIN'**
  String get authPinCode;

  /// No description provided for @authDeviceLoginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with this device\'s kiosk account'**
  String get authDeviceLoginSubtitle;

  /// No description provided for @stores.
  ///
  /// In en, this message translates to:
  /// **'Stores'**
  String get stores;

  /// No description provided for @storePickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a Store'**
  String get storePickerTitle;

  /// No description provided for @storePickerEmpty.
  ///
  /// In en, this message translates to:
  /// **'No stores available'**
  String get storePickerEmpty;

  /// No description provided for @storePickerSetDefault.
  ///
  /// In en, this message translates to:
  /// **'Set as Default Store'**
  String get storePickerSetDefault;

  /// No description provided for @storePickerDefaultSetSuffix.
  ///
  /// In en, this message translates to:
  /// **'set as default store'**
  String get storePickerDefaultSetSuffix;

  /// No description provided for @storePickerGoToStore.
  ///
  /// In en, this message translates to:
  /// **'Go to Store'**
  String get storePickerGoToStore;

  /// No description provided for @storePickerMakeDefault.
  ///
  /// In en, this message translates to:
  /// **'Make Default'**
  String get storePickerMakeDefault;

  /// No description provided for @storePickerIsDefault.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get storePickerIsDefault;

  /// No description provided for @storePickerCurrentStore.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get storePickerCurrentStore;

  /// No description provided for @storePickerRefreshStore.
  ///
  /// In en, this message translates to:
  /// **'Refresh Store'**
  String get storePickerRefreshStore;

  /// No description provided for @storePickerRefreshed.
  ///
  /// In en, this message translates to:
  /// **'Store refreshed'**
  String get storePickerRefreshed;

  /// No description provided for @profileLoggedInPrefix.
  ///
  /// In en, this message translates to:
  /// **'Logged in as'**
  String get profileLoggedInPrefix;

  /// No description provided for @profileGuestMessage.
  ///
  /// In en, this message translates to:
  /// **'Not logged in — guest checkout still works.'**
  String get profileGuestMessage;

  /// No description provided for @sessionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Active sessions'**
  String get sessionsTitle;

  /// No description provided for @sessionsThisDevice.
  ///
  /// In en, this message translates to:
  /// **'This device'**
  String get sessionsThisDevice;

  /// No description provided for @sessionsSignOutOthers.
  ///
  /// In en, this message translates to:
  /// **'Sign out other devices'**
  String get sessionsSignOutOthers;

  /// No description provided for @sessionsSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get sessionsSignOut;

  /// No description provided for @sessionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No sessions found'**
  String get sessionsEmpty;

  /// No description provided for @sessionsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not available on this server yet'**
  String get sessionsUnavailable;

  /// No description provided for @sessionsLastSeen.
  ///
  /// In en, this message translates to:
  /// **'Last active {when}'**
  String sessionsLastSeen(String when);

  /// No description provided for @sessionsOthersDone.
  ///
  /// In en, this message translates to:
  /// **'Other devices signed out'**
  String get sessionsOthersDone;

  /// No description provided for @profileLogout.
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get profileLogout;

  /// No description provided for @profileLogin.
  ///
  /// In en, this message translates to:
  /// **'Log In'**
  String get profileLogin;

  /// No description provided for @profileRegister.
  ///
  /// In en, this message translates to:
  /// **'Register'**
  String get profileRegister;

  /// No description provided for @profileChangeStore.
  ///
  /// In en, this message translates to:
  /// **'Change Store'**
  String get profileChangeStore;

  /// No description provided for @profileNoStoreSelected.
  ///
  /// In en, this message translates to:
  /// **'No store selected'**
  String get profileNoStoreSelected;

  /// No description provided for @navOrders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get navOrders;

  /// No description provided for @navSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get navSearch;

  /// No description provided for @navCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get navCategories;

  /// No description provided for @ordersTitle.
  ///
  /// In en, this message translates to:
  /// **'My Orders'**
  String get ordersTitle;

  /// No description provided for @ordersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No orders yet.'**
  String get ordersEmpty;

  /// No description provided for @ordersLoginPrompt.
  ///
  /// In en, this message translates to:
  /// **'Log in to view your order history.'**
  String get ordersLoginPrompt;

  /// No description provided for @searchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchTitle;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search products…'**
  String get searchHint;

  /// No description provided for @searchComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Search is coming soon.'**
  String get searchComingSoon;

  /// No description provided for @categoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categoriesTitle;

  /// No description provided for @categoriesComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Categories are coming soon.'**
  String get categoriesComingSoon;

  /// No description provided for @viewCart.
  ///
  /// In en, this message translates to:
  /// **'View Cart'**
  String get viewCart;

  /// No description provided for @homeSearchHint.
  ///
  /// In en, this message translates to:
  /// **'What are you looking for?'**
  String get homeSearchHint;

  /// No description provided for @homeProducts.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get homeProducts;

  /// No description provided for @checkoutCreating.
  ///
  /// In en, this message translates to:
  /// **'Creating your order…'**
  String get checkoutCreating;

  /// No description provided for @checkoutSelectPayment.
  ///
  /// In en, this message translates to:
  /// **'Select Payment Method'**
  String get checkoutSelectPayment;

  /// No description provided for @checkoutOrderSummary.
  ///
  /// In en, this message translates to:
  /// **'Order Summary'**
  String get checkoutOrderSummary;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @recentlyAdded.
  ///
  /// In en, this message translates to:
  /// **'Recently Added'**
  String get recentlyAdded;

  /// No description provided for @invoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Invoice'**
  String get invoiceTitle;

  /// No description provided for @invoicePaid.
  ///
  /// In en, this message translates to:
  /// **'PAID'**
  String get invoicePaid;

  /// No description provided for @invoiceUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get invoiceUnpaid;

  /// No description provided for @invoicePending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get invoicePending;

  /// No description provided for @invoiceCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get invoiceCancelled;

  /// No description provided for @invoicePaidVia.
  ///
  /// In en, this message translates to:
  /// **'Paid via {method}'**
  String invoicePaidVia(String method);

  /// No description provided for @invoiceSelectPayment.
  ///
  /// In en, this message translates to:
  /// **'Select Payment Method'**
  String get invoiceSelectPayment;

  /// No description provided for @invoiceDownloadPdf.
  ///
  /// In en, this message translates to:
  /// **'Download Invoice'**
  String get invoiceDownloadPdf;

  /// No description provided for @invoiceDetails.
  ///
  /// In en, this message translates to:
  /// **'Invoice Details'**
  String get invoiceDetails;

  /// No description provided for @invoiceItems.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get invoiceItems;

  /// No description provided for @invoiceRef.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get invoiceRef;

  /// No description provided for @invoiceDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get invoiceDate;

  /// No description provided for @invoiceStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get invoiceStatusLabel;

  /// No description provided for @invoiceOrderNum.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get invoiceOrderNum;

  /// No description provided for @invoiceNewOrder.
  ///
  /// In en, this message translates to:
  /// **'New Order'**
  String get invoiceNewOrder;

  /// No description provided for @invoiceQrHint.
  ///
  /// In en, this message translates to:
  /// **'Scan to open invoice on your phone'**
  String get invoiceQrHint;

  /// No description provided for @invoiceClosingSoon.
  ///
  /// In en, this message translates to:
  /// **'Screen closing in'**
  String get invoiceClosingSoon;

  /// No description provided for @payConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm Payment'**
  String get payConfirm;

  /// No description provided for @payProcessing.
  ///
  /// In en, this message translates to:
  /// **'Processing payment…'**
  String get payProcessing;

  /// No description provided for @payWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for payment confirmation…'**
  String get payWaiting;

  /// No description provided for @payCheckNow.
  ///
  /// In en, this message translates to:
  /// **'I\'ve paid — Check Now'**
  String get payCheckNow;

  /// No description provided for @payOpenedBrowser.
  ///
  /// In en, this message translates to:
  /// **'Complete payment in the browser tab that just opened.'**
  String get payOpenedBrowser;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @shareInvoice.
  ///
  /// In en, this message translates to:
  /// **'Share Invoice'**
  String get shareInvoice;

  /// No description provided for @shareCopyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy Link'**
  String get shareCopyLink;

  /// No description provided for @shareLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied to clipboard'**
  String get shareLinkCopied;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @perUnit.
  ///
  /// In en, this message translates to:
  /// **'per unit'**
  String get perUnit;

  /// No description provided for @kioskIdleTitle.
  ///
  /// In en, this message translates to:
  /// **'Are you still there?'**
  String get kioskIdleTitle;

  /// No description provided for @kioskIdleBeforeBody.
  ///
  /// In en, this message translates to:
  /// **'Your session will reset in {seconds} seconds.'**
  String kioskIdleBeforeBody(int seconds);

  /// No description provided for @kioskIdleAfterBody.
  ///
  /// In en, this message translates to:
  /// **'This screen will close in {seconds} seconds.'**
  String kioskIdleAfterBody(int seconds);

  /// No description provided for @kioskIdleContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get kioskIdleContinue;

  /// No description provided for @kioskIdleNewOrder.
  ///
  /// In en, this message translates to:
  /// **'Start New Order'**
  String get kioskIdleNewOrder;

  /// No description provided for @kioskPaidTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment Received'**
  String get kioskPaidTitle;

  /// No description provided for @kioskPaidScanHint.
  ///
  /// In en, this message translates to:
  /// **'Scan to open your e-invoice'**
  String get kioskPaidScanHint;

  /// No description provided for @kioskPaidClosingIn.
  ///
  /// In en, this message translates to:
  /// **'Screen closes in {seconds} s'**
  String kioskPaidClosingIn(int seconds);

  /// No description provided for @kioskPaidResetTimer.
  ///
  /// In en, this message translates to:
  /// **'Give me more time'**
  String get kioskPaidResetTimer;

  /// No description provided for @kioskPaidNewOrder.
  ///
  /// In en, this message translates to:
  /// **'New Order'**
  String get kioskPaidNewOrder;

  /// No description provided for @terminalTitle.
  ///
  /// In en, this message translates to:
  /// **'Card Terminal'**
  String get terminalTitle;

  /// No description provided for @terminalConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting to terminal…'**
  String get terminalConnecting;

  /// No description provided for @terminalNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Terminal not connected — check the USB cable.'**
  String get terminalNotConnected;

  /// No description provided for @terminalSwipeCard.
  ///
  /// In en, this message translates to:
  /// **'Tap or swipe your card on the terminal'**
  String get terminalSwipeCard;

  /// No description provided for @terminalPreviousPaymentPending.
  ///
  /// In en, this message translates to:
  /// **'Getting the terminal ready. Please wait {seconds} seconds…'**
  String terminalPreviousPaymentPending(int seconds);

  /// No description provided for @terminalNotReady.
  ///
  /// In en, this message translates to:
  /// **'The card terminal is not ready. Please try again in a moment or ask staff for help.'**
  String get terminalNotReady;

  /// No description provided for @autoRestartMessage.
  ///
  /// In en, this message translates to:
  /// **'Restarting in {seconds} s'**
  String autoRestartMessage(int seconds);

  /// No description provided for @autoRestartNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get autoRestartNotNow;

  /// No description provided for @autoRestartNow.
  ///
  /// In en, this message translates to:
  /// **'Restart now'**
  String get autoRestartNow;

  /// No description provided for @terminalBusyTryLater.
  ///
  /// In en, this message translates to:
  /// **'The card terminal is not ready. Please try again in {seconds} seconds.'**
  String terminalBusyTryLater(int seconds);

  /// No description provided for @terminalSessionStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to start session: {error}'**
  String terminalSessionStartFailed(String error);

  /// No description provided for @terminalApprovedNotRecorded.
  ///
  /// In en, this message translates to:
  /// **'Approved on the terminal but could not be recorded ({error}) — do not retry, contact support.'**
  String terminalApprovedNotRecorded(String error);

  /// No description provided for @terminalPaymentFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment Failed'**
  String get terminalPaymentFailedTitle;

  /// No description provided for @terminalClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get terminalClose;

  /// No description provided for @invoiceDueLabel.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get invoiceDueLabel;

  /// No description provided for @adminPaymentMethods.
  ///
  /// In en, this message translates to:
  /// **'Payment Methods'**
  String get adminPaymentMethods;

  /// No description provided for @adminPaymentMethodsHint.
  ///
  /// In en, this message translates to:
  /// **'Enable or disable payment methods for this store.'**
  String get adminPaymentMethodsHint;

  /// No description provided for @adminPaymentMethodsSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get adminPaymentMethodsSaving;

  /// No description provided for @mobilePaymentScanHint.
  ///
  /// In en, this message translates to:
  /// **'Scan to pay from your phone'**
  String get mobilePaymentScanHint;

  /// No description provided for @mobilePaymentPolling.
  ///
  /// In en, this message translates to:
  /// **'Waiting for payment…'**
  String get mobilePaymentPolling;

  /// No description provided for @qrPayTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan to Pay'**
  String get qrPayTitle;

  /// No description provided for @qrPayInstruction.
  ///
  /// In en, this message translates to:
  /// **'Scan the QR code with your phone to complete payment.'**
  String get qrPayInstruction;

  /// No description provided for @qrPayWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for payment…'**
  String get qrPayWaiting;

  /// No description provided for @qrPayExpired.
  ///
  /// In en, this message translates to:
  /// **'Payment link expired'**
  String get qrPayExpired;

  /// No description provided for @qrPayExpiredBody.
  ///
  /// In en, this message translates to:
  /// **'The QR code has expired. Please go back and try again.'**
  String get qrPayExpiredBody;

  /// No description provided for @qrPayConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Payment confirmed'**
  String get qrPayConfirmed;

  /// No description provided for @qrPayCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get qrPayCancel;

  /// No description provided for @qrPayGoBack.
  ///
  /// In en, this message translates to:
  /// **'Go Back'**
  String get qrPayGoBack;

  /// No description provided for @qrPayCancelConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel this payment and go back?'**
  String get qrPayCancelConfirm;

  /// No description provided for @qrPayCancelContinue.
  ///
  /// In en, this message translates to:
  /// **'Keep Waiting'**
  String get qrPayCancelContinue;

  /// No description provided for @qrPayExpiresIn.
  ///
  /// In en, this message translates to:
  /// **'Expires in {minutes}:{seconds}'**
  String qrPayExpiresIn(String minutes, String seconds);

  /// No description provided for @couponButtonTooltip.
  ///
  /// In en, this message translates to:
  /// **'Coupon'**
  String get couponButtonTooltip;

  /// No description provided for @couponSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Have a coupon?'**
  String get couponSheetTitle;

  /// No description provided for @couponCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Coupon code'**
  String get couponCodeHint;

  /// No description provided for @couponApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get couponApply;

  /// No description provided for @couponRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove coupon'**
  String get couponRemove;

  /// No description provided for @couponRowLabel.
  ///
  /// In en, this message translates to:
  /// **'Coupon'**
  String get couponRowLabel;

  /// No description provided for @couponAppliedMessage.
  ///
  /// In en, this message translates to:
  /// **'Coupon applied'**
  String get couponAppliedMessage;

  /// No description provided for @clearCartTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear cart'**
  String get clearCartTooltip;

  /// No description provided for @couponErrNotFound.
  ///
  /// In en, this message translates to:
  /// **'This coupon code is not valid.'**
  String get couponErrNotFound;

  /// No description provided for @couponErrDisabled.
  ///
  /// In en, this message translates to:
  /// **'This coupon is not active.'**
  String get couponErrDisabled;

  /// No description provided for @couponErrNotYetValid.
  ///
  /// In en, this message translates to:
  /// **'This coupon is not valid yet.'**
  String get couponErrNotYetValid;

  /// No description provided for @couponErrExpired.
  ///
  /// In en, this message translates to:
  /// **'This coupon has expired.'**
  String get couponErrExpired;

  /// No description provided for @couponErrWrongStore.
  ///
  /// In en, this message translates to:
  /// **'This coupon is not valid in this store.'**
  String get couponErrWrongStore;

  /// No description provided for @couponErrUsageLimit.
  ///
  /// In en, this message translates to:
  /// **'This coupon has reached its usage limit.'**
  String get couponErrUsageLimit;

  /// No description provided for @couponErrUserLimit.
  ///
  /// In en, this message translates to:
  /// **'You have already used this coupon the maximum number of times.'**
  String get couponErrUserLimit;

  /// No description provided for @couponErrAmountExhausted.
  ///
  /// In en, this message translates to:
  /// **'This coupon has no discount left.'**
  String get couponErrAmountExhausted;

  /// No description provided for @couponErrMinimumOrder.
  ///
  /// In en, this message translates to:
  /// **'Your cart is below the minimum amount for this coupon.'**
  String get couponErrMinimumOrder;

  /// No description provided for @couponErrNotCombinable.
  ///
  /// In en, this message translates to:
  /// **'This coupon cannot be combined with the offers already applied.'**
  String get couponErrNotCombinable;

  /// No description provided for @couponErrNotApplicable.
  ///
  /// In en, this message translates to:
  /// **'No item in your cart qualifies for this coupon.'**
  String get couponErrNotApplicable;

  /// No description provided for @couponErrTotalNotPositive.
  ///
  /// In en, this message translates to:
  /// **'The total after the coupon must be more than zero.'**
  String get couponErrTotalNotPositive;

  /// No description provided for @couponErrGeneric.
  ///
  /// In en, this message translates to:
  /// **'The coupon could not be applied.'**
  String get couponErrGeneric;

  /// No description provided for @priceIncVat.
  ///
  /// In en, this message translates to:
  /// **'inc VAT'**
  String get priceIncVat;

  /// No description provided for @priceExcVat.
  ///
  /// In en, this message translates to:
  /// **'exc VAT'**
  String get priceExcVat;

  /// No description provided for @couponScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan coupon code'**
  String get couponScanTitle;

  /// No description provided for @couponScanTooltip.
  ///
  /// In en, this message translates to:
  /// **'Scan with camera'**
  String get couponScanTooltip;

  /// No description provided for @cartCheckoutButton.
  ///
  /// In en, this message translates to:
  /// **'Checkout'**
  String get cartCheckoutButton;

  /// No description provided for @checkoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Checkout'**
  String get checkoutTitle;

  /// No description provided for @checkoutDeliveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delivery method'**
  String get checkoutDeliveryTitle;

  /// No description provided for @shipPickup.
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get shipPickup;

  /// No description provided for @shipPickupHint.
  ///
  /// In en, this message translates to:
  /// **'Collect your order at the branch'**
  String get shipPickupHint;

  /// No description provided for @shipFree.
  ///
  /// In en, this message translates to:
  /// **'Free delivery'**
  String get shipFree;

  /// No description provided for @shipFreeHint.
  ///
  /// In en, this message translates to:
  /// **'Delivered to your address'**
  String get shipFreeHint;

  /// No description provided for @shipAddressRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose an address first'**
  String get shipAddressRequired;

  /// No description provided for @shipNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Not available for this order'**
  String get shipNotAvailable;

  /// No description provided for @shipUnavailableNotice.
  ///
  /// In en, this message translates to:
  /// **'Delivery options are not available. Please sign in again.'**
  String get shipUnavailableNotice;

  /// No description provided for @shipLabel.
  ///
  /// In en, this message translates to:
  /// **'Shipping'**
  String get shipLabel;

  /// No description provided for @shipFreeAmount.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get shipFreeAmount;

  /// No description provided for @checkoutAddressTitle.
  ///
  /// In en, this message translates to:
  /// **'Delivery address'**
  String get checkoutAddressTitle;

  /// No description provided for @checkoutNoAddress.
  ///
  /// In en, this message translates to:
  /// **'No address selected'**
  String get checkoutNoAddress;

  /// No description provided for @checkoutChangeAddress.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get checkoutChangeAddress;

  /// No description provided for @checkoutAddAddress.
  ///
  /// In en, this message translates to:
  /// **'Add address'**
  String get checkoutAddAddress;

  /// No description provided for @checkoutPlaceOrder.
  ///
  /// In en, this message translates to:
  /// **'Place order'**
  String get checkoutPlaceOrder;

  /// No description provided for @shipErrNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Delivery is not available for this address or order.'**
  String get shipErrNotAvailable;

  /// No description provided for @addressesTitle.
  ///
  /// In en, this message translates to:
  /// **'My addresses'**
  String get addressesTitle;

  /// No description provided for @addressesEmpty.
  ///
  /// In en, this message translates to:
  /// **'You have no saved addresses yet.'**
  String get addressesEmpty;

  /// No description provided for @addressDefaultChip.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get addressDefaultChip;

  /// No description provided for @addressMakeDefault.
  ///
  /// In en, this message translates to:
  /// **'Make default'**
  String get addressMakeDefault;

  /// No description provided for @addressEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get addressEdit;

  /// No description provided for @addressDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get addressDelete;

  /// No description provided for @addressDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this address?'**
  String get addressDeleteConfirm;

  /// No description provided for @addressNew.
  ///
  /// In en, this message translates to:
  /// **'New address'**
  String get addressNew;

  /// No description provided for @addressEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit address'**
  String get addressEditTitle;

  /// No description provided for @addressSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get addressSave;

  /// No description provided for @addressFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Label (Home, Work…)'**
  String get addressFieldLabel;

  /// No description provided for @addressFieldRecipient.
  ///
  /// In en, this message translates to:
  /// **'Recipient name'**
  String get addressFieldRecipient;

  /// No description provided for @addressFieldPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get addressFieldPhone;

  /// No description provided for @addressFieldBuilding.
  ///
  /// In en, this message translates to:
  /// **'Building number'**
  String get addressFieldBuilding;

  /// No description provided for @addressFieldStreet.
  ///
  /// In en, this message translates to:
  /// **'Street'**
  String get addressFieldStreet;

  /// No description provided for @addressFieldSecondary.
  ///
  /// In en, this message translates to:
  /// **'Additional number'**
  String get addressFieldSecondary;

  /// No description provided for @addressFieldDistrict.
  ///
  /// In en, this message translates to:
  /// **'District'**
  String get addressFieldDistrict;

  /// No description provided for @addressFieldCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get addressFieldCity;

  /// No description provided for @addressFieldPostal.
  ///
  /// In en, this message translates to:
  /// **'Postal code'**
  String get addressFieldPostal;

  /// No description provided for @addressFieldNotes.
  ///
  /// In en, this message translates to:
  /// **'Additional information'**
  String get addressFieldNotes;

  /// No description provided for @addressFieldDefault.
  ///
  /// In en, this message translates to:
  /// **'Make this my default address'**
  String get addressFieldDefault;

  /// No description provided for @addressRequiredField.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get addressRequiredField;

  /// No description provided for @addressInvalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number'**
  String get addressInvalidPhone;

  /// No description provided for @addressLimitReached.
  ///
  /// In en, this message translates to:
  /// **'You have reached the maximum number of addresses.'**
  String get addressLimitReached;

  /// No description provided for @invoiceDeliveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get invoiceDeliveryTitle;

  /// No description provided for @invoiceDeliveryAddress.
  ///
  /// In en, this message translates to:
  /// **'Delivery address'**
  String get invoiceDeliveryAddress;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @sessionStartingTitle.
  ///
  /// In en, this message translates to:
  /// **'Starting your session…'**
  String get sessionStartingTitle;

  /// No description provided for @sessionStartingHint.
  ///
  /// In en, this message translates to:
  /// **'We could not create your session yet. Trying again.'**
  String get sessionStartingHint;

  /// No description provided for @sessionRetry.
  ///
  /// In en, this message translates to:
  /// **'Try now'**
  String get sessionRetry;

  /// No description provided for @cashierLoginTitle.
  ///
  /// In en, this message translates to:
  /// **'Cashier sign-in'**
  String get cashierLoginTitle;

  /// No description provided for @cashierLoginRequired.
  ///
  /// In en, this message translates to:
  /// **'Username and PIN are required'**
  String get cashierLoginRequired;

  /// No description provided for @cashierSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get cashierSignIn;

  /// No description provided for @cashierSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get cashierSignOut;

  /// No description provided for @terminalNotSetUp.
  ///
  /// In en, this message translates to:
  /// **'This terminal is not set up yet. Open Settings and enter the terminal and organization numbers.'**
  String get terminalNotSetUp;

  /// No description provided for @terminalSummary.
  ///
  /// In en, this message translates to:
  /// **'Terminal {terminalId}'**
  String terminalSummary(int terminalId);

  /// No description provided for @terminalSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Terminal setup'**
  String get terminalSetupTitle;

  /// No description provided for @terminalIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Terminal number'**
  String get terminalIdLabel;

  /// No description provided for @organizationIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Organization number'**
  String get organizationIdLabel;

  /// No description provided for @terminalSave.
  ///
  /// In en, this message translates to:
  /// **'Save terminal'**
  String get terminalSave;

  /// No description provided for @terminalSaved.
  ///
  /// In en, this message translates to:
  /// **'Terminal saved'**
  String get terminalSaved;

  /// No description provided for @terminalInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter whole numbers for both fields'**
  String get terminalInvalid;

  /// No description provided for @terminalSetupHint.
  ///
  /// In en, this message translates to:
  /// **'Ask your administrator for these numbers. The terminal is this device; the cashier signs in separately.'**
  String get terminalSetupHint;

  /// No description provided for @saleEnterBarcode.
  ///
  /// In en, this message translates to:
  /// **'Enter barcode'**
  String get saleEnterBarcode;

  /// No description provided for @saleAddCode.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get saleAddCode;

  /// No description provided for @saleQuantityTitle.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get saleQuantityTitle;

  /// No description provided for @saleQuantitySet.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get saleQuantitySet;

  /// No description provided for @saleQuantityInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number from 1 to 9999'**
  String get saleQuantityInvalid;

  /// No description provided for @saleItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} items'**
  String saleItemsCount(int count);

  /// No description provided for @cashTitle.
  ///
  /// In en, this message translates to:
  /// **'Cash payment'**
  String get cashTitle;

  /// No description provided for @cashTotalDue.
  ///
  /// In en, this message translates to:
  /// **'Total due'**
  String get cashTotalDue;

  /// No description provided for @cashReceived.
  ///
  /// In en, this message translates to:
  /// **'Cash received'**
  String get cashReceived;

  /// No description provided for @cashChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get cashChange;

  /// No description provided for @cashExact.
  ///
  /// In en, this message translates to:
  /// **'Exact'**
  String get cashExact;

  /// No description provided for @cashConfirm.
  ///
  /// In en, this message translates to:
  /// **'Take payment'**
  String get cashConfirm;

  /// No description provided for @cashShort.
  ///
  /// In en, this message translates to:
  /// **'Less than the total'**
  String get cashShort;

  /// No description provided for @cashChangeDueTitle.
  ///
  /// In en, this message translates to:
  /// **'Change due'**
  String get cashChangeDueTitle;

  /// No description provided for @cashChangeDueBody.
  ///
  /// In en, this message translates to:
  /// **'Give the customer {amount}'**
  String cashChangeDueBody(String amount);

  /// No description provided for @shiftTitle.
  ///
  /// In en, this message translates to:
  /// **'Shift'**
  String get shiftTitle;

  /// No description provided for @shiftNoPermission.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to work the cash drawer.'**
  String get shiftNoPermission;

  /// No description provided for @shiftNoneOpen.
  ///
  /// In en, this message translates to:
  /// **'No shift is open on this terminal'**
  String get shiftNoneOpen;

  /// No description provided for @shiftOpenButton.
  ///
  /// In en, this message translates to:
  /// **'Open shift'**
  String get shiftOpenButton;

  /// No description provided for @shiftOpeningFloat.
  ///
  /// In en, this message translates to:
  /// **'Opening cash in the drawer'**
  String get shiftOpeningFloat;

  /// No description provided for @shiftOpenedBy.
  ///
  /// In en, this message translates to:
  /// **'Opened by {name}'**
  String shiftOpenedBy(String name);

  /// No description provided for @shiftOtherCashier.
  ///
  /// In en, this message translates to:
  /// **'This shift belongs to {name}. Ask a manager to close it.'**
  String shiftOtherCashier(String name);

  /// No description provided for @shiftCashSales.
  ///
  /// In en, this message translates to:
  /// **'Cash sales'**
  String get shiftCashSales;

  /// No description provided for @shiftRefunds.
  ///
  /// In en, this message translates to:
  /// **'Cash refunds'**
  String get shiftRefunds;

  /// No description provided for @shiftPaidIn.
  ///
  /// In en, this message translates to:
  /// **'Cash put in'**
  String get shiftPaidIn;

  /// No description provided for @shiftPaidOut.
  ///
  /// In en, this message translates to:
  /// **'Cash taken out'**
  String get shiftPaidOut;

  /// No description provided for @shiftExpected.
  ///
  /// In en, this message translates to:
  /// **'Expected in the drawer'**
  String get shiftExpected;

  /// No description provided for @shiftCashIn.
  ///
  /// In en, this message translates to:
  /// **'Put cash in'**
  String get shiftCashIn;

  /// No description provided for @shiftCashOut.
  ///
  /// In en, this message translates to:
  /// **'Take cash out'**
  String get shiftCashOut;

  /// No description provided for @shiftAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get shiftAmount;

  /// No description provided for @shiftReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get shiftReason;

  /// No description provided for @shiftCloseButton.
  ///
  /// In en, this message translates to:
  /// **'Close shift'**
  String get shiftCloseButton;

  /// No description provided for @shiftCountedCash.
  ///
  /// In en, this message translates to:
  /// **'Cash counted in the drawer'**
  String get shiftCountedCash;

  /// No description provided for @shiftNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get shiftNote;

  /// No description provided for @shiftClosedTitle.
  ///
  /// In en, this message translates to:
  /// **'Shift closed'**
  String get shiftClosedTitle;

  /// No description provided for @shiftCounted.
  ///
  /// In en, this message translates to:
  /// **'Counted'**
  String get shiftCounted;

  /// No description provided for @shiftDifference.
  ///
  /// In en, this message translates to:
  /// **'Difference'**
  String get shiftDifference;

  /// No description provided for @shiftShort.
  ///
  /// In en, this message translates to:
  /// **'Short by {amount}'**
  String shiftShort(String amount);

  /// No description provided for @shiftOver.
  ///
  /// In en, this message translates to:
  /// **'Over by {amount}'**
  String shiftOver(String amount);

  /// No description provided for @shiftMatch.
  ///
  /// In en, this message translates to:
  /// **'Matches exactly'**
  String get shiftMatch;

  /// No description provided for @shiftBannerNone.
  ///
  /// In en, this message translates to:
  /// **'No shift is open'**
  String get shiftBannerNone;

  /// No description provided for @shiftStillOpenTitle.
  ///
  /// In en, this message translates to:
  /// **'Your shift is still open'**
  String get shiftStillOpenTitle;

  /// No description provided for @shiftStillOpenBody.
  ///
  /// In en, this message translates to:
  /// **'Sign out without closing it?'**
  String get shiftStillOpenBody;

  /// No description provided for @shiftSignOutAnyway.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get shiftSignOutAnyway;

  /// No description provided for @shiftInvalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount'**
  String get shiftInvalidAmount;

  /// No description provided for @shiftReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a reason'**
  String get shiftReasonRequired;

  /// No description provided for @shiftMovementsTitle.
  ///
  /// In en, this message translates to:
  /// **'Cash movements'**
  String get shiftMovementsTitle;

  /// No description provided for @shiftDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get shiftDone;

  /// No description provided for @shiftNeededToSell.
  ///
  /// In en, this message translates to:
  /// **'Open a shift to sell'**
  String get shiftNeededToSell;

  /// No description provided for @payLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave payment?'**
  String get payLeaveTitle;

  /// No description provided for @payLeaveBody.
  ///
  /// In en, this message translates to:
  /// **'This sale is not paid yet. Going back cancels the unpaid order and puts the items back in the cart.'**
  String get payLeaveBody;

  /// No description provided for @payLeaveStay.
  ///
  /// In en, this message translates to:
  /// **'Stay'**
  String get payLeaveStay;

  /// No description provided for @payLeaveBack.
  ///
  /// In en, this message translates to:
  /// **'Back to cart'**
  String get payLeaveBack;

  /// No description provided for @payLeaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not cancel the order. Check the connection and try again.'**
  String get payLeaveFailed;

  /// No description provided for @payLeaveAlreadyPaid.
  ///
  /// In en, this message translates to:
  /// **'This order has just been paid, so it cannot be cancelled.'**
  String get payLeaveAlreadyPaid;

  /// No description provided for @payUnknownTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment not confirmed'**
  String get payUnknownTitle;

  /// No description provided for @payUnknownBody.
  ///
  /// In en, this message translates to:
  /// **'The connection dropped, so we could not tell whether the payment went through. Check again before taking money again.'**
  String get payUnknownBody;

  /// No description provided for @payCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get payCheckAgain;

  /// No description provided for @payChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking the payment…'**
  String get payChecking;

  /// No description provided for @payConfirmedLate.
  ///
  /// In en, this message translates to:
  /// **'The payment went through.'**
  String get payConfirmedLate;

  /// No description provided for @paidWith.
  ///
  /// In en, this message translates to:
  /// **'Paid with {method}'**
  String paidWith(String method);

  /// No description provided for @paidChangeGiven.
  ///
  /// In en, this message translates to:
  /// **'Change given'**
  String get paidChangeGiven;

  /// No description provided for @invoiceView.
  ///
  /// In en, this message translates to:
  /// **'View invoice'**
  String get invoiceView;

  /// No description provided for @returnsTitle.
  ///
  /// In en, this message translates to:
  /// **'Customer return'**
  String get returnsTitle;

  /// No description provided for @returnsFindHint.
  ///
  /// In en, this message translates to:
  /// **'Scan the receipt code or type the invoice number'**
  String get returnsFindHint;

  /// No description provided for @returnsFind.
  ///
  /// In en, this message translates to:
  /// **'Find'**
  String get returnsFind;

  /// No description provided for @returnsNotFound.
  ///
  /// In en, this message translates to:
  /// **'No such invoice was found.'**
  String get returnsNotFound;

  /// No description provided for @returnsNoSearchRights.
  ///
  /// In en, this message translates to:
  /// **'You cannot search by invoice number. Scan the code on the receipt instead.'**
  String get returnsNoSearchRights;

  /// No description provided for @returnsPickInvoice.
  ///
  /// In en, this message translates to:
  /// **'Choose the invoice'**
  String get returnsPickInvoice;

  /// No description provided for @returnsNotPaid.
  ///
  /// In en, this message translates to:
  /// **'Only a paid order can be returned.'**
  String get returnsNotPaid;

  /// No description provided for @returnsNothingLeft.
  ///
  /// In en, this message translates to:
  /// **'Nothing is left to return on this order.'**
  String get returnsNothingLeft;

  /// No description provided for @returnsAlready.
  ///
  /// In en, this message translates to:
  /// **'Returned already: {qty}'**
  String returnsAlready(String qty);

  /// No description provided for @returnsReturnable.
  ///
  /// In en, this message translates to:
  /// **'Can return: {qty}'**
  String returnsReturnable(String qty);

  /// No description provided for @returnsRestock.
  ///
  /// In en, this message translates to:
  /// **'Put back in stock'**
  String get returnsRestock;

  /// No description provided for @returnsReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get returnsReason;

  /// No description provided for @returnsNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get returnsNote;

  /// No description provided for @returnsRefundCash.
  ///
  /// In en, this message translates to:
  /// **'Refunded in cash'**
  String get returnsRefundCash;

  /// No description provided for @returnsRefundOriginal.
  ///
  /// In en, this message translates to:
  /// **'Refunded to the original payment (card or online)'**
  String get returnsRefundOriginal;

  /// No description provided for @returnsAbout.
  ///
  /// In en, this message translates to:
  /// **'About {amount}'**
  String returnsAbout(String amount);

  /// No description provided for @returnsRefundButton.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get returnsRefundButton;

  /// No description provided for @returnsConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Take this return?'**
  String get returnsConfirmTitle;

  /// No description provided for @returnsConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Refund about {amount} for {count} item(s).'**
  String returnsConfirmBody(String amount, int count);

  /// No description provided for @returnsNothingSelected.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one item to return.'**
  String get returnsNothingSelected;

  /// No description provided for @returnsDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Return recorded'**
  String get returnsDoneTitle;

  /// No description provided for @returnsCreditNote.
  ///
  /// In en, this message translates to:
  /// **'Credit note {number}'**
  String returnsCreditNote(String number);

  /// No description provided for @returnsGiveCash.
  ///
  /// In en, this message translates to:
  /// **'Give the customer {amount} in cash'**
  String returnsGiveCash(String amount);

  /// No description provided for @returnsPending.
  ///
  /// In en, this message translates to:
  /// **'This goes back to the customer\'s card or online payment. It stays pending until a manager marks it as reversed.'**
  String get returnsPending;

  /// No description provided for @returnsViewCreditNote.
  ///
  /// In en, this message translates to:
  /// **'View credit note'**
  String get returnsViewCreditNote;

  /// No description provided for @returnsUnknown.
  ///
  /// In en, this message translates to:
  /// **'The result is not confirmed. Try again: the same return will not be refunded twice.'**
  String get returnsUnknown;

  /// No description provided for @returnsTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get returnsTryAgain;

  /// No description provided for @returnsAnother.
  ///
  /// In en, this message translates to:
  /// **'Another return'**
  String get returnsAnother;

  /// No description provided for @returnsOrderLabel.
  ///
  /// In en, this message translates to:
  /// **'Invoice {number}'**
  String returnsOrderLabel(String number);

  /// No description provided for @reasonChangedMind.
  ///
  /// In en, this message translates to:
  /// **'Customer changed their mind'**
  String get reasonChangedMind;

  /// No description provided for @reasonDamaged.
  ///
  /// In en, this message translates to:
  /// **'Damaged'**
  String get reasonDamaged;

  /// No description provided for @reasonExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get reasonExpired;

  /// No description provided for @reasonWrongItem.
  ///
  /// In en, this message translates to:
  /// **'Wrong item'**
  String get reasonWrongItem;

  /// No description provided for @reasonPriceIssue.
  ///
  /// In en, this message translates to:
  /// **'Price issue'**
  String get reasonPriceIssue;

  /// No description provided for @reasonOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get reasonOther;

  /// No description provided for @returnsNameHint.
  ///
  /// In en, this message translates to:
  /// **'Product'**
  String get returnsNameHint;

  /// No description provided for @returnsFound.
  ///
  /// In en, this message translates to:
  /// **'Invoice'**
  String get returnsFound;

  /// No description provided for @returnsConnection.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. Check the connection and try again.'**
  String get returnsConnection;

  /// No description provided for @weightTitle.
  ///
  /// In en, this message translates to:
  /// **'Weight'**
  String get weightTitle;

  /// No description provided for @weightUnit.
  ///
  /// In en, this message translates to:
  /// **'kg'**
  String get weightUnit;

  /// No description provided for @weightInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a weight from 0.001 to 9999.999'**
  String get weightInvalid;

  /// No description provided for @perKg.
  ///
  /// In en, this message translates to:
  /// **'per kg'**
  String get perKg;

  /// No description provided for @weightTapToEdit.
  ///
  /// In en, this message translates to:
  /// **'Tap to change the weight'**
  String get weightTapToEdit;

  /// No description provided for @catalogProducts.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get catalogProducts;

  /// No description provided for @catalogAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get catalogAll;

  /// No description provided for @catalogSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Scan a barcode or type a product name'**
  String get catalogSearchHint;

  /// No description provided for @catalogNothing.
  ///
  /// In en, this message translates to:
  /// **'No products found'**
  String get catalogNothing;

  /// No description provided for @catalogOutOfReach.
  ///
  /// In en, this message translates to:
  /// **'Could not load products'**
  String get catalogOutOfReach;

  /// No description provided for @catalogCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get catalogCamera;

  /// No description provided for @payDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get payDialogTitle;

  /// No description provided for @payPaidTitle.
  ///
  /// In en, this message translates to:
  /// **'Sale complete'**
  String get payPaidTitle;

  /// No description provided for @payItemsCount.
  ///
  /// In en, this message translates to:
  /// **'Items'**
  String get payItemsCount;

  /// No description provided for @payAllocation.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get payAllocation;

  /// No description provided for @payMethodLabel.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get payMethodLabel;

  /// No description provided for @payAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get payAmountLabel;

  /// No description provided for @payCompleteSale.
  ///
  /// In en, this message translates to:
  /// **'Complete sale'**
  String get payCompleteSale;

  /// No description provided for @payReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get payReceipt;

  /// No description provided for @payNewSale.
  ///
  /// In en, this message translates to:
  /// **'New sale'**
  String get payNewSale;

  /// No description provided for @holdTooltip.
  ///
  /// In en, this message translates to:
  /// **'Hold cart'**
  String get holdTooltip;

  /// No description provided for @holdTitle.
  ///
  /// In en, this message translates to:
  /// **'Hold this cart'**
  String get holdTitle;

  /// No description provided for @holdNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Note, e.g. customer name (optional)'**
  String get holdNoteHint;

  /// No description provided for @holdConfirm.
  ///
  /// In en, this message translates to:
  /// **'Hold'**
  String get holdConfirm;

  /// No description provided for @holdDone.
  ///
  /// In en, this message translates to:
  /// **'Cart put on hold'**
  String get holdDone;

  /// No description provided for @heldTitle.
  ///
  /// In en, this message translates to:
  /// **'Held carts'**
  String get heldTitle;

  /// No description provided for @heldEmpty.
  ///
  /// In en, this message translates to:
  /// **'No held carts'**
  String get heldEmpty;

  /// No description provided for @heldResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get heldResume;

  /// No description provided for @heldDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get heldDelete;

  /// No description provided for @heldSwapBody.
  ///
  /// In en, this message translates to:
  /// **'The current cart will be put on hold so you can resume this one.'**
  String get heldSwapBody;

  /// No description provided for @heldItemsWord.
  ///
  /// In en, this message translates to:
  /// **'items'**
  String get heldItemsWord;

  /// No description provided for @customerAdd.
  ///
  /// In en, this message translates to:
  /// **'Add customer'**
  String get customerAdd;

  /// No description provided for @customerTitle.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get customerTitle;

  /// No description provided for @customerSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Name, phone or username'**
  String get customerSearchHint;

  /// No description provided for @customerTypeMore.
  ///
  /// In en, this message translates to:
  /// **'Type at least 2 characters'**
  String get customerTypeMore;

  /// No description provided for @customerNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No customer found'**
  String get customerNoMatch;

  /// No description provided for @customerRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove customer'**
  String get customerRemove;

  /// No description provided for @payPartTaken.
  ///
  /// In en, this message translates to:
  /// **'Part taken'**
  String get payPartTaken;

  /// No description provided for @payPaidSoFar.
  ///
  /// In en, this message translates to:
  /// **'Paid so far'**
  String get payPaidSoFar;

  /// No description provided for @payRemaining.
  ///
  /// In en, this message translates to:
  /// **'Still due'**
  String get payRemaining;

  /// No description provided for @payPartNote.
  ///
  /// In en, this message translates to:
  /// **'Taken. Still due:'**
  String get payPartNote;

  /// No description provided for @payGiveChange.
  ///
  /// In en, this message translates to:
  /// **'Give change:'**
  String get payGiveChange;

  /// No description provided for @customerNew.
  ///
  /// In en, this message translates to:
  /// **'Add customer'**
  String get customerNew;

  /// No description provided for @customerName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get customerName;

  /// No description provided for @customerPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get customerPhone;

  /// No description provided for @customerEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get customerEmail;

  /// No description provided for @customerContactHint.
  ///
  /// In en, this message translates to:
  /// **'A valid email or a phone number (8+ digits) is needed, so no fake customers are entered.'**
  String get customerContactHint;

  /// No description provided for @customerSaveUse.
  ///
  /// In en, this message translates to:
  /// **'Save and use'**
  String get customerSaveUse;

  /// No description provided for @customerDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get customerDetails;

  /// No description provided for @customerOrders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get customerOrders;

  /// No description provided for @customerSpent.
  ///
  /// In en, this message translates to:
  /// **'Total spent'**
  String get customerSpent;

  /// No description provided for @customerLast.
  ///
  /// In en, this message translates to:
  /// **'Last order'**
  String get customerLast;

  /// No description provided for @customerRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent orders'**
  String get customerRecent;

  /// No description provided for @customerNoOrders.
  ///
  /// In en, this message translates to:
  /// **'No orders yet'**
  String get customerNoOrders;

  /// No description provided for @customerExisting.
  ///
  /// In en, this message translates to:
  /// **'This customer already exists - selected.'**
  String get customerExisting;

  /// No description provided for @payWaitQr.
  ///
  /// In en, this message translates to:
  /// **'Ask the customer to scan the code and pay'**
  String get payWaitQr;

  /// No description provided for @payWaitCard.
  ///
  /// In en, this message translates to:
  /// **'Present the card on the reader'**
  String get payWaitCard;

  /// No description provided for @payWaitMobile.
  ///
  /// In en, this message translates to:
  /// **'The customer opens the link on their phone to pay'**
  String get payWaitMobile;

  /// No description provided for @payWaitAmount.
  ///
  /// In en, this message translates to:
  /// **'Waiting for payment of'**
  String get payWaitAmount;

  /// No description provided for @payWaitCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel this payment'**
  String get payWaitCancel;

  /// No description provided for @payWaitFailed.
  ///
  /// In en, this message translates to:
  /// **'The payment was not completed.'**
  String get payWaitFailed;

  /// No description provided for @payWaitStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not start this payment'**
  String get payWaitStartFailed;

  /// No description provided for @payHowToPay.
  ///
  /// In en, this message translates to:
  /// **'How will the customer pay?'**
  String get payHowToPay;

  /// No description provided for @payCustomerLabel.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get payCustomerLabel;

  /// No description provided for @payWalkIn.
  ///
  /// In en, this message translates to:
  /// **'Walk-in customer'**
  String get payWalkIn;

  /// No description provided for @payAddPayment.
  ///
  /// In en, this message translates to:
  /// **'Add payment'**
  String get payAddPayment;

  /// No description provided for @payAmountFor.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get payAmountFor;

  /// No description provided for @topShiftOpen.
  ///
  /// In en, this message translates to:
  /// **'Shift open'**
  String get topShiftOpen;

  /// No description provided for @topShiftClosed.
  ///
  /// In en, this message translates to:
  /// **'No shift open'**
  String get topShiftClosed;

  /// No description provided for @toastAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get toastAdded;

  /// No description provided for @offlineWorking.
  ///
  /// In en, this message translates to:
  /// **'No connection: sales are saved on this till and sent when it returns'**
  String get offlineWorking;

  /// No description provided for @offlineWaitingSuffix.
  ///
  /// In en, this message translates to:
  /// **'sales waiting to be sent to the server'**
  String get offlineWaitingSuffix;

  /// No description provided for @offlineSalesTitle.
  ///
  /// In en, this message translates to:
  /// **'Offline sales'**
  String get offlineSalesTitle;

  /// No description provided for @offlineStateWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting to send'**
  String get offlineStateWaiting;

  /// No description provided for @offlineStateRefused.
  ///
  /// In en, this message translates to:
  /// **'Refused by the server'**
  String get offlineStateRefused;

  /// No description provided for @offlineSendNow.
  ///
  /// In en, this message translates to:
  /// **'Send now'**
  String get offlineSendNow;

  /// No description provided for @offlineTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get offlineTryAgain;

  /// No description provided for @offlineNone.
  ///
  /// In en, this message translates to:
  /// **'No offline sales waiting'**
  String get offlineNone;

  /// No description provided for @offlineRefusedHint.
  ///
  /// In en, this message translates to:
  /// **'Take this to your manager: the server will not accept it as it is.'**
  String get offlineRefusedHint;

  /// No description provided for @printInvoice.
  ///
  /// In en, this message translates to:
  /// **'Print & download invoice'**
  String get printInvoice;

  /// No description provided for @printReceipt.
  ///
  /// In en, this message translates to:
  /// **'Print & download receipt'**
  String get printReceipt;

  /// No description provided for @printAfterSend.
  ///
  /// In en, this message translates to:
  /// **'Receipt and invoice are available once this sale has been sent to the server'**
  String get printAfterSend;

  /// No description provided for @payEReceiptTitle.
  ///
  /// In en, this message translates to:
  /// **'E-receipt'**
  String get payEReceiptTitle;

  /// No description provided for @signInInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid username or PIN.'**
  String get signInInvalid;

  /// No description provided for @signInInvalidLeft.
  ///
  /// In en, this message translates to:
  /// **'Invalid username or PIN. Attempts left before the temporary lock: {n}'**
  String signInInvalidLeft(int n);

  /// No description provided for @signInLockedIn.
  ///
  /// In en, this message translates to:
  /// **'Account temporarily locked. Try again in {time}'**
  String signInLockedIn(String time);

  /// No description provided for @signInLockedLater.
  ///
  /// In en, this message translates to:
  /// **'Account temporarily locked. Try again later.'**
  String get signInLockedLater;

  /// No description provided for @payEReceiptScan.
  ///
  /// In en, this message translates to:
  /// **'The customer scans this to see the receipt on their phone'**
  String get payEReceiptScan;

  /// No description provided for @payEReceiptOpen.
  ///
  /// In en, this message translates to:
  /// **'Open e-receipt'**
  String get payEReceiptOpen;

  /// No description provided for @payReceiptNotYet.
  ///
  /// In en, this message translates to:
  /// **'This sale has not reached the server yet. Try again in a moment.'**
  String get payReceiptNotYet;

  /// No description provided for @activateTitle.
  ///
  /// In en, this message translates to:
  /// **'Activate this terminal'**
  String get activateTitle;

  /// No description provided for @activateHint.
  ///
  /// In en, this message translates to:
  /// **'Ask your manager for a code: Portal, then POS Terminals, then Add terminal.'**
  String get activateHint;

  /// No description provided for @activateCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'Device code'**
  String get activateCodeLabel;

  /// No description provided for @activateButton.
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get activateButton;

  /// No description provided for @activateScan.
  ///
  /// In en, this message translates to:
  /// **'Scan QR code'**
  String get activateScan;

  /// No description provided for @activateScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan the terminal QR code'**
  String get activateScanTitle;

  /// No description provided for @activateUseSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in with username and PIN instead'**
  String get activateUseSignIn;

  /// No description provided for @activateUseCode.
  ///
  /// In en, this message translates to:
  /// **'Activate with a device code'**
  String get activateUseCode;

  /// No description provided for @activateRevoked.
  ///
  /// In en, this message translates to:
  /// **'This terminal was deactivated. Ask your manager to activate it again.'**
  String get activateRevoked;

  /// No description provided for @activateSelfOff.
  ///
  /// In en, this message translates to:
  /// **'This company activates terminals with a code. Ask your manager for one.'**
  String get activateSelfOff;

  /// No description provided for @activateDone.
  ///
  /// In en, this message translates to:
  /// **'Terminal activated'**
  String get activateDone;

  /// No description provided for @activateStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get activateStart;

  /// No description provided for @activateErrInvalid.
  ///
  /// In en, this message translates to:
  /// **'That code isn\'t right. Check it and try again.'**
  String get activateErrInvalid;

  /// No description provided for @activateErrExpired.
  ///
  /// In en, this message translates to:
  /// **'This code has expired. Ask your manager for a new one.'**
  String get activateErrExpired;

  /// No description provided for @activateErrUsed.
  ///
  /// In en, this message translates to:
  /// **'This code was already used. Ask for a new one.'**
  String get activateErrUsed;

  /// No description provided for @activateErrRate.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait a few minutes.'**
  String get activateErrRate;

  /// No description provided for @signInCompanyCode.
  ///
  /// In en, this message translates to:
  /// **'Company code'**
  String get signInCompanyCode;

  /// No description provided for @signInCompanyRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your company code.'**
  String get signInCompanyRequired;

  /// No description provided for @poweredByWizard.
  ///
  /// In en, this message translates to:
  /// **'Powered by Wizard'**
  String get poweredByWizard;

  /// No description provided for @signInWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to {company}'**
  String signInWelcome(String company);

  /// No description provided for @signInErrBranchAmbiguous.
  ///
  /// In en, this message translates to:
  /// **'This account works in more than one branch. Ask your manager to fix the account.'**
  String get signInErrBranchAmbiguous;

  /// No description provided for @signInErrBranchMissing.
  ///
  /// In en, this message translates to:
  /// **'This account has no branch. Ask your manager to assign one.'**
  String get signInErrBranchMissing;

  /// No description provided for @signInErrTooManyTerminals.
  ///
  /// In en, this message translates to:
  /// **'Too many new terminals were created with this account. Try again later.'**
  String get signInErrTooManyTerminals;

  /// No description provided for @signInErrNoNumber.
  ///
  /// In en, this message translates to:
  /// **'No free terminal number is left. Ask your manager.'**
  String get signInErrNoNumber;

  /// No description provided for @signInServerUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the server.'**
  String get signInServerUnreachable;

  /// No description provided for @signInRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get signInRetry;

  /// No description provided for @signInServerSettings.
  ///
  /// In en, this message translates to:
  /// **'Server settings'**
  String get signInServerSettings;

  /// No description provided for @terminalInfoTitle.
  ///
  /// In en, this message translates to:
  /// **'This terminal'**
  String get terminalInfoTitle;

  /// No description provided for @terminalNotActivated.
  ///
  /// In en, this message translates to:
  /// **'Not activated yet. Sign in or use a device code.'**
  String get terminalNotActivated;

  /// No description provided for @terminalDeactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate this terminal'**
  String get terminalDeactivate;

  /// No description provided for @terminalDeactivateConfirm.
  ///
  /// In en, this message translates to:
  /// **'This device will forget its terminal and sign out. Sales not yet sent stay on the device. Continue?'**
  String get terminalDeactivateConfirm;

  /// No description provided for @catalogPhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get catalogPhotos;

  /// No description provided for @catalogCompact.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get catalogCompact;

  /// No description provided for @saleNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No match for “{text}”. Check the barcode or search by name.'**
  String saleNoMatch(String text);

  /// No description provided for @saleRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get saleRemove;

  /// No description provided for @saleCharge.
  ///
  /// In en, this message translates to:
  /// **'Charge'**
  String get saleCharge;

  /// No description provided for @saleHold.
  ///
  /// In en, this message translates to:
  /// **'Hold sale'**
  String get saleHold;

  /// No description provided for @saleClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get saleClear;

  /// No description provided for @saleCoupon.
  ///
  /// In en, this message translates to:
  /// **'Coupon'**
  String get saleCoupon;

  /// No description provided for @topSell.
  ///
  /// In en, this message translates to:
  /// **'Sell'**
  String get topSell;

  /// No description provided for @topHeld.
  ///
  /// In en, this message translates to:
  /// **'Held'**
  String get topHeld;

  /// No description provided for @topReturns.
  ///
  /// In en, this message translates to:
  /// **'Returns'**
  String get topReturns;

  /// No description provided for @topShift.
  ///
  /// In en, this message translates to:
  /// **'Shift'**
  String get topShift;

  /// No description provided for @topTheme.
  ///
  /// In en, this message translates to:
  /// **'Light / dark'**
  String get topTheme;

  /// No description provided for @topTerminal.
  ///
  /// In en, this message translates to:
  /// **'Terminal {number}'**
  String topTerminal(String number);

  /// No description provided for @topTodayOrders.
  ///
  /// In en, this message translates to:
  /// **'Today\'s orders'**
  String get topTodayOrders;

  /// No description provided for @discountTitle.
  ///
  /// In en, this message translates to:
  /// **'Discount on this sale'**
  String get discountTitle;

  /// No description provided for @discountLimit.
  ///
  /// In en, this message translates to:
  /// **'Up to {max}%'**
  String discountLimit(String max);

  /// No description provided for @discountOther.
  ///
  /// In en, this message translates to:
  /// **'Other percent'**
  String get discountOther;

  /// No description provided for @discountRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove discount'**
  String get discountRemove;

  /// No description provided for @discountRow.
  ///
  /// In en, this message translates to:
  /// **'Cashier discount {percent}%'**
  String discountRow(String percent);

  /// No description provided for @discountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a number above 0 and up to {max}'**
  String discountInvalid(String max);

  /// No description provided for @discountErrNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'You are not allowed to give a discount'**
  String get discountErrNotAllowed;

  /// No description provided for @discountErrAboveLimit.
  ///
  /// In en, this message translates to:
  /// **'That is above the company\'s discount limit'**
  String get discountErrAboveLimit;

  /// No description provided for @discountErrTotal.
  ///
  /// In en, this message translates to:
  /// **'This discount leaves nothing to pay'**
  String get discountErrTotal;

  /// No description provided for @discountErrGeneric.
  ///
  /// In en, this message translates to:
  /// **'The discount could not be applied'**
  String get discountErrGeneric;

  /// No description provided for @orderStatusPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get orderStatusPaid;

  /// No description provided for @orderStatusUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Not paid'**
  String get orderStatusUnpaid;

  /// No description provided for @orderStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get orderStatusCancelled;

  /// No description provided for @orderStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get orderStatusFailed;

  /// No description provided for @orderReturned.
  ///
  /// In en, this message translates to:
  /// **'Returned'**
  String get orderReturned;

  /// No description provided for @orderPrint.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get orderPrint;

  /// No description provided for @orderReceipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get orderReceipt;

  /// No description provided for @orderInvoice.
  ///
  /// In en, this message translates to:
  /// **'Invoice'**
  String get orderInvoice;

  /// No description provided for @ordersThisTill.
  ///
  /// In en, this message translates to:
  /// **'This till'**
  String get ordersThisTill;

  /// No description provided for @ordersBranch.
  ///
  /// In en, this message translates to:
  /// **'Whole branch'**
  String get ordersBranch;

  /// No description provided for @ordersNone.
  ///
  /// In en, this message translates to:
  /// **'No orders yet today'**
  String get ordersNone;

  /// No description provided for @ordersOutOfReach.
  ///
  /// In en, this message translates to:
  /// **'Could not load the orders. Check the connection.'**
  String get ordersOutOfReach;

  /// No description provided for @ordersMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get ordersMore;

  /// No description provided for @ordersRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get ordersRefresh;

  /// No description provided for @ordersCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get ordersCash;

  /// No description provided for @ordersCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get ordersCard;

  /// No description provided for @ordersOnlineCard.
  ///
  /// In en, this message translates to:
  /// **'Online card'**
  String get ordersOnlineCard;

  /// No description provided for @ordersPickOne.
  ///
  /// In en, this message translates to:
  /// **'Pick an order to see its items.'**
  String get ordersPickOne;

  /// No description provided for @ordersReturnItems.
  ///
  /// In en, this message translates to:
  /// **'Return items'**
  String get ordersReturnItems;

  /// No description provided for @ordersPrintReceipt.
  ///
  /// In en, this message translates to:
  /// **'Print receipt'**
  String get ordersPrintReceipt;

  /// No description provided for @ordersPrintInvoice.
  ///
  /// In en, this message translates to:
  /// **'Print invoice'**
  String get ordersPrintInvoice;

  /// No description provided for @ordersLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this order.'**
  String get ordersLoadFailed;

  /// No description provided for @ordersQtyAt.
  ///
  /// In en, this message translates to:
  /// **'{qty} × {price}'**
  String ordersQtyAt(String qty, String price);

  /// No description provided for @shiftOpenTitle.
  ///
  /// In en, this message translates to:
  /// **'Open a shift'**
  String get shiftOpenTitle;

  /// No description provided for @shiftOpenedAt.
  ///
  /// In en, this message translates to:
  /// **'Opened at {time} · {duration}'**
  String shiftOpenedAt(String time, String duration);

  /// No description provided for @shiftDuration.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String shiftDuration(int hours, int minutes);

  /// No description provided for @shiftCardSales.
  ///
  /// In en, this message translates to:
  /// **'Card sales'**
  String get shiftCardSales;

  /// No description provided for @shiftSalesCount.
  ///
  /// In en, this message translates to:
  /// **'Number of sales'**
  String get shiftSalesCount;

  /// No description provided for @shiftSalesTitle.
  ///
  /// In en, this message translates to:
  /// **'Sales this shift'**
  String get shiftSalesTitle;

  /// No description provided for @shiftNoMovements.
  ///
  /// In en, this message translates to:
  /// **'No cash has been put in or taken out yet.'**
  String get shiftNoMovements;

  /// No description provided for @shiftNoSales.
  ///
  /// In en, this message translates to:
  /// **'No sales in this shift yet.'**
  String get shiftNoSales;

  /// No description provided for @shiftConfirmClose.
  ///
  /// In en, this message translates to:
  /// **'Count the cash in the drawer, then close the shift.'**
  String get shiftConfirmClose;

  /// No description provided for @returnsStartHint.
  ///
  /// In en, this message translates to:
  /// **'Scan the receipt or find the invoice to see what can be returned.'**
  String get returnsStartHint;

  /// No description provided for @settingsDemoCardReader.
  ///
  /// In en, this message translates to:
  /// **'Demo card reader'**
  String get settingsDemoCardReader;

  /// No description provided for @settingsDemoCardReaderHint.
  ///
  /// In en, this message translates to:
  /// **'For demos only. Card payments are approved after 2 seconds without a real reader and recorded as card sales. Never turn this on in a real shop.'**
  String get settingsDemoCardReaderHint;

  /// No description provided for @returnsReceipts.
  ///
  /// In en, this message translates to:
  /// **'Today\'s receipts'**
  String get returnsReceipts;

  /// No description provided for @returnsReceiptsBranch.
  ///
  /// In en, this message translates to:
  /// **'Today\'s receipts (whole branch)'**
  String get returnsReceiptsBranch;

  /// No description provided for @returnsNoReceipts.
  ///
  /// In en, this message translates to:
  /// **'No paid receipts today.'**
  String get returnsNoReceipts;

  /// No description provided for @returnsItemCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String returnsItemCount(int count);

  /// No description provided for @creditPickTitle.
  ///
  /// In en, this message translates to:
  /// **'Customer on account'**
  String get creditPickTitle;

  /// No description provided for @creditSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Customer name or phone'**
  String get creditSearchHint;

  /// No description provided for @creditNoLimit.
  ///
  /// In en, this message translates to:
  /// **'No credit limit'**
  String get creditNoLimit;

  /// No description provided for @creditAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get creditAvailable;

  /// No description provided for @creditOwes.
  ///
  /// In en, this message translates to:
  /// **'Owes'**
  String get creditOwes;

  /// No description provided for @creditChooseCustomer.
  ///
  /// In en, this message translates to:
  /// **'Choose customer'**
  String get creditChooseCustomer;

  /// No description provided for @creditCustomerLabel.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get creditCustomerLabel;

  /// No description provided for @creditNeedCustomer.
  ///
  /// In en, this message translates to:
  /// **'Choose the customer first'**
  String get creditNeedCustomer;

  /// No description provided for @creditOverLimit.
  ///
  /// In en, this message translates to:
  /// **'More than the customer\'s available credit'**
  String get creditOverLimit;

  /// No description provided for @creditOnAccountTo.
  ///
  /// In en, this message translates to:
  /// **'On account'**
  String get creditOnAccountTo;

  /// No description provided for @returnsOnAccountNote.
  ///
  /// In en, this message translates to:
  /// **'Sold on account to {name}: a return comes off what they owe first.'**
  String returnsOnAccountNote(String name);

  /// No description provided for @returnsCreditedToAccount.
  ///
  /// In en, this message translates to:
  /// **'{amount} taken off {name}\'s account'**
  String returnsCreditedToAccount(String amount, String name);

  /// No description provided for @cartUnit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get cartUnit;

  /// No description provided for @cartUnitPiece.
  ///
  /// In en, this message translates to:
  /// **'Piece'**
  String get cartUnitPiece;

  /// No description provided for @topStock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get topStock;

  /// No description provided for @stockAlertsTitle.
  ///
  /// In en, this message translates to:
  /// **'Stock alerts'**
  String get stockAlertsTitle;

  /// No description provided for @stockAlertsNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing low or expiring.'**
  String get stockAlertsNone;

  /// No description provided for @stockExpiry.
  ///
  /// In en, this message translates to:
  /// **'Expired and expiring soon'**
  String get stockExpiry;

  /// No description provided for @stockLow.
  ///
  /// In en, this message translates to:
  /// **'Low stock'**
  String get stockLow;

  /// No description provided for @stockExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get stockExpired;

  /// No description provided for @stockDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{n} days left'**
  String stockDaysLeft(int n);

  /// No description provided for @exchangeButton.
  ///
  /// In en, this message translates to:
  /// **'Exchange'**
  String get exchangeButton;

  /// No description provided for @exchangePickTitle.
  ///
  /// In en, this message translates to:
  /// **'New items for the exchange'**
  String get exchangePickTitle;

  /// No description provided for @exchangeSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search the product to give'**
  String get exchangeSearchHint;

  /// No description provided for @exchangeNoItems.
  ///
  /// In en, this message translates to:
  /// **'No new items yet'**
  String get exchangeNoItems;

  /// No description provided for @exchangeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Exchange'**
  String get exchangeConfirm;

  /// No description provided for @exchangeCreditApplied.
  ///
  /// In en, this message translates to:
  /// **'{amount} of credit used on the new sale'**
  String exchangeCreditApplied(String amount);

  /// No description provided for @exchangeTakeMoney.
  ///
  /// In en, this message translates to:
  /// **'Take {amount} from the customer'**
  String exchangeTakeMoney(String amount);

  /// No description provided for @exchangeTakePayment.
  ///
  /// In en, this message translates to:
  /// **'Take payment'**
  String get exchangeTakePayment;

  /// No description provided for @exchangeEven.
  ///
  /// In en, this message translates to:
  /// **'Even exchange: nothing to pay or give back'**
  String get exchangeEven;

  /// No description provided for @subEnds.
  ///
  /// In en, this message translates to:
  /// **'The subscription ends on {date}. Ask your manager to renew it.'**
  String subEnds(String date);

  /// No description provided for @subTrialEnds.
  ///
  /// In en, this message translates to:
  /// **'The free trial ends on {date}. Ask your manager to subscribe.'**
  String subTrialEnds(String date);

  /// No description provided for @subGrace.
  ///
  /// In en, this message translates to:
  /// **'The subscription ended on {ended}. Renew it by {until}.'**
  String subGrace(String ended, String until);

  /// No description provided for @subRestricted.
  ///
  /// In en, this message translates to:
  /// **'The subscription has ended. You can keep selling, but new tills and branches cannot be added.'**
  String get subRestricted;

  /// No description provided for @subSuspended.
  ///
  /// In en, this message translates to:
  /// **'The subscription is suspended: new sales are stopped. Returns and closing the shift still work. Contact your manager.'**
  String get subSuspended;

  /// No description provided for @subRestrictedRefusal.
  ///
  /// In en, this message translates to:
  /// **'The subscription has ended, so this cannot be added. Ask your manager to renew it.'**
  String get subRestrictedRefusal;

  /// No description provided for @subLimitReached.
  ///
  /// In en, this message translates to:
  /// **'The plan allows no more tills. Ask your manager to upgrade the plan or remove a till.'**
  String get subLimitReached;

  /// No description provided for @subFeatureMissing.
  ///
  /// In en, this message translates to:
  /// **'The company\'s plan does not include this. Ask your manager about upgrading.'**
  String get subFeatureMissing;

  /// No description provided for @subCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get subCheckAgain;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
