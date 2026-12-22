// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Waha';

  @override
  String get navHome => 'Home';

  @override
  String get navScan => 'Scan';

  @override
  String get navCart => 'Cart';

  @override
  String get navProfile => 'Profile';

  @override
  String get navSettings => 'Settings';

  @override
  String get navStores => 'Stores';

  @override
  String get landingHeadline => 'Scan your products to begin';

  @override
  String get landingSubtitle =>
      'No account, no waiting — pick items off the shelf and scan.';

  @override
  String get ctaStartScanning => 'Start Scanning';

  @override
  String get ctaContinueShopping => 'Continue Shopping';

  @override
  String get cartTitle => 'Current sale';

  @override
  String get cartEmptyTitle => 'Start a sale';

  @override
  String get cartEmptySubtitle => 'Scan a barcode or tap a product.';

  @override
  String get cartSubtotal => 'Subtotal';

  @override
  String get cartTax => 'Tax';

  @override
  String get cartDiscount => 'Discount';

  @override
  String get cartOffer => 'Offer';

  @override
  String get cartZeroDueHint => 'Add more items to benefit from the offer';

  @override
  String get cartTotal => 'Total';

  @override
  String get checkoutButton => 'Pay';

  @override
  String get devicePinDialogTitle => 'Device Settings';

  @override
  String get devicePinSignedInAs => 'Signed in as';

  @override
  String get devicePinLabel => 'Enter device PIN';

  @override
  String get devicePinIncorrect => 'Incorrect PIN';

  @override
  String get devicePinUnlock => 'Unlock';

  @override
  String get commonOk => 'OK';

  @override
  String get scanFailedTitle => 'Scan failed';

  @override
  String scanNotFoundMessage(String barcode) {
    return 'No product found for barcode $barcode';
  }

  @override
  String get scanNotSellableMessage =>
      'This product is not available for sale right now.';

  @override
  String scanFailedMessage(String error) {
    return 'Scan failed: $error';
  }

  @override
  String get scanBlockedUnpaidTitle => 'Order not paid yet';

  @override
  String get scanBlockedUnpaidMessage =>
      'You haven\'t paid for this order yet. Please complete payment first.';

  @override
  String get settingsShowCartMenuKiosk => 'Show cart menu in Kiosk mode';

  @override
  String get payButton => 'Pay';

  @override
  String get payRetry => 'Retry Payment';

  @override
  String get paymentDeclined => 'Payment declined';

  @override
  String get payNoMethods => 'No payment methods available';

  @override
  String get payNoMethodsSubtitle =>
      'Please contact support or try again later.';

  @override
  String get payAlreadyPaid => 'Order Already Paid';

  @override
  String get successPaid => 'Paid';

  @override
  String get successNewOrder => 'New Order';

  @override
  String get successInvoiceQrLabel => 'Scan to view your e-invoice';

  @override
  String get receiptTitle => 'Receipt';

  @override
  String get settingsAppMode => 'App mode';

  @override
  String get modeNormal => 'Normal';

  @override
  String get modeKiosk => 'Kiosk';

  @override
  String get modeShopping => 'Shopping';

  @override
  String get settingsKioskTimers => 'Kiosk idle-recovery timers';

  @override
  String get settingsSaveTimers => 'Save Timers';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get profileTitle => 'Profile';

  @override
  String get navBrowse => 'Browse';

  @override
  String get browseTitle => 'Products';

  @override
  String get browseEmpty => 'No products found for this store.';

  @override
  String get browseLoadError => 'Couldn\'t load products.';

  @override
  String get browseRetry => 'Retry';

  @override
  String get browseLoadMore => 'Load More';

  @override
  String get productDetailAddToCart => 'Add to Cart';

  @override
  String get productDetailUnavailable => 'Not currently available';

  @override
  String get authUsername => 'Username';

  @override
  String get authPassword => 'Password';

  @override
  String get authRegisterTitle => 'Register';

  @override
  String get authLoginTitle => 'Log In';

  @override
  String get authRegisterCta => 'Create Account';

  @override
  String get authLoginCta => 'Log In';

  @override
  String get authSwitchToLogin => 'Already have an account? Log in';

  @override
  String get authSwitchToRegister => 'New here? Create an account';

  @override
  String get authRequiredError => 'Username and password are required';

  @override
  String get authPhoneLabel => 'Phone Number';

  @override
  String get authSendOtp => 'Send OTP';

  @override
  String get authAdminLogin => 'Admin Login';

  @override
  String get authDeviceLogin => 'Device Login';

  @override
  String get authPinCode => 'PIN';

  @override
  String get authDeviceLoginSubtitle =>
      'Sign in with this device\'s kiosk account';

  @override
  String get stores => 'Stores';

  @override
  String get storePickerTitle => 'Choose a Store';

  @override
  String get storePickerEmpty => 'No stores available';

  @override
  String get storePickerSetDefault => 'Set as Default Store';

  @override
  String get storePickerDefaultSetSuffix => 'set as default store';

  @override
  String get storePickerGoToStore => 'Go to Store';

  @override
  String get storePickerMakeDefault => 'Make Default';

  @override
  String get storePickerIsDefault => 'Default';

  @override
  String get storePickerCurrentStore => 'Current';

  @override
  String get storePickerRefreshStore => 'Refresh Store';

  @override
  String get storePickerRefreshed => 'Store refreshed';

  @override
  String get profileLoggedInPrefix => 'Logged in as';

  @override
  String get profileGuestMessage =>
      'Not logged in — guest checkout still works.';

  @override
  String get sessionsTitle => 'Active sessions';

  @override
  String get sessionsThisDevice => 'This device';

  @override
  String get sessionsSignOutOthers => 'Sign out other devices';

  @override
  String get sessionsSignOut => 'Sign out';

  @override
  String get sessionsEmpty => 'No sessions found';

  @override
  String get sessionsUnavailable => 'Not available on this server yet';

  @override
  String sessionsLastSeen(String when) {
    return 'Last active $when';
  }

  @override
  String get sessionsOthersDone => 'Other devices signed out';

  @override
  String get profileLogout => 'Log Out';

  @override
  String get profileLogin => 'Log In';

  @override
  String get profileRegister => 'Register';

  @override
  String get profileChangeStore => 'Change Store';

  @override
  String get profileNoStoreSelected => 'No store selected';

  @override
  String get navOrders => 'Orders';

  @override
  String get navSearch => 'Search';

  @override
  String get navCategories => 'Categories';

  @override
  String get ordersTitle => 'My Orders';

  @override
  String get ordersEmpty => 'No orders yet.';

  @override
  String get ordersLoginPrompt => 'Log in to view your order history.';

  @override
  String get searchTitle => 'Search';

  @override
  String get searchHint => 'Search products…';

  @override
  String get searchComingSoon => 'Search is coming soon.';

  @override
  String get categoriesTitle => 'Categories';

  @override
  String get categoriesComingSoon => 'Categories are coming soon.';

  @override
  String get viewCart => 'View Cart';

  @override
  String get homeSearchHint => 'What are you looking for?';

  @override
  String get homeProducts => 'Products';

  @override
  String get checkoutCreating => 'Creating your order…';

  @override
  String get checkoutSelectPayment => 'Select Payment Method';

  @override
  String get checkoutOrderSummary => 'Order Summary';

  @override
  String get seeAll => 'See all';

  @override
  String get recentlyAdded => 'Recently Added';

  @override
  String get invoiceTitle => 'Invoice';

  @override
  String get invoicePaid => 'PAID';

  @override
  String get invoiceUnpaid => 'Unpaid';

  @override
  String get invoicePending => 'Pending';

  @override
  String get invoiceCancelled => 'Cancelled';

  @override
  String invoicePaidVia(String method) {
    return 'Paid via $method';
  }

  @override
  String get invoiceSelectPayment => 'Select Payment Method';

  @override
  String get invoiceDownloadPdf => 'Download Invoice';

  @override
  String get invoiceDetails => 'Invoice Details';

  @override
  String get invoiceItems => 'Items';

  @override
  String get invoiceRef => 'Reference';

  @override
  String get invoiceDate => 'Date';

  @override
  String get invoiceStatusLabel => 'Status';

  @override
  String get invoiceOrderNum => 'Order';

  @override
  String get invoiceNewOrder => 'New Order';

  @override
  String get invoiceQrHint => 'Scan to open invoice on your phone';

  @override
  String get invoiceClosingSoon => 'Screen closing in';

  @override
  String get payConfirm => 'Confirm Payment';

  @override
  String get payProcessing => 'Processing payment…';

  @override
  String get payWaiting => 'Waiting for payment confirmation…';

  @override
  String get payCheckNow => 'I\'ve paid — Check Now';

  @override
  String get payOpenedBrowser =>
      'Complete payment in the browser tab that just opened.';

  @override
  String get language => 'Language';

  @override
  String get shareInvoice => 'Share Invoice';

  @override
  String get shareCopyLink => 'Copy Link';

  @override
  String get shareLinkCopied => 'Link copied to clipboard';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get perUnit => 'per unit';

  @override
  String get kioskIdleTitle => 'Are you still there?';

  @override
  String kioskIdleBeforeBody(int seconds) {
    return 'Your session will reset in $seconds seconds.';
  }

  @override
  String kioskIdleAfterBody(int seconds) {
    return 'This screen will close in $seconds seconds.';
  }

  @override
  String get kioskIdleContinue => 'Continue';

  @override
  String get kioskIdleNewOrder => 'Start New Order';

  @override
  String get kioskPaidTitle => 'Payment Received';

  @override
  String get kioskPaidScanHint => 'Scan to open your e-invoice';

  @override
  String kioskPaidClosingIn(int seconds) {
    return 'Screen closes in $seconds s';
  }

  @override
  String get kioskPaidResetTimer => 'Give me more time';

  @override
  String get kioskPaidNewOrder => 'New Order';

  @override
  String get terminalTitle => 'Card Terminal';

  @override
  String get terminalConnecting => 'Connecting to terminal…';

  @override
  String get terminalNotConnected =>
      'Terminal not connected — check the USB cable.';

  @override
  String get terminalSwipeCard => 'Tap or swipe your card on the terminal';

  @override
  String terminalPreviousPaymentPending(int seconds) {
    return 'Getting the terminal ready. Please wait $seconds seconds…';
  }

  @override
  String get terminalNotReady =>
      'The card terminal is not ready. Please try again in a moment or ask staff for help.';

  @override
  String autoRestartMessage(int seconds) {
    return 'Restarting in $seconds s';
  }

  @override
  String get autoRestartNotNow => 'Not now';

  @override
  String get autoRestartNow => 'Restart now';

  @override
  String terminalBusyTryLater(int seconds) {
    return 'The card terminal is not ready. Please try again in $seconds seconds.';
  }

  @override
  String terminalSessionStartFailed(String error) {
    return 'Failed to start session: $error';
  }

  @override
  String terminalApprovedNotRecorded(String error) {
    return 'Approved on the terminal but could not be recorded ($error) — do not retry, contact support.';
  }

  @override
  String get terminalPaymentFailedTitle => 'Payment Failed';

  @override
  String get terminalClose => 'Close';

  @override
  String get invoiceDueLabel => 'Due';

  @override
  String get adminPaymentMethods => 'Payment Methods';

  @override
  String get adminPaymentMethodsHint =>
      'Enable or disable payment methods for this store.';

  @override
  String get adminPaymentMethodsSaving => 'Saving…';

  @override
  String get mobilePaymentScanHint => 'Scan to pay from your phone';

  @override
  String get mobilePaymentPolling => 'Waiting for payment…';

  @override
  String get qrPayTitle => 'Scan to Pay';

  @override
  String get qrPayInstruction =>
      'Scan the QR code with your phone to complete payment.';

  @override
  String get qrPayWaiting => 'Waiting for payment…';

  @override
  String get qrPayExpired => 'Payment link expired';

  @override
  String get qrPayExpiredBody =>
      'The QR code has expired. Please go back and try again.';

  @override
  String get qrPayConfirmed => 'Payment confirmed';

  @override
  String get qrPayCancel => 'Cancel';

  @override
  String get qrPayGoBack => 'Go Back';

  @override
  String get qrPayCancelConfirm => 'Cancel this payment and go back?';

  @override
  String get qrPayCancelContinue => 'Keep Waiting';

  @override
  String qrPayExpiresIn(String minutes, String seconds) {
    return 'Expires in $minutes:$seconds';
  }

  @override
  String get couponButtonTooltip => 'Coupon';

  @override
  String get couponSheetTitle => 'Have a coupon?';

  @override
  String get couponCodeHint => 'Coupon code';

  @override
  String get couponApply => 'Apply';

  @override
  String get couponRemove => 'Remove coupon';

  @override
  String get couponRowLabel => 'Coupon';

  @override
  String get couponAppliedMessage => 'Coupon applied';

  @override
  String get clearCartTooltip => 'Clear cart';

  @override
  String get couponErrNotFound => 'This coupon code is not valid.';

  @override
  String get couponErrDisabled => 'This coupon is not active.';

  @override
  String get couponErrNotYetValid => 'This coupon is not valid yet.';

  @override
  String get couponErrExpired => 'This coupon has expired.';

  @override
  String get couponErrWrongStore => 'This coupon is not valid in this store.';

  @override
  String get couponErrUsageLimit => 'This coupon has reached its usage limit.';

  @override
  String get couponErrUserLimit =>
      'You have already used this coupon the maximum number of times.';

  @override
  String get couponErrAmountExhausted => 'This coupon has no discount left.';

  @override
  String get couponErrMinimumOrder =>
      'Your cart is below the minimum amount for this coupon.';

  @override
  String get couponErrNotCombinable =>
      'This coupon cannot be combined with the offers already applied.';

  @override
  String get couponErrNotApplicable =>
      'No item in your cart qualifies for this coupon.';

  @override
  String get couponErrTotalNotPositive =>
      'The total after the coupon must be more than zero.';

  @override
  String get couponErrGeneric => 'The coupon could not be applied.';

  @override
  String get priceIncVat => 'inc VAT';

  @override
  String get priceExcVat => 'exc VAT';

  @override
  String get couponScanTitle => 'Scan coupon code';

  @override
  String get couponScanTooltip => 'Scan with camera';

  @override
  String get cartCheckoutButton => 'Checkout';

  @override
  String get checkoutTitle => 'Checkout';

  @override
  String get checkoutDeliveryTitle => 'Delivery method';

  @override
  String get shipPickup => 'Pickup';

  @override
  String get shipPickupHint => 'Collect your order at the branch';

  @override
  String get shipFree => 'Free delivery';

  @override
  String get shipFreeHint => 'Delivered to your address';

  @override
  String get shipAddressRequired => 'Choose an address first';

  @override
  String get shipNotAvailable => 'Not available for this order';

  @override
  String get shipUnavailableNotice =>
      'Delivery options are not available. Please sign in again.';

  @override
  String get shipLabel => 'Shipping';

  @override
  String get shipFreeAmount => 'Free';

  @override
  String get checkoutAddressTitle => 'Delivery address';

  @override
  String get checkoutNoAddress => 'No address selected';

  @override
  String get checkoutChangeAddress => 'Change';

  @override
  String get checkoutAddAddress => 'Add address';

  @override
  String get checkoutPlaceOrder => 'Place order';

  @override
  String get shipErrNotAvailable =>
      'Delivery is not available for this address or order.';

  @override
  String get addressesTitle => 'My addresses';

  @override
  String get addressesEmpty => 'You have no saved addresses yet.';

  @override
  String get addressDefaultChip => 'Default';

  @override
  String get addressMakeDefault => 'Make default';

  @override
  String get addressEdit => 'Edit';

  @override
  String get addressDelete => 'Delete';

  @override
  String get addressDeleteConfirm => 'Delete this address?';

  @override
  String get addressNew => 'New address';

  @override
  String get addressEditTitle => 'Edit address';

  @override
  String get addressSave => 'Save';

  @override
  String get addressFieldLabel => 'Label (Home, Work…)';

  @override
  String get addressFieldRecipient => 'Recipient name';

  @override
  String get addressFieldPhone => 'Phone';

  @override
  String get addressFieldBuilding => 'Building number';

  @override
  String get addressFieldStreet => 'Street';

  @override
  String get addressFieldSecondary => 'Additional number';

  @override
  String get addressFieldDistrict => 'District';

  @override
  String get addressFieldCity => 'City';

  @override
  String get addressFieldPostal => 'Postal code';

  @override
  String get addressFieldNotes => 'Additional information';

  @override
  String get addressFieldDefault => 'Make this my default address';

  @override
  String get addressRequiredField => 'Required';

  @override
  String get addressInvalidPhone => 'Enter a valid phone number';

  @override
  String get addressLimitReached =>
      'You have reached the maximum number of addresses.';

  @override
  String get invoiceDeliveryTitle => 'Delivery';

  @override
  String get invoiceDeliveryAddress => 'Delivery address';

  @override
  String get commonDelete => 'Delete';

  @override
  String get sessionStartingTitle => 'Starting your session…';

  @override
  String get sessionStartingHint =>
      'We could not create your session yet. Trying again.';

  @override
  String get sessionRetry => 'Try now';

  @override
  String get cashierLoginTitle => 'Cashier sign-in';

  @override
  String get cashierLoginRequired => 'Username and PIN are required';

  @override
  String get cashierSignIn => 'Sign in';

  @override
  String get cashierSignOut => 'Sign out';

  @override
  String get terminalNotSetUp =>
      'This terminal is not set up yet. Open Settings and enter the terminal and organization numbers.';

  @override
  String terminalSummary(int terminalId) {
    return 'Terminal $terminalId';
  }

  @override
  String get terminalSetupTitle => 'Terminal setup';

  @override
  String get terminalIdLabel => 'Terminal number';

  @override
  String get organizationIdLabel => 'Organization number';

  @override
  String get terminalSave => 'Save terminal';

  @override
  String get terminalSaved => 'Terminal saved';

  @override
  String get terminalInvalid => 'Enter whole numbers for both fields';

  @override
  String get terminalSetupHint =>
      'Ask your administrator for these numbers. The terminal is this device; the cashier signs in separately.';

  @override
  String get saleEnterBarcode => 'Enter barcode';

  @override
  String get saleAddCode => 'Add';

  @override
  String get saleQuantityTitle => 'Quantity';

  @override
  String get saleQuantitySet => 'Set';

  @override
  String get saleQuantityInvalid => 'Enter a whole number from 1 to 9999';

  @override
  String saleItemsCount(int count) {
    return '$count items';
  }

  @override
  String get cashTitle => 'Cash payment';

  @override
  String get cashTotalDue => 'Total due';

  @override
  String get cashReceived => 'Cash received';

  @override
  String get cashChange => 'Change';

  @override
  String get cashExact => 'Exact';

  @override
  String get cashConfirm => 'Take payment';

  @override
  String get cashShort => 'Less than the total';

  @override
  String get cashChangeDueTitle => 'Change due';

  @override
  String cashChangeDueBody(String amount) {
    return 'Give the customer $amount';
  }

  @override
  String get shiftTitle => 'Shift';

  @override
  String get shiftNoPermission =>
      'You do not have permission to work the cash drawer.';

  @override
  String get shiftNoneOpen => 'No shift is open on this terminal';

  @override
  String get shiftOpenButton => 'Open shift';

  @override
  String get shiftOpeningFloat => 'Opening cash in the drawer';

  @override
  String shiftOpenedBy(String name) {
    return 'Opened by $name';
  }

  @override
  String shiftOtherCashier(String name) {
    return 'This shift belongs to $name. Ask a manager to close it.';
  }

  @override
  String get shiftCashSales => 'Cash sales';

  @override
  String get shiftRefunds => 'Cash refunds';

  @override
  String get shiftPaidIn => 'Cash put in';

  @override
  String get shiftPaidOut => 'Cash taken out';

  @override
  String get shiftExpected => 'Expected in the drawer';

  @override
  String get shiftCashIn => 'Put cash in';

  @override
  String get shiftCashOut => 'Take cash out';

  @override
  String get shiftAmount => 'Amount';

  @override
  String get shiftReason => 'Reason';

  @override
  String get shiftCloseButton => 'Close shift';

  @override
  String get shiftCountedCash => 'Cash counted in the drawer';

  @override
  String get shiftNote => 'Note (optional)';

  @override
  String get shiftClosedTitle => 'Shift closed';

  @override
  String get shiftCounted => 'Counted';

  @override
  String get shiftDifference => 'Difference';

  @override
  String shiftShort(String amount) {
    return 'Short by $amount';
  }

  @override
  String shiftOver(String amount) {
    return 'Over by $amount';
  }

  @override
  String get shiftMatch => 'Matches exactly';

  @override
  String get shiftBannerNone => 'No shift is open';

  @override
  String get shiftStillOpenTitle => 'Your shift is still open';

  @override
  String get shiftStillOpenBody => 'Sign out without closing it?';

  @override
  String get shiftSignOutAnyway => 'Sign out';

  @override
  String get shiftInvalidAmount => 'Enter an amount';

  @override
  String get shiftReasonRequired => 'Enter a reason';

  @override
  String get shiftMovementsTitle => 'Cash movements';

  @override
  String get shiftDone => 'Done';

  @override
  String get shiftNeededToSell => 'Open a shift to sell';

  @override
  String get payLeaveTitle => 'Leave payment?';

  @override
  String get payLeaveBody =>
      'This sale is not paid yet. Going back cancels the unpaid order and puts the items back in the cart.';

  @override
  String get payLeaveStay => 'Stay';

  @override
  String get payLeaveBack => 'Back to cart';

  @override
  String get payLeaveFailed =>
      'Could not cancel the order. Check the connection and try again.';

  @override
  String get payLeaveAlreadyPaid =>
      'This order has just been paid, so it cannot be cancelled.';

  @override
  String get payUnknownTitle => 'Payment not confirmed';

  @override
  String get payUnknownBody =>
      'The connection dropped, so we could not tell whether the payment went through. Check again before taking money again.';

  @override
  String get payCheckAgain => 'Check again';

  @override
  String get payChecking => 'Checking the payment…';

  @override
  String get payConfirmedLate => 'The payment went through.';

  @override
  String paidWith(String method) {
    return 'Paid with $method';
  }

  @override
  String get paidChangeGiven => 'Change given';

  @override
  String get invoiceView => 'View invoice';

  @override
  String get returnsTitle => 'Customer return';

  @override
  String get returnsFindHint =>
      'Scan the receipt code or type the invoice number';

  @override
  String get returnsFind => 'Find';

  @override
  String get returnsNotFound => 'No such invoice was found.';

  @override
  String get returnsNoSearchRights =>
      'You cannot search by invoice number. Scan the code on the receipt instead.';

  @override
  String get returnsPickInvoice => 'Choose the invoice';

  @override
  String get returnsNotPaid => 'Only a paid order can be returned.';

  @override
  String get returnsNothingLeft => 'Nothing is left to return on this order.';

  @override
  String returnsAlready(String qty) {
    return 'Returned already: $qty';
  }

  @override
  String returnsReturnable(String qty) {
    return 'Can return: $qty';
  }

  @override
  String get returnsRestock => 'Put back in stock';

  @override
  String get returnsReason => 'Reason';

  @override
  String get returnsNote => 'Note (optional)';

  @override
  String get returnsRefundCash => 'Refunded in cash';

  @override
  String get returnsRefundOriginal =>
      'Refunded to the original payment (card or online)';

  @override
  String returnsAbout(String amount) {
    return 'About $amount';
  }

  @override
  String get returnsRefundButton => 'Refund';

  @override
  String get returnsConfirmTitle => 'Take this return?';

  @override
  String returnsConfirmBody(String amount, int count) {
    return 'Refund about $amount for $count item(s).';
  }

  @override
  String get returnsNothingSelected => 'Choose at least one item to return.';

  @override
  String get returnsDoneTitle => 'Return recorded';

  @override
  String returnsCreditNote(String number) {
    return 'Credit note $number';
  }

  @override
  String returnsGiveCash(String amount) {
    return 'Give the customer $amount in cash';
  }

  @override
  String get returnsPending =>
      'This goes back to the customer\'s card or online payment. It stays pending until a manager marks it as reversed.';

  @override
  String get returnsViewCreditNote => 'View credit note';

  @override
  String get returnsUnknown =>
      'The result is not confirmed. Try again: the same return will not be refunded twice.';

  @override
  String get returnsTryAgain => 'Try again';

  @override
  String get returnsAnother => 'Another return';

  @override
  String returnsOrderLabel(String number) {
    return 'Invoice $number';
  }

  @override
  String get reasonChangedMind => 'Customer changed their mind';

  @override
  String get reasonDamaged => 'Damaged';

  @override
  String get reasonExpired => 'Expired';

  @override
  String get reasonWrongItem => 'Wrong item';

  @override
  String get reasonPriceIssue => 'Price issue';

  @override
  String get reasonOther => 'Other';

  @override
  String get returnsNameHint => 'Product';

  @override
  String get returnsFound => 'Invoice';

  @override
  String get returnsConnection =>
      'Could not reach the server. Check the connection and try again.';

  @override
  String get weightTitle => 'Weight';

  @override
  String get weightUnit => 'kg';

  @override
  String get weightInvalid => 'Enter a weight from 0.001 to 9999.999';

  @override
  String get perKg => 'per kg';

  @override
  String get weightTapToEdit => 'Tap to change the weight';

  @override
  String get catalogProducts => 'Products';

  @override
  String get catalogAll => 'All';

  @override
  String get catalogSearchHint => 'Scan a barcode or type a product name';

  @override
  String get catalogNothing => 'No products found';

  @override
  String get catalogOutOfReach => 'Could not load products';

  @override
  String get catalogCamera => 'Camera';

  @override
  String get payDialogTitle => 'Payment';

  @override
  String get payPaidTitle => 'Sale complete';

  @override
  String get payItemsCount => 'Items';

  @override
  String get payAllocation => 'Payment';

  @override
  String get payMethodLabel => 'Method';

  @override
  String get payAmountLabel => 'Amount';

  @override
  String get payCompleteSale => 'Complete sale';

  @override
  String get payReceipt => 'Receipt';

  @override
  String get payNewSale => 'New sale';

  @override
  String get holdTooltip => 'Hold cart';

  @override
  String get holdTitle => 'Hold this cart';

  @override
  String get holdNoteHint => 'Note, e.g. customer name (optional)';

  @override
  String get holdConfirm => 'Hold';

  @override
  String get holdDone => 'Cart put on hold';

  @override
  String get heldTitle => 'Held carts';

  @override
  String get heldEmpty => 'No held carts';

  @override
  String get heldResume => 'Resume';

  @override
  String get heldDelete => 'Delete';

  @override
  String get heldSwapBody =>
      'The current cart will be put on hold so you can resume this one.';

  @override
  String get heldItemsWord => 'items';

  @override
  String get customerAdd => 'Add customer';

  @override
  String get customerTitle => 'Customer';

  @override
  String get customerSearchHint => 'Name, phone or username';

  @override
  String get customerTypeMore => 'Type at least 2 characters';

  @override
  String get customerNoMatch => 'No customer found';

  @override
  String get customerRemove => 'Remove customer';

  @override
  String get payPartTaken => 'Part taken';

  @override
  String get payPaidSoFar => 'Paid so far';

  @override
  String get payRemaining => 'Still due';

  @override
  String get payPartNote => 'Taken. Still due:';

  @override
  String get payGiveChange => 'Give change:';

  @override
  String get customerNew => 'Add customer';

  @override
  String get customerName => 'Name';

  @override
  String get customerPhone => 'Phone';

  @override
  String get customerEmail => 'Email';

  @override
  String get customerContactHint =>
      'A valid email or a phone number (8+ digits) is needed, so no fake customers are entered.';

  @override
  String get customerSaveUse => 'Save and use';

  @override
  String get customerDetails => 'Details';

  @override
  String get customerOrders => 'Orders';

  @override
  String get customerSpent => 'Total spent';

  @override
  String get customerLast => 'Last order';

  @override
  String get customerRecent => 'Recent orders';

  @override
  String get customerNoOrders => 'No orders yet';

  @override
  String get customerExisting => 'This customer already exists - selected.';

  @override
  String get payWaitQr => 'Ask the customer to scan the code and pay';

  @override
  String get payWaitCard => 'Present the card on the reader';

  @override
  String get payWaitMobile =>
      'The customer opens the link on their phone to pay';

  @override
  String get payWaitAmount => 'Waiting for payment of';

  @override
  String get payWaitCancel => 'Cancel this payment';

  @override
  String get payWaitFailed => 'The payment was not completed.';

  @override
  String get payWaitStartFailed => 'Could not start this payment';

  @override
  String get payHowToPay => 'How will the customer pay?';

  @override
  String get payCustomerLabel => 'Customer';

  @override
  String get payWalkIn => 'Walk-in customer';

  @override
  String get payAddPayment => 'Add payment';

  @override
  String get payAmountFor => 'Amount';

  @override
  String get topShiftOpen => 'Shift open';

  @override
  String get topShiftClosed => 'No shift open';

  @override
  String get toastAdded => 'Added';

  @override
  String get offlineWorking =>
      'No connection: sales are saved on this till and sent when it returns';

  @override
  String get offlineWaitingSuffix => 'sales waiting to be sent to the server';

  @override
  String get offlineSalesTitle => 'Offline sales';

  @override
  String get offlineStateWaiting => 'Waiting to send';

  @override
  String get offlineStateRefused => 'Refused by the server';

  @override
  String get offlineSendNow => 'Send now';

  @override
  String get offlineTryAgain => 'Try again';

  @override
  String get offlineNone => 'No offline sales waiting';

  @override
  String get offlineRefusedHint =>
      'Take this to your manager: the server will not accept it as it is.';

  @override
  String get printInvoice => 'Print & download invoice';

  @override
  String get printReceipt => 'Print & download receipt';

  @override
  String get printAfterSend =>
      'Receipt and invoice are available once this sale has been sent to the server';

  @override
  String get payEReceiptTitle => 'E-receipt';

  @override
  String get signInInvalid => 'Invalid username or PIN.';

  @override
  String signInInvalidLeft(int n) {
    return 'Invalid username or PIN. Attempts left before the temporary lock: $n';
  }

  @override
  String signInLockedIn(String time) {
    return 'Account temporarily locked. Try again in $time';
  }

  @override
  String get signInLockedLater =>
      'Account temporarily locked. Try again later.';

  @override
  String get payEReceiptScan =>
      'The customer scans this to see the receipt on their phone';

  @override
  String get payEReceiptOpen => 'Open e-receipt';

  @override
  String get payReceiptNotYet =>
      'This sale has not reached the server yet. Try again in a moment.';

  @override
  String get activateTitle => 'Activate this terminal';

  @override
  String get activateHint =>
      'Ask your manager for a code: Portal, then POS Terminals, then Add terminal.';

  @override
  String get activateCodeLabel => 'Device code';

  @override
  String get activateButton => 'Activate';

  @override
  String get activateScan => 'Scan QR code';

  @override
  String get activateScanTitle => 'Scan the terminal QR code';

  @override
  String get activateUseSignIn => 'Sign in with username and PIN instead';

  @override
  String get activateUseCode => 'Activate with a device code';

  @override
  String get activateRevoked =>
      'This terminal was deactivated. Ask your manager to activate it again.';

  @override
  String get activateSelfOff =>
      'This company activates terminals with a code. Ask your manager for one.';

  @override
  String get activateDone => 'Terminal activated';

  @override
  String get activateStart => 'Start';

  @override
  String get activateErrInvalid =>
      'That code isn\'t right. Check it and try again.';

  @override
  String get activateErrExpired =>
      'This code has expired. Ask your manager for a new one.';

  @override
  String get activateErrUsed =>
      'This code was already used. Ask for a new one.';

  @override
  String get activateErrRate => 'Too many tries. Wait a few minutes.';

  @override
  String get signInCompanyCode => 'Company code';

  @override
  String get signInCompanyRequired => 'Enter your company code.';

  @override
  String get poweredByWizard => 'Powered by Wizard';

  @override
  String signInWelcome(String company) {
    return 'Welcome to $company';
  }

  @override
  String get signInErrBranchAmbiguous =>
      'This account works in more than one branch. Ask your manager to fix the account.';

  @override
  String get signInErrBranchMissing =>
      'This account has no branch. Ask your manager to assign one.';

  @override
  String get signInErrTooManyTerminals =>
      'Too many new terminals were created with this account. Try again later.';

  @override
  String get signInErrNoNumber =>
      'No free terminal number is left. Ask your manager.';

  @override
  String get signInServerUnreachable => 'Can\'t reach the server.';

  @override
  String get signInRetry => 'Try again';

  @override
  String get signInServerSettings => 'Server settings';

  @override
  String get terminalInfoTitle => 'This terminal';

  @override
  String get terminalNotActivated =>
      'Not activated yet. Sign in or use a device code.';

  @override
  String get terminalDeactivate => 'Deactivate this terminal';

  @override
  String get terminalDeactivateConfirm =>
      'This device will forget its terminal and sign out. Sales not yet sent stay on the device. Continue?';

  @override
  String get catalogPhotos => 'Photos';

  @override
  String get catalogCompact => 'Compact';

  @override
  String saleNoMatch(String text) {
    return 'No match for “$text”. Check the barcode or search by name.';
  }

  @override
  String get saleRemove => 'Remove';

  @override
  String get saleCharge => 'Charge';

  @override
  String get saleHold => 'Hold sale';

  @override
  String get saleClear => 'Clear';

  @override
  String get saleCoupon => 'Coupon';

  @override
  String get topSell => 'Sell';

  @override
  String get topHeld => 'Held';

  @override
  String get topReturns => 'Returns';

  @override
  String get topShift => 'Shift';

  @override
  String get topTheme => 'Light / dark';

  @override
  String topTerminal(String number) {
    return 'Terminal $number';
  }

  @override
  String get topTodayOrders => 'Today\'s orders';

  @override
  String get discountTitle => 'Discount on this sale';

  @override
  String discountLimit(String max) {
    return 'Up to $max%';
  }

  @override
  String get discountOther => 'Other percent';

  @override
  String get discountRemove => 'Remove discount';

  @override
  String discountRow(String percent) {
    return 'Cashier discount $percent%';
  }

  @override
  String discountInvalid(String max) {
    return 'Enter a number above 0 and up to $max';
  }

  @override
  String get discountErrNotAllowed => 'You are not allowed to give a discount';

  @override
  String get discountErrAboveLimit =>
      'That is above the company\'s discount limit';

  @override
  String get discountErrTotal => 'This discount leaves nothing to pay';

  @override
  String get discountErrGeneric => 'The discount could not be applied';

  @override
  String get orderStatusPaid => 'Paid';

  @override
  String get orderStatusUnpaid => 'Not paid';

  @override
  String get orderStatusCancelled => 'Cancelled';

  @override
  String get orderStatusFailed => 'Failed';

  @override
  String get orderReturned => 'Returned';

  @override
  String get orderPrint => 'Print';

  @override
  String get orderReceipt => 'Receipt';

  @override
  String get orderInvoice => 'Invoice';

  @override
  String get ordersThisTill => 'This till';

  @override
  String get ordersBranch => 'Whole branch';

  @override
  String get ordersNone => 'No orders yet today';

  @override
  String get ordersOutOfReach =>
      'Could not load the orders. Check the connection.';

  @override
  String get ordersMore => 'Show more';

  @override
  String get ordersRefresh => 'Refresh';

  @override
  String get ordersCash => 'Cash';

  @override
  String get ordersCard => 'Card';

  @override
  String get ordersOnlineCard => 'Online card';

  @override
  String get ordersPickOne => 'Pick an order to see its items.';

  @override
  String get ordersReturnItems => 'Return items';

  @override
  String get ordersPrintReceipt => 'Print receipt';

  @override
  String get ordersPrintInvoice => 'Print invoice';

  @override
  String get ordersLoadFailed => 'Couldn\'t load this order.';

  @override
  String ordersQtyAt(String qty, String price) {
    return '$qty × $price';
  }

  @override
  String get shiftOpenTitle => 'Open a shift';

  @override
  String shiftOpenedAt(String time, String duration) {
    return 'Opened at $time · $duration';
  }

  @override
  String shiftDuration(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get shiftCardSales => 'Card sales';

  @override
  String get shiftSalesCount => 'Number of sales';

  @override
  String get shiftSalesTitle => 'Sales this shift';

  @override
  String get shiftNoMovements => 'No cash has been put in or taken out yet.';

  @override
  String get shiftNoSales => 'No sales in this shift yet.';

  @override
  String get shiftConfirmClose =>
      'Count the cash in the drawer, then close the shift.';

  @override
  String get returnsStartHint =>
      'Scan the receipt or find the invoice to see what can be returned.';

  @override
  String get settingsDemoCardReader => 'Demo card reader';

  @override
  String get settingsDemoCardReaderHint =>
      'For demos only. Card payments are approved after 2 seconds without a real reader and recorded as card sales. Never turn this on in a real shop.';

  @override
  String get returnsReceipts => 'Today\'s receipts';

  @override
  String get returnsReceiptsBranch => 'Today\'s receipts (whole branch)';

  @override
  String get returnsNoReceipts => 'No paid receipts today.';

  @override
  String returnsItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get creditPickTitle => 'Customer on account';

  @override
  String get creditSearchHint => 'Customer name or phone';

  @override
  String get creditNoLimit => 'No credit limit';

  @override
  String get creditAvailable => 'Available';

  @override
  String get creditOwes => 'Owes';

  @override
  String get creditChooseCustomer => 'Choose customer';

  @override
  String get creditCustomerLabel => 'Customer';

  @override
  String get creditNeedCustomer => 'Choose the customer first';

  @override
  String get creditOverLimit => 'More than the customer\'s available credit';

  @override
  String get creditOnAccountTo => 'On account';

  @override
  String returnsOnAccountNote(String name) {
    return 'Sold on account to $name: a return comes off what they owe first.';
  }

  @override
  String returnsCreditedToAccount(String amount, String name) {
    return '$amount taken off $name\'s account';
  }

  @override
  String get cartUnit => 'Unit';

  @override
  String get cartUnitPiece => 'Piece';

  @override
  String get topStock => 'Stock';

  @override
  String get stockAlertsTitle => 'Stock alerts';

  @override
  String get stockAlertsNone => 'Nothing low or expiring.';

  @override
  String get stockExpiry => 'Expired and expiring soon';

  @override
  String get stockLow => 'Low stock';

  @override
  String get stockExpired => 'Expired';

  @override
  String stockDaysLeft(int n) {
    return '$n days left';
  }

  @override
  String get exchangeButton => 'Exchange';

  @override
  String get exchangePickTitle => 'New items for the exchange';

  @override
  String get exchangeSearchHint => 'Search the product to give';

  @override
  String get exchangeNoItems => 'No new items yet';

  @override
  String get exchangeConfirm => 'Exchange';

  @override
  String exchangeCreditApplied(String amount) {
    return '$amount of credit used on the new sale';
  }

  @override
  String exchangeTakeMoney(String amount) {
    return 'Take $amount from the customer';
  }

  @override
  String get exchangeTakePayment => 'Take payment';

  @override
  String get exchangeEven => 'Even exchange: nothing to pay or give back';

  @override
  String subEnds(String date) {
    return 'The subscription ends on $date. Ask your manager to renew it.';
  }

  @override
  String subTrialEnds(String date) {
    return 'The free trial ends on $date. Ask your manager to subscribe.';
  }

  @override
  String subGrace(String ended, String until) {
    return 'The subscription ended on $ended. Renew it by $until.';
  }

  @override
  String get subRestricted =>
      'The subscription has ended. You can keep selling, but new tills and branches cannot be added.';

  @override
  String get subSuspended =>
      'The subscription is suspended: new sales are stopped. Returns and closing the shift still work. Contact your manager.';

  @override
  String get subRestrictedRefusal =>
      'The subscription has ended, so this cannot be added. Ask your manager to renew it.';

  @override
  String get subLimitReached =>
      'The plan allows no more tills. Ask your manager to upgrade the plan or remove a till.';

  @override
  String get subFeatureMissing =>
      'The company\'s plan does not include this. Ask your manager about upgrading.';

  @override
  String get subCheckAgain => 'Check again';
}
