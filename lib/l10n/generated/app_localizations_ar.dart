// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'Waha';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navScan => 'مسح';

  @override
  String get navCart => 'السلة';

  @override
  String get navProfile => 'الملف الشخصي';

  @override
  String get navSettings => 'الإعدادات';

  @override
  String get navStores => 'المتاجر';

  @override
  String get landingHeadline => 'امسح منتجاتك للبدء';

  @override
  String get landingSubtitle =>
      'بدون حساب، بدون انتظار — التقط المنتجات من الرف وامسحها.';

  @override
  String get ctaStartScanning => 'ابدأ المسح';

  @override
  String get ctaContinueShopping => 'متابعة التسوق';

  @override
  String get cartTitle => 'عملية البيع الحالية';

  @override
  String get cartEmptyTitle => 'ابدأ عملية بيع';

  @override
  String get cartEmptySubtitle => 'امسح الباركود أو اضغط على منتج.';

  @override
  String get cartSubtotal => 'المجموع الفرعي';

  @override
  String get cartTax => 'الضريبة';

  @override
  String get cartDiscount => 'الخصم';

  @override
  String get cartOffer => 'عرض';

  @override
  String get cartZeroDueHint => 'أضف المزيد من المنتجات للاستفادة من العرض';

  @override
  String get cartTotal => 'الإجمالي';

  @override
  String get checkoutButton => 'ادفع';

  @override
  String get devicePinDialogTitle => 'إعدادات الجهاز';

  @override
  String get devicePinSignedInAs => 'تم الدخول باسم';

  @override
  String get devicePinLabel => 'أدخل رمز PIN الخاص بالجهاز';

  @override
  String get devicePinIncorrect => 'رمز PIN غير صحيح';

  @override
  String get devicePinUnlock => 'فتح';

  @override
  String get commonOk => 'حسنًا';

  @override
  String get scanFailedTitle => 'فشل المسح';

  @override
  String scanNotFoundMessage(String barcode) {
    return 'لم يتم العثور على منتج بهذا الباركود: $barcode';
  }

  @override
  String get scanNotSellableMessage => 'هذا المنتج غير متاح للبيع حاليًا.';

  @override
  String scanFailedMessage(String error) {
    return 'فشل المسح: $error';
  }

  @override
  String get scanBlockedUnpaidTitle => 'لم يتم الدفع بعد';

  @override
  String get scanBlockedUnpaidMessage =>
      'لم تدفع قيمة هذا الطلب بعد. يرجى إتمام الدفع أولاً.';

  @override
  String get settingsShowCartMenuKiosk => 'إظهار قائمة السلة في وضع الكشك';

  @override
  String get payButton => 'ادفع';

  @override
  String get payRetry => 'إعادة محاولة الدفع';

  @override
  String get paymentDeclined => 'تم رفض الدفع';

  @override
  String get payNoMethods => 'لا توجد وسائل دفع متاحة';

  @override
  String get payNoMethodsSubtitle =>
      'يرجى التواصل مع الدعم أو المحاولة لاحقًا.';

  @override
  String get payAlreadyPaid => 'تم الدفع مسبقًا';

  @override
  String get successPaid => 'تم الدفع';

  @override
  String get successNewOrder => 'طلب جديد';

  @override
  String get successInvoiceQrLabel => 'امسح لعرض فاتورتك الإلكترونية';

  @override
  String get receiptTitle => 'الإيصال';

  @override
  String get settingsAppMode => 'وضع التطبيق';

  @override
  String get modeNormal => 'عادي';

  @override
  String get modeKiosk => 'كشك';

  @override
  String get modeShopping => 'تسوق';

  @override
  String get settingsKioskTimers => 'مؤقتات استرداد الكشك عند الخمول';

  @override
  String get settingsSaveTimers => 'حفظ المؤقتات';

  @override
  String get settingsLanguage => 'اللغة';

  @override
  String get profileTitle => 'الملف الشخصي';

  @override
  String get navBrowse => 'تصفح';

  @override
  String get browseTitle => 'المنتجات';

  @override
  String get browseEmpty => 'لا توجد منتجات لهذا المتجر.';

  @override
  String get browseLoadError => 'تعذر تحميل المنتجات.';

  @override
  String get browseRetry => 'إعادة المحاولة';

  @override
  String get browseLoadMore => 'تحميل المزيد';

  @override
  String get productDetailAddToCart => 'أضف إلى السلة';

  @override
  String get productDetailUnavailable => 'غير متاح حاليًا';

  @override
  String get authUsername => 'اسم المستخدم';

  @override
  String get authPassword => 'كلمة المرور';

  @override
  String get authRegisterTitle => 'إنشاء حساب';

  @override
  String get authLoginTitle => 'تسجيل الدخول';

  @override
  String get authRegisterCta => 'إنشاء حساب';

  @override
  String get authLoginCta => 'تسجيل الدخول';

  @override
  String get authSwitchToLogin => 'لديك حساب بالفعل؟ سجّل الدخول';

  @override
  String get authSwitchToRegister => 'جديد هنا؟ أنشئ حسابًا';

  @override
  String get authRequiredError => 'اسم المستخدم وكلمة المرور مطلوبان';

  @override
  String get authPhoneLabel => 'رقم الهاتف';

  @override
  String get authSendOtp => 'إرسال الرمز';

  @override
  String get authAdminLogin => 'دخول المشرف';

  @override
  String get authDeviceLogin => 'دخول الجهاز';

  @override
  String get authPinCode => 'الرمز السري';

  @override
  String get authDeviceLoginSubtitle =>
      'سجّل الدخول بحساب الكشك الخاص بهذا الجهاز';

  @override
  String get stores => 'المتاجر';

  @override
  String get storePickerTitle => 'اختر متجرًا';

  @override
  String get storePickerEmpty => 'لا توجد متاجر متاحة';

  @override
  String get storePickerSetDefault => 'تعيين كمتجر افتراضي';

  @override
  String get storePickerDefaultSetSuffix => 'تم تعيينه كمتجر افتراضي';

  @override
  String get storePickerGoToStore => 'الذهاب للمتجر';

  @override
  String get storePickerMakeDefault => 'تعيين افتراضي';

  @override
  String get storePickerIsDefault => 'افتراضي';

  @override
  String get storePickerCurrentStore => 'الحالي';

  @override
  String get storePickerRefreshStore => 'تحديث المتجر';

  @override
  String get storePickerRefreshed => 'تم تحديث المتجر';

  @override
  String get profileLoggedInPrefix => 'مسجّل الدخول باسم';

  @override
  String get profileGuestMessage =>
      'غير مسجّل الدخول — الشراء كضيف لا يزال يعمل.';

  @override
  String get sessionsTitle => 'الجلسات النشطة';

  @override
  String get sessionsThisDevice => 'هذا الجهاز';

  @override
  String get sessionsSignOutOthers => 'تسجيل الخروج من الأجهزة الأخرى';

  @override
  String get sessionsSignOut => 'تسجيل الخروج';

  @override
  String get sessionsEmpty => 'لا توجد جلسات';

  @override
  String get sessionsUnavailable => 'غير متاح على هذا الخادم بعد';

  @override
  String sessionsLastSeen(String when) {
    return 'آخر نشاط $when';
  }

  @override
  String get sessionsOthersDone => 'تم تسجيل الخروج من الأجهزة الأخرى';

  @override
  String get profileLogout => 'تسجيل الخروج';

  @override
  String get profileLogin => 'تسجيل الدخول';

  @override
  String get profileRegister => 'إنشاء حساب';

  @override
  String get profileChangeStore => 'تغيير المتجر';

  @override
  String get profileNoStoreSelected => 'لم يتم اختيار متجر';

  @override
  String get navOrders => 'طلباتي';

  @override
  String get navSearch => 'بحث';

  @override
  String get navCategories => 'التصنيفات';

  @override
  String get ordersTitle => 'طلباتي';

  @override
  String get ordersEmpty => 'لا طلبات بعد.';

  @override
  String get ordersLoginPrompt => 'سجّل الدخول لعرض سجل طلباتك.';

  @override
  String get searchTitle => 'البحث';

  @override
  String get searchHint => 'ابحث عن منتجات...';

  @override
  String get searchComingSoon => 'البحث قادم قريبًا.';

  @override
  String get categoriesTitle => 'التصنيفات';

  @override
  String get categoriesComingSoon => 'التصنيفات قادمة قريبًا.';

  @override
  String get viewCart => 'عرض السلة';

  @override
  String get homeSearchHint => 'ماذا تبحث عن؟';

  @override
  String get homeProducts => 'المنتجات';

  @override
  String get checkoutCreating => 'جاري إنشاء طلبك...';

  @override
  String get checkoutSelectPayment => 'اختر وسيلة الدفع';

  @override
  String get checkoutOrderSummary => 'ملخص الطلب';

  @override
  String get seeAll => 'عرض الكل';

  @override
  String get recentlyAdded => 'أحدث المنتجات';

  @override
  String get invoiceTitle => 'الفاتورة';

  @override
  String get invoicePaid => 'مدفوع';

  @override
  String get invoiceUnpaid => 'غير مدفوع';

  @override
  String get invoicePending => 'قيد الانتظار';

  @override
  String get invoiceCancelled => 'ملغى';

  @override
  String invoicePaidVia(String method) {
    return 'تم الدفع عبر $method';
  }

  @override
  String get invoiceSelectPayment => 'اختر وسيلة الدفع';

  @override
  String get invoiceDownloadPdf => 'تحميل الفاتورة';

  @override
  String get invoiceDetails => 'تفاصيل الفاتورة';

  @override
  String get invoiceItems => 'المنتجات';

  @override
  String get invoiceRef => 'المرجع';

  @override
  String get invoiceDate => 'التاريخ';

  @override
  String get invoiceStatusLabel => 'الحالة';

  @override
  String get invoiceOrderNum => 'الطلب';

  @override
  String get invoiceNewOrder => 'طلب جديد';

  @override
  String get invoiceQrHint => 'امسح للفتح في هاتفك';

  @override
  String get invoiceClosingSoon => 'الشاشة تغلق خلال';

  @override
  String get payConfirm => 'تأكيد الدفع';

  @override
  String get payProcessing => 'جاري معالجة الدفع...';

  @override
  String get payWaiting => 'في انتظار تأكيد الدفع...';

  @override
  String get payCheckNow => 'دفعت — تحقق الآن';

  @override
  String get payOpenedBrowser => 'أكمل الدفع في التبويب الذي فُتح.';

  @override
  String get language => 'اللغة';

  @override
  String get shareInvoice => 'مشاركة الفاتورة';

  @override
  String get shareCopyLink => 'نسخ الرابط';

  @override
  String get shareLinkCopied => 'تم نسخ الرابط';

  @override
  String get commonCancel => 'إلغاء';

  @override
  String get perUnit => 'للوحدة';

  @override
  String get kioskIdleTitle => 'هل لا تزال هنا؟';

  @override
  String kioskIdleBeforeBody(int seconds) {
    return 'ستُعاد تهيئة الجلسة خلال $seconds ثوانٍ.';
  }

  @override
  String kioskIdleAfterBody(int seconds) {
    return 'ستُغلق هذه الشاشة خلال $seconds ثوانٍ.';
  }

  @override
  String get kioskIdleContinue => 'متابعة';

  @override
  String get kioskIdleNewOrder => 'بدء طلب جديد';

  @override
  String get kioskPaidTitle => 'تم استلام الدفع';

  @override
  String get kioskPaidScanHint => 'امسح لفتح الفاتورة الإلكترونية';

  @override
  String kioskPaidClosingIn(int seconds) {
    return 'تغلق الشاشة خلال $seconds ث';
  }

  @override
  String get kioskPaidResetTimer => 'أعطني مزيداً من الوقت';

  @override
  String get kioskPaidNewOrder => 'طلب جديد';

  @override
  String get terminalTitle => 'جهاز الدفع';

  @override
  String get terminalConnecting => 'جارٍ الاتصال بجهاز الدفع…';

  @override
  String get terminalNotConnected => 'جهاز الدفع غير متصل — تحقق من كابل USB.';

  @override
  String get terminalSwipeCard => 'مرر أو قرّب البطاقة على جهاز الدفع';

  @override
  String terminalPreviousPaymentPending(int seconds) {
    return 'جارٍ تجهيز جهاز الدفع. يرجى الانتظار $seconds ثانية…';
  }

  @override
  String get terminalNotReady =>
      'جهاز الدفع غير جاهز. يرجى المحاولة بعد قليل أو طلب المساعدة من الموظف.';

  @override
  String autoRestartMessage(int seconds) {
    return 'إعادة التشغيل خلال $seconds ثانية';
  }

  @override
  String get autoRestartNotNow => 'ليس الآن';

  @override
  String get autoRestartNow => 'أعد التشغيل الآن';

  @override
  String terminalBusyTryLater(int seconds) {
    return 'جهاز الدفع غير جاهز. يرجى المحاولة مرة أخرى بعد $seconds ثوانٍ.';
  }

  @override
  String terminalSessionStartFailed(String error) {
    return 'فشل بدء الجلسة: $error';
  }

  @override
  String terminalApprovedNotRecorded(String error) {
    return 'تمت الموافقة على الجهاز لكن تعذّر تسجيلها ($error) — لا تُعد المحاولة، تواصل مع الدعم.';
  }

  @override
  String get terminalPaymentFailedTitle => 'فشلت عملية الدفع';

  @override
  String get terminalClose => 'إغلاق';

  @override
  String get invoiceDueLabel => 'المستحق';

  @override
  String get adminPaymentMethods => 'وسائل الدفع';

  @override
  String get adminPaymentMethodsHint =>
      'تفعيل أو تعطيل وسائل الدفع لهذا المتجر.';

  @override
  String get adminPaymentMethodsSaving => 'جارٍ الحفظ…';

  @override
  String get mobilePaymentScanHint => 'امسح للدفع عبر هاتفك';

  @override
  String get mobilePaymentPolling => 'في انتظار الدفع…';

  @override
  String get qrPayTitle => 'امسح للدفع';

  @override
  String get qrPayInstruction =>
      'امسح رمز الاستجابة السريعة بهاتفك لإتمام الدفع.';

  @override
  String get qrPayWaiting => 'في انتظار الدفع…';

  @override
  String get qrPayExpired => 'انتهت صلاحية رابط الدفع';

  @override
  String get qrPayExpiredBody =>
      'انتهت صلاحية رمز الاستجابة السريعة. يرجى العودة والمحاولة مرة أخرى.';

  @override
  String get qrPayConfirmed => 'تم تأكيد الدفع';

  @override
  String get qrPayCancel => 'إلغاء';

  @override
  String get qrPayGoBack => 'العودة';

  @override
  String get qrPayCancelConfirm => 'إلغاء هذه العملية والعودة؟';

  @override
  String get qrPayCancelContinue => 'الاستمرار في الانتظار';

  @override
  String qrPayExpiresIn(String minutes, String seconds) {
    return 'تنتهي خلال $minutes:$seconds';
  }

  @override
  String get couponButtonTooltip => 'كوبون';

  @override
  String get couponSheetTitle => 'هل لديك كوبون؟';

  @override
  String get couponCodeHint => 'رمز الكوبون';

  @override
  String get couponApply => 'تطبيق';

  @override
  String get couponRemove => 'إزالة الكوبون';

  @override
  String get couponRowLabel => 'الكوبون';

  @override
  String get couponAppliedMessage => 'تم تطبيق الكوبون';

  @override
  String get clearCartTooltip => 'تفريغ السلة';

  @override
  String get couponErrNotFound => 'رمز الكوبون غير صحيح.';

  @override
  String get couponErrDisabled => 'هذا الكوبون غير مفعّل.';

  @override
  String get couponErrNotYetValid => 'هذا الكوبون لم يبدأ سريانه بعد.';

  @override
  String get couponErrExpired => 'انتهت صلاحية هذا الكوبون.';

  @override
  String get couponErrWrongStore => 'هذا الكوبون غير صالح في هذا الفرع.';

  @override
  String get couponErrUsageLimit =>
      'وصل هذا الكوبون إلى الحد الأقصى للاستخدام.';

  @override
  String get couponErrUserLimit =>
      'لقد استخدمت هذا الكوبون الحد الأقصى المسموح به.';

  @override
  String get couponErrAmountExhausted => 'لم يعد هناك خصم متبقٍ لهذا الكوبون.';

  @override
  String get couponErrMinimumOrder =>
      'قيمة سلتك أقل من الحد الأدنى لهذا الكوبون.';

  @override
  String get couponErrNotCombinable =>
      'لا يمكن دمج هذا الكوبون مع العروض المطبّقة.';

  @override
  String get couponErrNotApplicable =>
      'لا يوجد في سلتك منتج يشمله هذا الكوبون.';

  @override
  String get couponErrTotalNotPositive =>
      'يجب أن يكون الإجمالي بعد الكوبون أكبر من صفر.';

  @override
  String get couponErrGeneric => 'تعذّر تطبيق الكوبون.';

  @override
  String get priceIncVat => 'شامل الضريبة';

  @override
  String get priceExcVat => 'غير شامل الضريبة';

  @override
  String get couponScanTitle => 'مسح رمز الكوبون';

  @override
  String get couponScanTooltip => 'المسح بالكاميرا';

  @override
  String get cartCheckoutButton => 'إتمام الطلب';

  @override
  String get checkoutTitle => 'إتمام الطلب';

  @override
  String get checkoutDeliveryTitle => 'طريقة الاستلام';

  @override
  String get shipPickup => 'الاستلام من الفرع';

  @override
  String get shipPickupHint => 'استلم طلبك من الفرع';

  @override
  String get shipFree => 'توصيل مجاني';

  @override
  String get shipFreeHint => 'يصلك الطلب إلى عنوانك';

  @override
  String get shipAddressRequired => 'اختر عنواناً أولاً';

  @override
  String get shipNotAvailable => 'غير متاح لهذا الطلب';

  @override
  String get shipUnavailableNotice =>
      'خيارات التوصيل غير متاحة. يرجى تسجيل الدخول مرة أخرى.';

  @override
  String get shipLabel => 'الشحن';

  @override
  String get shipFreeAmount => 'مجاني';

  @override
  String get checkoutAddressTitle => 'عنوان التوصيل';

  @override
  String get checkoutNoAddress => 'لم يتم اختيار عنوان';

  @override
  String get checkoutChangeAddress => 'تغيير';

  @override
  String get checkoutAddAddress => 'إضافة عنوان';

  @override
  String get checkoutPlaceOrder => 'تأكيد الطلب';

  @override
  String get shipErrNotAvailable =>
      'التوصيل غير متاح لهذا العنوان أو هذا الطلب.';

  @override
  String get addressesTitle => 'عناويني';

  @override
  String get addressesEmpty => 'لا توجد عناوين محفوظة بعد.';

  @override
  String get addressDefaultChip => 'الافتراضي';

  @override
  String get addressMakeDefault => 'تعيين كافتراضي';

  @override
  String get addressEdit => 'تعديل';

  @override
  String get addressDelete => 'حذف';

  @override
  String get addressDeleteConfirm => 'هل تريد حذف هذا العنوان؟';

  @override
  String get addressNew => 'عنوان جديد';

  @override
  String get addressEditTitle => 'تعديل العنوان';

  @override
  String get addressSave => 'حفظ';

  @override
  String get addressFieldLabel => 'الاسم (المنزل، العمل…)';

  @override
  String get addressFieldRecipient => 'اسم المستلم';

  @override
  String get addressFieldPhone => 'رقم الجوال';

  @override
  String get addressFieldBuilding => 'رقم المبنى';

  @override
  String get addressFieldStreet => 'الشارع';

  @override
  String get addressFieldSecondary => 'الرقم الإضافي';

  @override
  String get addressFieldDistrict => 'الحي';

  @override
  String get addressFieldCity => 'المدينة';

  @override
  String get addressFieldPostal => 'الرمز البريدي';

  @override
  String get addressFieldNotes => 'معلومات إضافية';

  @override
  String get addressFieldDefault => 'اجعله عنواني الافتراضي';

  @override
  String get addressRequiredField => 'مطلوب';

  @override
  String get addressInvalidPhone => 'أدخل رقم جوال صحيح';

  @override
  String get addressLimitReached => 'وصلت إلى الحد الأقصى من العناوين.';

  @override
  String get invoiceDeliveryTitle => 'التوصيل';

  @override
  String get invoiceDeliveryAddress => 'عنوان التوصيل';

  @override
  String get commonDelete => 'حذف';

  @override
  String get sessionStartingTitle => 'جارٍ بدء جلستك…';

  @override
  String get sessionStartingHint =>
      'تعذّر إنشاء جلستك حتى الآن. نحاول مرة أخرى.';

  @override
  String get sessionRetry => 'حاول الآن';

  @override
  String get cashierLoginTitle => 'تسجيل دخول الكاشير';

  @override
  String get cashierLoginRequired => 'اسم المستخدم والرمز السري مطلوبان';

  @override
  String get cashierSignIn => 'تسجيل الدخول';

  @override
  String get cashierSignOut => 'تسجيل الخروج';

  @override
  String get terminalNotSetUp =>
      'لم يتم إعداد هذا الجهاز بعد. افتح الإعدادات وأدخل رقم الجهاز ورقم المنشأة.';

  @override
  String terminalSummary(int terminalId) {
    return 'الجهاز $terminalId';
  }

  @override
  String get terminalSetupTitle => 'إعداد الجهاز';

  @override
  String get terminalIdLabel => 'رقم الجهاز';

  @override
  String get organizationIdLabel => 'رقم المنشأة';

  @override
  String get terminalSave => 'حفظ الجهاز';

  @override
  String get terminalSaved => 'تم حفظ الجهاز';

  @override
  String get terminalInvalid => 'أدخل أرقامًا صحيحة في الحقلين';

  @override
  String get terminalSetupHint =>
      'اطلب هذه الأرقام من المسؤول. الجهاز هو هذا الجهاز؛ والكاشير يسجّل الدخول بشكل منفصل.';

  @override
  String get saleEnterBarcode => 'أدخل الباركود';

  @override
  String get saleAddCode => 'إضافة';

  @override
  String get saleQuantityTitle => 'الكمية';

  @override
  String get saleQuantitySet => 'تعيين';

  @override
  String get saleQuantityInvalid => 'أدخل رقمًا صحيحًا من 1 إلى 9999';

  @override
  String saleItemsCount(int count) {
    return '$count أصناف';
  }

  @override
  String get cashTitle => 'الدفع نقدًا';

  @override
  String get cashTotalDue => 'المبلغ المطلوب';

  @override
  String get cashReceived => 'المبلغ المستلم';

  @override
  String get cashChange => 'الباقي';

  @override
  String get cashExact => 'المبلغ بالضبط';

  @override
  String get cashConfirm => 'استلام الدفعة';

  @override
  String get cashShort => 'أقل من الإجمالي';

  @override
  String get cashChangeDueTitle => 'الباقي للعميل';

  @override
  String cashChangeDueBody(String amount) {
    return 'أعطِ العميل $amount';
  }

  @override
  String get shiftTitle => 'الوردية';

  @override
  String get shiftNoPermission => 'ليست لديك صلاحية التعامل مع درج النقد.';

  @override
  String get shiftNoneOpen => 'لا توجد وردية مفتوحة على هذا الجهاز';

  @override
  String get shiftOpenButton => 'فتح وردية';

  @override
  String get shiftOpeningFloat => 'النقد الافتتاحي في الدرج';

  @override
  String shiftOpenedBy(String name) {
    return 'فتحها $name';
  }

  @override
  String shiftOtherCashier(String name) {
    return 'هذه الوردية تخص $name. اطلب من المدير إغلاقها.';
  }

  @override
  String get shiftCashSales => 'المبيعات النقدية';

  @override
  String get shiftRefunds => 'المرتجعات النقدية';

  @override
  String get shiftPaidIn => 'نقد مُدخَل';

  @override
  String get shiftPaidOut => 'نقد مسحوب';

  @override
  String get shiftExpected => 'المتوقع في الدرج';

  @override
  String get shiftCashIn => 'إدخال نقد';

  @override
  String get shiftCashOut => 'سحب نقد';

  @override
  String get shiftAmount => 'المبلغ';

  @override
  String get shiftReason => 'السبب';

  @override
  String get shiftCloseButton => 'إغلاق الوردية';

  @override
  String get shiftCountedCash => 'النقد المعدود في الدرج';

  @override
  String get shiftNote => 'ملاحظة (اختياري)';

  @override
  String get shiftClosedTitle => 'تم إغلاق الوردية';

  @override
  String get shiftCounted => 'المعدود';

  @override
  String get shiftDifference => 'الفرق';

  @override
  String shiftShort(String amount) {
    return 'عجز بقيمة $amount';
  }

  @override
  String shiftOver(String amount) {
    return 'زيادة بقيمة $amount';
  }

  @override
  String get shiftMatch => 'مطابق تمامًا';

  @override
  String get shiftBannerNone => 'لا توجد وردية مفتوحة';

  @override
  String get shiftStillOpenTitle => 'ورديتك ما زالت مفتوحة';

  @override
  String get shiftStillOpenBody => 'تسجيل الخروج دون إغلاقها؟';

  @override
  String get shiftSignOutAnyway => 'تسجيل الخروج';

  @override
  String get shiftInvalidAmount => 'أدخل مبلغًا';

  @override
  String get shiftReasonRequired => 'أدخل السبب';

  @override
  String get shiftMovementsTitle => 'إدخال وسحب النقد';

  @override
  String get shiftDone => 'تم';

  @override
  String get shiftNeededToSell => 'افتح وردية لتبدأ البيع';

  @override
  String get payLeaveTitle => 'مغادرة الدفع؟';

  @override
  String get payLeaveBody =>
      'لم يتم دفع هذه العملية بعد. الرجوع يلغي الطلب غير المدفوع ويعيد الأصناف إلى السلة.';

  @override
  String get payLeaveStay => 'البقاء';

  @override
  String get payLeaveBack => 'العودة إلى السلة';

  @override
  String get payLeaveFailed =>
      'تعذّر إلغاء الطلب. تحقق من الاتصال وحاول مرة أخرى.';

  @override
  String get payLeaveAlreadyPaid =>
      'تم دفع هذا الطلب للتو، لذا لا يمكن إلغاؤه.';

  @override
  String get payUnknownTitle => 'لم يتم تأكيد الدفع';

  @override
  String get payUnknownBody =>
      'انقطع الاتصال، فلم نتمكن من معرفة ما إذا تمت عملية الدفع. تحقق مرة أخرى قبل استلام المال مجددًا.';

  @override
  String get payCheckAgain => 'تحقق مرة أخرى';

  @override
  String get payChecking => 'جارٍ التحقق من الدفع…';

  @override
  String get payConfirmedLate => 'تمت عملية الدفع.';

  @override
  String paidWith(String method) {
    return 'تم الدفع بواسطة $method';
  }

  @override
  String get paidChangeGiven => 'الباقي المُسلَّم';

  @override
  String get invoiceView => 'عرض الفاتورة';

  @override
  String get returnsTitle => 'مرتجع عميل';

  @override
  String get returnsFindHint => 'امسح رمز الإيصال أو اكتب رقم الفاتورة';

  @override
  String get returnsFind => 'بحث';

  @override
  String get returnsNotFound => 'لم يتم العثور على الفاتورة.';

  @override
  String get returnsNoSearchRights =>
      'لا يمكنك البحث برقم الفاتورة. امسح الرمز الموجود على الإيصال.';

  @override
  String get returnsPickInvoice => 'اختر الفاتورة';

  @override
  String get returnsNotPaid => 'يمكن إرجاع الطلب المدفوع فقط.';

  @override
  String get returnsNothingLeft => 'لا يوجد شيء متبقٍ للإرجاع في هذا الطلب.';

  @override
  String returnsAlready(String qty) {
    return 'تم إرجاعه سابقًا: $qty';
  }

  @override
  String returnsReturnable(String qty) {
    return 'يمكن إرجاع: $qty';
  }

  @override
  String get returnsRestock => 'إعادته إلى المخزون';

  @override
  String get returnsReason => 'السبب';

  @override
  String get returnsNote => 'ملاحظة (اختياري)';

  @override
  String get returnsRefundCash => 'يُسترد نقدًا';

  @override
  String get returnsRefundOriginal =>
      'يُسترد إلى وسيلة الدفع الأصلية (بطاقة أو إلكتروني)';

  @override
  String returnsAbout(String amount) {
    return 'حوالي $amount';
  }

  @override
  String get returnsRefundButton => 'استرداد';

  @override
  String get returnsConfirmTitle => 'تنفيذ هذا المرتجع؟';

  @override
  String returnsConfirmBody(String amount, int count) {
    return 'استرداد حوالي $amount مقابل $count صنف.';
  }

  @override
  String get returnsNothingSelected => 'اختر صنفًا واحدًا على الأقل للإرجاع.';

  @override
  String get returnsDoneTitle => 'تم تسجيل المرتجع';

  @override
  String returnsCreditNote(String number) {
    return 'إشعار دائن $number';
  }

  @override
  String returnsGiveCash(String amount) {
    return 'أعطِ العميل $amount نقدًا';
  }

  @override
  String get returnsPending =>
      'يعود هذا المبلغ إلى بطاقة العميل أو الدفع الإلكتروني. يبقى معلقًا حتى يؤكد المدير إتمام الاسترداد.';

  @override
  String get returnsViewCreditNote => 'عرض إشعار الدائن';

  @override
  String get returnsUnknown =>
      'لم تتأكد النتيجة. حاول مرة أخرى: لن يُسترد المرتجع نفسه مرتين.';

  @override
  String get returnsTryAgain => 'حاول مرة أخرى';

  @override
  String get returnsAnother => 'مرتجع آخر';

  @override
  String returnsOrderLabel(String number) {
    return 'الفاتورة $number';
  }

  @override
  String get reasonChangedMind => 'غيّر العميل رأيه';

  @override
  String get reasonDamaged => 'تالف';

  @override
  String get reasonExpired => 'منتهي الصلاحية';

  @override
  String get reasonWrongItem => 'صنف خاطئ';

  @override
  String get reasonPriceIssue => 'مشكلة في السعر';

  @override
  String get reasonOther => 'أخرى';

  @override
  String get returnsNameHint => 'المنتج';

  @override
  String get returnsFound => 'الفاتورة';

  @override
  String get returnsConnection =>
      'تعذّر الوصول إلى الخادم. تحقق من الاتصال وحاول مرة أخرى.';

  @override
  String get weightTitle => 'الوزن';

  @override
  String get weightUnit => 'كجم';

  @override
  String get weightInvalid => 'أدخل وزنًا من 0.001 إلى 9999.999';

  @override
  String get perKg => 'للكيلو';

  @override
  String get weightTapToEdit => 'اضغط لتغيير الوزن';

  @override
  String get catalogProducts => 'المنتجات';

  @override
  String get catalogAll => 'الكل';

  @override
  String get catalogSearchHint => 'امسح الباركود أو اكتب اسم المنتج';

  @override
  String get catalogNothing => 'لا توجد منتجات';

  @override
  String get catalogOutOfReach => 'تعذّر تحميل المنتجات';

  @override
  String get catalogCamera => 'الكاميرا';

  @override
  String get payDialogTitle => 'الدفع';

  @override
  String get payPaidTitle => 'تم البيع';

  @override
  String get payItemsCount => 'عدد الأصناف';

  @override
  String get payAllocation => 'الدفع';

  @override
  String get payMethodLabel => 'الطريقة';

  @override
  String get payAmountLabel => 'المبلغ';

  @override
  String get payCompleteSale => 'إتمام البيع';

  @override
  String get payReceipt => 'الإيصال';

  @override
  String get payNewSale => 'بيع جديد';

  @override
  String get holdTooltip => 'تعليق السلة';

  @override
  String get holdTitle => 'تعليق هذه السلة';

  @override
  String get holdNoteHint => 'ملاحظة، مثل اسم العميل (اختياري)';

  @override
  String get holdConfirm => 'تعليق';

  @override
  String get holdDone => 'تم تعليق السلة';

  @override
  String get heldTitle => 'السلال المعلّقة';

  @override
  String get heldEmpty => 'لا توجد سلال معلّقة';

  @override
  String get heldResume => 'استئناف';

  @override
  String get heldDelete => 'حذف';

  @override
  String get heldSwapBody => 'ستُعلَّق السلة الحالية لتتمكن من استئناف هذه.';

  @override
  String get heldItemsWord => 'صنف';

  @override
  String get customerAdd => 'إضافة عميل';

  @override
  String get customerTitle => 'العميل';

  @override
  String get customerSearchHint => 'الاسم أو الهاتف أو اسم المستخدم';

  @override
  String get customerTypeMore => 'اكتب حرفين على الأقل';

  @override
  String get customerNoMatch => 'لا يوجد عميل';

  @override
  String get customerRemove => 'إزالة العميل';

  @override
  String get payPartTaken => 'تم استلام جزء';

  @override
  String get payPaidSoFar => 'المدفوع حتى الآن';

  @override
  String get payRemaining => 'المتبقي';

  @override
  String get payPartNote => 'تم. المتبقي:';

  @override
  String get payGiveChange => 'الباقي للعميل:';

  @override
  String get customerNew => 'إضافة عميل';

  @override
  String get customerName => 'الاسم';

  @override
  String get customerPhone => 'الهاتف';

  @override
  String get customerEmail => 'البريد الإلكتروني';

  @override
  String get customerContactHint =>
      'يلزم بريد إلكتروني صحيح أو رقم هاتف (8 أرقام على الأقل) حتى لا تُدخل بيانات وهمية.';

  @override
  String get customerSaveUse => 'حفظ واستخدام';

  @override
  String get customerDetails => 'التفاصيل';

  @override
  String get customerOrders => 'عدد الطلبات';

  @override
  String get customerSpent => 'إجمالي المشتريات';

  @override
  String get customerLast => 'آخر طلب';

  @override
  String get customerRecent => 'آخر الطلبات';

  @override
  String get customerNoOrders => 'لا توجد طلبات بعد';

  @override
  String get customerExisting => 'العميل موجود مسبقاً - تم اختياره.';

  @override
  String get payWaitQr => 'اطلب من العميل مسح الرمز والدفع';

  @override
  String get payWaitCard => 'قدّم البطاقة على القارئ';

  @override
  String get payWaitMobile => 'يفتح العميل الرابط على هاتفه ليدفع';

  @override
  String get payWaitAmount => 'بانتظار دفع';

  @override
  String get payWaitCancel => 'إلغاء هذه الدفعة';

  @override
  String get payWaitFailed => 'لم تكتمل الدفعة.';

  @override
  String get payWaitStartFailed => 'تعذّر بدء هذه الدفعة';

  @override
  String get payHowToPay => 'كيف سيدفع العميل؟';

  @override
  String get payCustomerLabel => 'العميل';

  @override
  String get payWalkIn => 'عميل عابر';

  @override
  String get payAddPayment => 'إضافة دفعة';

  @override
  String get payAmountFor => 'المبلغ';

  @override
  String get topShiftOpen => 'الوردية مفتوحة';

  @override
  String get topShiftClosed => 'لا توجد وردية مفتوحة';

  @override
  String get toastAdded => 'تمت إضافة';

  @override
  String get offlineWorking =>
      'لا يوجد اتصال: تُحفظ المبيعات على هذا الجهاز وتُرسل عند عودته';

  @override
  String get offlineWaitingSuffix => 'مبيعات بانتظار الإرسال إلى الخادم';

  @override
  String get offlineSalesTitle => 'المبيعات المحفوظة على الجهاز';

  @override
  String get offlineStateWaiting => 'بانتظار الإرسال';

  @override
  String get offlineStateRefused => 'رفضها الخادم';

  @override
  String get offlineSendNow => 'أرسل الآن';

  @override
  String get offlineTryAgain => 'حاول مجدداً';

  @override
  String get offlineNone => 'لا توجد مبيعات بانتظار الإرسال';

  @override
  String get offlineRefusedHint =>
      'أحِل هذه إلى المدير: لن يقبلها الخادم كما هي.';

  @override
  String get printInvoice => 'طباعة وتحميل الفاتورة';

  @override
  String get printReceipt => 'طباعة وتحميل الإيصال';

  @override
  String get printAfterSend =>
      'الإيصال والفاتورة متاحان بعد إرسال هذا البيع إلى الخادم';

  @override
  String get payEReceiptTitle => 'الإيصال الإلكتروني';

  @override
  String get signInInvalid => 'اسم المستخدم أو الرقم السري غير صحيح.';

  @override
  String signInInvalidLeft(int n) {
    return 'اسم المستخدم أو الرقم السري غير صحيح. المحاولات المتبقية قبل القفل المؤقت: $n';
  }

  @override
  String signInLockedIn(String time) {
    return 'الحساب مقفل مؤقتاً. حاول بعد $time';
  }

  @override
  String get signInLockedLater => 'الحساب مقفل مؤقتاً. حاول لاحقاً.';

  @override
  String get payEReceiptScan => 'يمسح الزبون الرمز ليرى إيصاله على هاتفه';

  @override
  String get payEReceiptOpen => 'فتح الإيصال الإلكتروني';

  @override
  String get payReceiptNotYet =>
      'لم يصل هذا البيع إلى الخادم بعد. حاول بعد قليل.';

  @override
  String get activateTitle => 'تفعيل هذا الجهاز';

  @override
  String get activateHint =>
      'اطلب الرمز من المدير: البوابة، ثم أجهزة نقاط البيع، ثم إضافة جهاز.';

  @override
  String get activateCodeLabel => 'رمز الجهاز';

  @override
  String get activateButton => 'تفعيل';

  @override
  String get activateScan => 'مسح رمز QR';

  @override
  String get activateScanTitle => 'امسح رمز QR الخاص بالجهاز';

  @override
  String get activateUseSignIn => 'تسجيل الدخول باسم المستخدم والرقم السري';

  @override
  String get activateUseCode => 'التفعيل برمز الجهاز';

  @override
  String get activateRevoked =>
      'تم إلغاء تفعيل هذا الجهاز. اطلب من المدير تفعيله من جديد.';

  @override
  String get activateSelfOff =>
      'هذه الشركة تفعّل الأجهزة برمز. اطلب رمزًا من المدير.';

  @override
  String get activateDone => 'تم تفعيل الجهاز';

  @override
  String get activateStart => 'ابدأ';

  @override
  String get activateErrInvalid => 'الرمز غير صحيح. تحقق منه وحاول مرة أخرى.';

  @override
  String get activateErrExpired =>
      'انتهت صلاحية الرمز. اطلب رمزًا جديدًا من المدير.';

  @override
  String get activateErrUsed =>
      'تم استخدام هذا الرمز من قبل. اطلب رمزًا جديدًا.';

  @override
  String get activateErrRate => 'محاولات كثيرة. انتظر بضع دقائق.';

  @override
  String get signInCompanyCode => 'رمز الشركة';

  @override
  String get signInCompanyRequired => 'أدخل رمز الشركة.';

  @override
  String get poweredByWizard => 'بدعم من ويزارد';

  @override
  String signInWelcome(String company) {
    return 'مرحبًا بك في $company';
  }

  @override
  String get signInErrBranchAmbiguous =>
      'هذا الحساب يعمل في أكثر من فرع. اطلب من المدير تصحيح الحساب.';

  @override
  String get signInErrBranchMissing =>
      'هذا الحساب بلا فرع. اطلب من المدير تحديد فرع.';

  @override
  String get signInErrTooManyTerminals =>
      'تم إنشاء أجهزة جديدة كثيرة بهذا الحساب. حاول لاحقًا.';

  @override
  String get signInErrNoNumber => 'لا يوجد رقم جهاز متاح. اطلب من المدير.';

  @override
  String get signInServerUnreachable => 'لا يمكن الوصول إلى الخادم.';

  @override
  String get signInRetry => 'حاول مرة أخرى';

  @override
  String get signInServerSettings => 'إعدادات الخادم';

  @override
  String get terminalInfoTitle => 'هذا الجهاز';

  @override
  String get terminalNotActivated =>
      'لم يتم التفعيل بعد. سجّل الدخول أو استخدم رمز الجهاز.';

  @override
  String get terminalDeactivate => 'إلغاء تفعيل هذا الجهاز';

  @override
  String get terminalDeactivateConfirm =>
      'سينسى هذا الجهاز تفعيله ويسجّل الخروج. تبقى المبيعات غير المرسلة على الجهاز. هل تتابع؟';

  @override
  String get catalogPhotos => 'صور';

  @override
  String get catalogCompact => 'مضغوط';

  @override
  String saleNoMatch(String text) {
    return 'لا نتيجة لـ «$text». تحقق من الباركود أو ابحث بالاسم.';
  }

  @override
  String get saleRemove => 'إزالة';

  @override
  String get saleCharge => 'ادفع';

  @override
  String get saleHold => 'تعليق البيع';

  @override
  String get saleClear => 'مسح';

  @override
  String get saleCoupon => 'قسيمة';

  @override
  String get topSell => 'بيع';

  @override
  String get topHeld => 'المعلّقة';

  @override
  String get topReturns => 'المرتجعات';

  @override
  String get topShift => 'الوردية';

  @override
  String get topTheme => 'فاتح / داكن';

  @override
  String topTerminal(String number) {
    return 'الجهاز $number';
  }

  @override
  String get topTodayOrders => 'طلبات اليوم';

  @override
  String get discountTitle => 'خصم على هذا البيع';

  @override
  String discountLimit(String max) {
    return 'حتى $max%';
  }

  @override
  String get discountOther => 'نسبة أخرى';

  @override
  String get discountRemove => 'إزالة الخصم';

  @override
  String discountRow(String percent) {
    return 'خصم الكاشير $percent%';
  }

  @override
  String discountInvalid(String max) {
    return 'أدخل رقمًا أكبر من 0 وحتى $max';
  }

  @override
  String get discountErrNotAllowed => 'لا تملك صلاحية منح خصم';

  @override
  String get discountErrAboveLimit => 'النسبة أعلى من حد الخصم في الشركة';

  @override
  String get discountErrTotal => 'هذا الخصم لا يبقي مبلغًا للدفع';

  @override
  String get discountErrGeneric => 'تعذر تطبيق الخصم';

  @override
  String get orderStatusPaid => 'مدفوع';

  @override
  String get orderStatusUnpaid => 'غير مدفوع';

  @override
  String get orderStatusCancelled => 'ملغى';

  @override
  String get orderStatusFailed => 'فشل';

  @override
  String get orderReturned => 'مرتجع';

  @override
  String get orderPrint => 'طباعة';

  @override
  String get orderReceipt => 'إيصال';

  @override
  String get orderInvoice => 'فاتورة';

  @override
  String get ordersThisTill => 'هذا الجهاز';

  @override
  String get ordersBranch => 'الفرع كله';

  @override
  String get ordersNone => 'لا توجد طلبات اليوم';

  @override
  String get ordersOutOfReach => 'تعذر تحميل الطلبات. تحقق من الاتصال.';

  @override
  String get ordersMore => 'عرض المزيد';

  @override
  String get ordersRefresh => 'تحديث';

  @override
  String get ordersCash => 'نقدًا';

  @override
  String get ordersCard => 'بطاقة';

  @override
  String get ordersOnlineCard => 'بطاقة إلكترونية';

  @override
  String get ordersPickOne => 'اختر طلبًا لعرض أصنافه.';

  @override
  String get ordersReturnItems => 'إرجاع أصناف';

  @override
  String get ordersPrintReceipt => 'طباعة الإيصال';

  @override
  String get ordersPrintInvoice => 'طباعة الفاتورة';

  @override
  String get ordersLoadFailed => 'تعذّر تحميل هذا الطلب.';

  @override
  String ordersQtyAt(String qty, String price) {
    return '$qty × $price';
  }

  @override
  String get shiftOpenTitle => 'فتح وردية';

  @override
  String shiftOpenedAt(String time, String duration) {
    return 'فُتحت الساعة $time · $duration';
  }

  @override
  String shiftDuration(int hours, int minutes) {
    return '$hours س $minutes د';
  }

  @override
  String get shiftCardSales => 'مبيعات البطاقة';

  @override
  String get shiftSalesCount => 'عدد المبيعات';

  @override
  String get shiftSalesTitle => 'مبيعات هذه الوردية';

  @override
  String get shiftNoMovements => 'لم يُضف أو يُسحب أي نقد بعد.';

  @override
  String get shiftNoSales => 'لا توجد مبيعات في هذه الوردية بعد.';

  @override
  String get shiftConfirmClose => 'عُدّ النقد في الدرج، ثم أغلق الوردية.';

  @override
  String get returnsStartHint =>
      'امسح الإيصال أو ابحث عن الفاتورة لعرض ما يمكن إرجاعه.';

  @override
  String get settingsDemoCardReader => 'قارئ بطاقات تجريبي';

  @override
  String get settingsDemoCardReaderHint =>
      'للعروض فقط. تتم الموافقة على الدفع بالبطاقة بعد ثانيتين دون قارئ حقيقي وتُسجَّل كمبيعات بطاقة. لا تفعّله في متجر حقيقي.';

  @override
  String get returnsReceipts => 'إيصالات اليوم';

  @override
  String get returnsReceiptsBranch => 'إيصالات اليوم (الفرع كاملًا)';

  @override
  String get returnsNoReceipts => 'لا توجد إيصالات مدفوعة اليوم.';

  @override
  String returnsItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count صنفًا',
      few: '$count أصناف',
      two: 'صنفان',
      one: 'صنف واحد',
    );
    return '$_temp0';
  }

  @override
  String get creditPickTitle => 'عميل على الحساب';

  @override
  String get creditSearchHint => 'اسم العميل أو هاتفه';

  @override
  String get creditNoLimit => 'بلا حد ائتمان';

  @override
  String get creditAvailable => 'المتاح';

  @override
  String get creditOwes => 'عليه';

  @override
  String get creditChooseCustomer => 'اختر العميل';

  @override
  String get creditCustomerLabel => 'العميل';

  @override
  String get creditNeedCustomer => 'اختر العميل أولاً';

  @override
  String get creditOverLimit => 'أكبر من الائتمان المتاح للعميل';

  @override
  String get creditOnAccountTo => 'على حساب';

  @override
  String returnsOnAccountNote(String name) {
    return 'بيع آجل للعميل $name: يُخصم المرتجع من دينه أولاً.';
  }

  @override
  String returnsCreditedToAccount(String amount, String name) {
    return 'خُصم $amount من حساب $name';
  }

  @override
  String get cartUnit => 'الوحدة';

  @override
  String get cartUnitPiece => 'قطعة';

  @override
  String get topStock => 'المخزون';

  @override
  String get stockAlertsTitle => 'تنبيهات المخزون';

  @override
  String get stockAlertsNone => 'لا شيء منخفض أو قريب الانتهاء.';

  @override
  String get stockExpiry => 'منتهي أو قريب الانتهاء';

  @override
  String get stockLow => 'مخزون منخفض';

  @override
  String get stockExpired => 'منتهي';

  @override
  String stockDaysLeft(int n) {
    return 'متبقي $n يوم';
  }

  @override
  String get exchangeButton => 'استبدال';

  @override
  String get exchangePickTitle => 'الأصناف الجديدة للاستبدال';

  @override
  String get exchangeSearchHint => 'ابحث عن المنتج المراد تسليمه';

  @override
  String get exchangeNoItems => 'لا أصناف جديدة بعد';

  @override
  String get exchangeConfirm => 'استبدال';

  @override
  String exchangeCreditApplied(String amount) {
    return 'استُخدم رصيد $amount في البيع الجديد';
  }

  @override
  String exchangeTakeMoney(String amount) {
    return 'استلم $amount من العميل';
  }

  @override
  String get exchangeTakePayment => 'استلام الدفع';

  @override
  String get exchangeEven => 'استبدال متعادل: لا مبلغ للدفع أو الإرجاع';

  @override
  String subEnds(String date) {
    return 'ينتهي الاشتراك في $date. اطلب من مديرك تجديده.';
  }

  @override
  String subTrialEnds(String date) {
    return 'تنتهي الفترة التجريبية في $date. اطلب من مديرك الاشتراك.';
  }

  @override
  String subGrace(String ended, String until) {
    return 'انتهى الاشتراك في $ended. يجب تجديده قبل $until.';
  }

  @override
  String get subRestricted =>
      'انتهى الاشتراك. يمكنك مواصلة البيع، لكن لا يمكن إضافة نقاط بيع أو فروع جديدة.';

  @override
  String get subSuspended =>
      'الاشتراك موقوف: المبيعات الجديدة متوقفة. المرتجعات وإغلاق الوردية تعمل. تواصل مع مديرك.';

  @override
  String get subRestrictedRefusal =>
      'انتهى الاشتراك، لذلك لا يمكن الإضافة. اطلب من مديرك تجديده.';

  @override
  String get subLimitReached =>
      'الباقة لا تسمح بنقاط بيع إضافية. اطلب من مديرك ترقية الباقة أو إزالة نقطة بيع.';

  @override
  String get subFeatureMissing =>
      'باقة الشركة لا تشمل هذه الميزة. اسأل مديرك عن الترقية.';

  @override
  String get subCheckAgain => 'تحقق مجددًا';
}
