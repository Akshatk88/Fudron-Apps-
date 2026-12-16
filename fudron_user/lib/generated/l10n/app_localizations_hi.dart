// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appName => 'Fudron';

  @override
  String exitMessage(Object user) {
    return 'नमस्ते $user';
  }

  @override
  String get home => 'होम';

  @override
  String get search => 'खोजें';

  @override
  String get cart => 'कार्ट';

  @override
  String get orders => 'ऑर्डर';

  @override
  String get profile => 'प्रोफ़ाइल';

  @override
  String get add => 'जोड़ें';

  @override
  String get addToCart => 'कार्ट में जोड़ें';

  @override
  String get addItems => 'आइटम जोड़ें';

  @override
  String get viewCart => 'कार्ट देखें';

  @override
  String get checkout => 'चेकआउट';

  @override
  String get placeOrder => 'ऑर्डर करें';

  @override
  String get proceedToPayment => 'भुगतान करें';

  @override
  String get totalPaid => 'कुल भुगतान';

  @override
  String get billDetails => 'बिल विवरण';

  @override
  String get itemTotal => 'आइटम कुल';

  @override
  String get deliveryFee => 'डिलीवरी शुल्क';

  @override
  String get platformFee => 'प्लेटफ़ॉर्म शुल्क';

  @override
  String get taxesAndCharges => 'जीएसटी / कर';

  @override
  String get discount => 'छूट';

  @override
  String get couponDiscount => 'कूपन छूट';

  @override
  String get walletDiscount => 'वॉलेट छूट';

  @override
  String get packingCharges => 'पैकिंग शुल्क';

  @override
  String get tip => 'टिप';

  @override
  String get ratings => 'रेटिंग';

  @override
  String get prepTime => 'तैयारी का समय';

  @override
  String get calories => 'कैलोरी';

  @override
  String get orderPlaced => 'ऑर्डर हो गया!';

  @override
  String get orderConfirmed => 'ऑर्डर की पुष्टि हो गई!';

  @override
  String get trackOrder => 'ऑर्डर ट्रैक करें';

  @override
  String get continueShopping => 'खरीदारी जारी रखें';

  @override
  String get reorderItems => 'इन आइटम को फिर से ऑर्डर करें';

  @override
  String get deliveryAddress => 'डिलीवरी पता';

  @override
  String get cookingRequests => 'खाना बनाने का अनुरोध';

  @override
  String get replaceCart => 'कार्ट बदलें?';

  @override
  String get store99 => '99 स्टोर';

  @override
  String get loginTitleNewUser => 'अपनी प्रोफ़ाइल पूरी करें';

  @override
  String get loginTitleExisting => 'अपना फ़ोन नंबर दर्ज करें';

  @override
  String loginSubtitleNewUser(Object phone) {
    return '+91 $phone के साथ अपना खाता पंजीकृत करने के लिए अपना नाम दर्ज करें';
  }

  @override
  String get loginSubtitleExisting =>
      'हम आपके फ़ोन नंबर को सत्यापित करने के लिए 4 अंकों का कोड भेजेंगे।';

  @override
  String get fullNameHint => 'पूरा नाम (आवश्यक)';

  @override
  String get emailHintOptional => 'ईमेल पता (वैकल्पिक)';

  @override
  String get alreadyRegistered => 'पहले से पंजीकृत हैं? ';

  @override
  String get newToFudron => 'Fudron पर नए हैं? ';

  @override
  String get signIn => 'साइन इन करें';

  @override
  String get createAccount => 'खाता बनाएं';

  @override
  String get continueAndSendOtp => 'जारी रखें और OTP भेजें';

  @override
  String get continueLabel => 'जारी रखें';

  @override
  String get agreeToTermsPrefix => 'जारी रखकर, आप हमारी ';

  @override
  String get termsOfService => 'सेवा की शर्तों';

  @override
  String get privacyPolicy => 'गोपनीयता नीति';

  @override
  String get orDivider => 'या';

  @override
  String get continueAsGuest => 'अतिथि के रूप में जारी रखें';

  @override
  String get language => 'भाषा';

  @override
  String get english => 'अंग्रेज़ी';

  @override
  String get hindi => 'हिन्दी';

  @override
  String get restaurantsNearYou => 'आपके पास के रेस्टोरेंट';

  @override
  String get popularBrands => 'लोकप्रिय ब्रांड';

  @override
  String restaurantsDeliveringToYou(Object count) {
    return '$count रेस्टोरेंट आपको डिलीवर कर रहे हैं';
  }

  @override
  String get searchHint => '\'पिज़्ज़ा\', \'बर्गर\', \'फ्राइज़\' खोजें...';

  @override
  String get viewAll => 'सभी देखें';

  @override
  String get pillTrending => 'ट्रेंडिंग';

  @override
  String get pillNow => 'अभी';

  @override
  String get pillStore => 'स्टोर';

  @override
  String get pillBuy1Get1 => '1 खरीदें 1 पाएं';

  @override
  String get pillFree => 'मुफ़्त';

  @override
  String get pillFreeCaps => 'मुफ़्त';

  @override
  String get pillDelivery => 'डिलीवरी';

  @override
  String get pillPureVeg => 'शुद्ध शाकाहारी';

  @override
  String get pillNearYou => 'आपके पास';

  @override
  String get myCart => 'मेरी कार्ट';

  @override
  String get savedAddresses => 'सहेजे गए पते';

  @override
  String get wallet => 'वॉलेट';

  @override
  String get coupons => 'कूपन';

  @override
  String get favorites => 'पसंदीदा';

  @override
  String get myOrders => 'मेरे ऑर्डर';

  @override
  String get logout => 'लॉग आउट';

  @override
  String get selectPaymentMethod => 'भुगतान विधि चुनें';

  @override
  String totalPayableAmount(Object amount) {
    return 'कुल देय राशि: $amount';
  }

  @override
  String get onlinePayment => 'ऑनलाइन भुगतान (UPI, कार्ड, नेटबैंकिंग)';

  @override
  String get cashOnDelivery => 'कैश ऑन डिलीवरी (COD)';

  @override
  String get fudronWallet => 'Fudron वॉलेट';

  @override
  String get change => 'बदलें';

  @override
  String get activeOrders => 'सक्रिय ऑर्डर';

  @override
  String get pastOrders => 'पिछले ऑर्डर';

  @override
  String get profileSubtitle =>
      'अपना खाता, ऑर्डर और प्राथमिकताएं प्रबंधित करें';

  @override
  String get guestUser => 'अतिथि उपयोगकर्ता';

  @override
  String get loginPromptOrders =>
      'ऑर्डर, पते और रिवॉर्ड अनलॉक करने के लिए लॉग इन करें';

  @override
  String get loginPromptDetails =>
      'अपने ऑर्डर, सहेजे गए पते और प्रोफ़ाइल विवरण एक्सेस करने के लिए साइन इन करें।';

  @override
  String get loginSignUp => 'लॉग इन / साइन अप करें';

  @override
  String get notificationsAndAlerts => 'सूचनाएं और अलर्ट';

  @override
  String get pushAlertsSubtitle => 'पुश अलर्ट और प्रोमो सेटिंग्स';

  @override
  String get vegMode => 'शाकाहारी मोड';

  @override
  String get vegModeSubtitle => 'केवल शाकाहारी भोजन दिखाएं';

  @override
  String get appearanceSettings => 'उपस्थिति सेटिंग्स';

  @override
  String themeMode(Object mode) {
    return 'थीम: $mode मोड';
  }

  @override
  String get appTheme => 'ऐप थीम';

  @override
  String get favoritesSubtitle => 'आपके पसंदीदा रेस्टोरेंट और व्यंजन';

  @override
  String get viewAllOrders => 'सभी ऑर्डर देखें';

  @override
  String get upcoming => 'आगामी';

  @override
  String get completed => 'पूर्ण';

  @override
  String get cancelled => 'रद्द';

  @override
  String get refunds => 'रिफंड';

  @override
  String get referAndEarn => 'रेफ़र करें और कमाएं';

  @override
  String get helpAndSupport => 'सहायता और समर्थन';

  @override
  String get helpSupportSubtitle => 'सामान्य प्रश्न, ऑर्डर, रिफ़ंड और सहायता';

  @override
  String get rateApp => 'ऐप को रेट करें';

  @override
  String get rateAppSubtitle => 'ऐप स्टोर पर हमें रेट करें';

  @override
  String get shareApp => 'ऐप शेयर करें';

  @override
  String get shareAppSubtitle =>
      'Fudron फूड डिलीवरी ऐप दोस्तों के साथ शेयर करें';

  @override
  String get logOut => 'लॉग आउट';

  @override
  String get logOutConfirm =>
      'क्या आप वाकई अपने खाते से लॉग आउट करना चाहते हैं?';

  @override
  String get loggedOutSuccess => 'सफलतापूर्वक लॉग आउट हो गया';

  @override
  String get cancelLabel => 'रद्द करें';

  @override
  String get deleteAccount => 'खाता हटाएं';

  @override
  String get editProfile => 'प्रोफ़ाइल संपादित करें';

  @override
  String get logInToAccount => 'खाते में लॉग इन करें';

  @override
  String get unlocksAfterOrders => '3 ऑर्डर के बाद अनलॉक होता है';

  @override
  String get viewBalance => 'बैलेंस देखें';

  @override
  String get emptyCart => 'आपकी कार्ट खाली है';

  @override
  String get noRestaurantsFound => 'कोई रेस्टोरेंट नहीं मिला';

  @override
  String get somethingWentWrong => 'कुछ गलत हो गया';

  @override
  String get pleaseSelectAddress => 'कृपया एक पता चुनें';

  @override
  String get confirm => 'पुष्टि करें';

  @override
  String get retry => 'पुनः प्रयास करें';

  @override
  String get save => 'सहेजें';

  @override
  String activeCoupons(Object count) {
    return '$count सक्रिय';
  }

  @override
  String payLaterDue(Object amount) {
    return 'देय: $amount';
  }

  @override
  String payLaterAvailable(Object amount) {
    return 'उपलब्ध: $amount';
  }

  @override
  String get payLater => 'पे लेटर';

  @override
  String clearDueToUseAgain(Object amount) {
    return 'इसे फिर से उपयोग करने के लिए अपना $amount देय चुकाएं';
  }

  @override
  String availableCreditPayNextTime(Object amount) {
    return 'उपलब्ध क्रेडिट: $amount · अगली बार भुगतान करें';
  }

  @override
  String get paySecurelyRazorpay =>
      'Razorpay पेमेंट गेटवे से सुरक्षित भुगतान करें';

  @override
  String get payInCashOnDelivery => 'भोजन डिलीवर होने पर नकद भुगतान करें';

  @override
  String get grandTotal => 'कुल योग';

  @override
  String get addMoney => 'पैसे जोड़ें';

  @override
  String get inclTaxes => 'कर सहित';

  @override
  String get gstLabel => 'जीएसटी';

  @override
  String get taxesLabel => 'कर';

  @override
  String get couldNotCalculateBill =>
      'बिल की गणना नहीं हो सकी। कृपया पुनः प्रयास करें।';

  @override
  String get addDeliveryAddressToProceed =>
      'अपना ऑर्डर देने के लिए डिलीवरी पता जोड़ें।';

  @override
  String get pleaseSelectDeliveryAddress =>
      'आगे बढ़ने के लिए कृपया डिलीवरी पता चुनें।';

  @override
  String get couldNotLoadAddress =>
      'आपका सहेजा गया पता लोड नहीं हो सका। कृपया अपना कनेक्शन जांचें और पुनः प्रयास करें।';

  @override
  String insufficientWalletBalance(Object balance, Object needed) {
    return 'अपर्याप्त वॉलेट बैलेंस ($balance)। आवश्यक: $needed।';
  }

  @override
  String get cookingRequestHint => 'जैसे कि कम तीखा बनाएं, प्याज़ न डालें...';

  @override
  String get saveRequest => 'अनुरोध सहेजें';

  @override
  String get editRequest => 'अनुरोध संपादित करें';

  @override
  String get cookingRequest => 'कुकिंग अनुरोध';

  @override
  String get cartEmptySubtitle =>
      'ऐसा लगता है कि आपने अभी तक\nअपनी कार्ट में कुछ भी नहीं जोड़ा है।';

  @override
  String get startShopping => 'खरीदारी शुरू करें';

  @override
  String get explorePopularCategories => 'लोकप्रिय श्रेणियां देखें';

  @override
  String get categoryMeals => 'भोजन';

  @override
  String get categoryPizza => 'पिज़्ज़ा';

  @override
  String get categoryDesserts => 'मिठाई';

  @override
  String get categoryBeverages => 'पेय पदार्थ';

  @override
  String get exclusiveOffers => 'विशेष ऑफ़र!';

  @override
  String get exclusiveOffersSubtitle => 'बेहतरीन डील पाएं और अधिक बचाएं।';

  @override
  String activeOrdersCount(Object count) {
    return 'सक्रिय ऑर्डर ($count)';
  }

  @override
  String pastOrdersCount(Object count) {
    return 'पिछले ऑर्डर ($count)';
  }

  @override
  String get notificationsSubtitle => 'सूचना सेटिंग खोलें';

  @override
  String savedCount(int count) {
    return '$count सहेजे गए';
  }

  @override
  String appearanceThemeMode(String mode) {
    return 'थीम: $mode मोड';
  }

  @override
  String get helpSupport => 'सहायता और समर्थन';

  @override
  String get cancel => 'रद्द करें';

  @override
  String get pickBrandColor => 'अपना पसंदीदा ब्रांड रंग चुनें';

  @override
  String get selectLanguage => 'भाषा चुनें';

  @override
  String get deleteAccountConfirm =>
      'यह आपके खाते और सभी डेटा को स्थायी रूप से हटा देगा। इसे पूर्ववत नहीं किया जा सकता।';

  @override
  String get logOutMessage =>
      'क्या आप वाकई अपने खाते से लॉग आउट करना चाहते हैं?';

  @override
  String get deleteAccountMessage =>
      'यह आपके खाते, ऑर्डर, पते, वॉलेट बैलेंस और सहेजे गए डेटा को स्थायी रूप से हटा देता है। इसे पूर्ववत नहीं किया जा सकता।';

  @override
  String get typeDeleteToConfirm => 'पुष्टि के लिए DELETE टाइप करें';

  @override
  String get required => 'आवश्यक';

  @override
  String get optional => 'वैकल्पिक';

  @override
  String get chooseSize => 'आकार चुनें';

  @override
  String get selectOneOption => '1 विकल्प चुनें';

  @override
  String get includedLabel => 'शामिल';

  @override
  String get addExtras => 'अतिरिक्त जोड़ें';

  @override
  String get selectAnyYouLike => 'जो पसंद हो चुनें';

  @override
  String addToCartAmount(String amount) {
    return 'कार्ट में जोड़ें • $amount';
  }

  @override
  String updateCartAmount(String amount) {
    return 'कार्ट अपडेट करें • $amount';
  }

  @override
  String get ordersSubtitle =>
      'अपना खाना ट्रैक करें, देखें और दोबारा ऑर्डर करें';

  @override
  String orderIdLabel(String id) {
    return 'ऑर्डर आईडी: $id';
  }

  @override
  String get reorder => 'दोबारा ऑर्डर करें';

  @override
  String get trackOrderUpper => 'ऑर्डर ट्रैक करें';

  @override
  String orderedAtLabel(String time) {
    return 'ऑर्डर किया: $time';
  }

  @override
  String get billTotalLabel => 'बिल कुल: ';

  @override
  String get statusDelivered => 'डिलीवर किया गया';

  @override
  String get cancelledByRestaurant => 'रेस्टोरेंट द्वारा रद्द';

  @override
  String get cancelledByYou => 'आपके द्वारा रद्द';

  @override
  String get onTheWay => 'रास्ते में';

  @override
  String get filterAll => 'सभी';

  @override
  String get filterDelivered => 'डिलीवर किया गया';

  @override
  String get filterCancelled => 'रद्द';

  @override
  String itemCountPlural(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम',
      one: '1 आइटम',
    );
    return '$_temp0';
  }

  @override
  String get errSomethingWentWrongTryAgain =>
      'कुछ गलत हो गया। कृपया पुनः प्रयास करें।';

  @override
  String get errNoInternetConnection => 'इंटरनेट कनेक्शन नहीं है।';

  @override
  String get errRequestTimedOut =>
      'अनुरोध का समय समाप्त हो गया। कृपया पुनः प्रयास करें।';

  @override
  String get errSessionExpired =>
      'आपका सेशन समाप्त हो गया है। कृपया फिर से लॉग इन करें।';

  @override
  String get errCheckDetailsTryAgain =>
      'कृपया विवरण जांचें और पुनः प्रयास करें।';

  @override
  String get errTooManyAttempts =>
      'बहुत अधिक प्रयास हो गए। कृपया थोड़ी देर रुककर पुनः प्रयास करें।';

  @override
  String get errNotFound => 'नहीं मिला।';

  @override
  String get errSecureConnectionFailed => 'सुरक्षित कनेक्शन नहीं हो सका।';

  @override
  String get errRequestCancelled => 'अनुरोध रद्द कर दिया गया।';

  @override
  String get errTooManyRequests =>
      'बहुत अधिक अनुरोध, कृपया थोड़ी देर में पुनः प्रयास करें।';

  @override
  String get validationInvalidEmail => 'कृपया एक मान्य ईमेल पता दर्ज करें';

  @override
  String validationDidYouMeanDomain(String domain) {
    return 'क्या आपका मतलब $domain था? कृपया अपना ईमेल पता जांचें';
  }

  @override
  String get validationInvalidPhone =>
      'कृपया एक मान्य 10 अंकों का मोबाइल नंबर दर्ज करें';

  @override
  String get validationInvalidPincode =>
      'कृपया एक मान्य 6 अंकों का पिनकोड दर्ज करें';

  @override
  String get validationEnterFullName => 'कृपया अपना पूरा नाम दर्ज करें';

  @override
  String get validationNameLettersOnly =>
      'नाम में केवल अक्षर और स्पेस हो सकते हैं';

  @override
  String get authLoginSuccessful => 'लॉग इन सफल रहा';

  @override
  String get authLoggedOut => 'लॉग आउट हो गया';

  @override
  String get profileNothingToUpdate => 'अपडेट करने के लिए कुछ नहीं है';

  @override
  String get profileUpdated => 'प्रोफ़ाइल अपडेट हो गई';

  @override
  String get accountDeleted => 'खाता हटा दिया गया';

  @override
  String get orderRefunded => 'रिफंड हो गया';

  @override
  String get orderRefundInProgress => 'रिफंड प्रक्रिया में है';

  @override
  String get orderRefundFailed => 'रिफंड विफल रहा';

  @override
  String get orderConfirmingAnyMoment => 'किसी भी पल पुष्टि हो जाएगी';

  @override
  String orderConfirmingWithinSecs(int secs) {
    return '$secs सेकंड में पुष्टि होगी';
  }

  @override
  String orderUsuallyConfirmedWithin(int mins, int secs) {
    return 'आमतौर पर $mins मिनट $secs सेकंड में पुष्टि हो जाती है';
  }

  @override
  String get orderStatusAwaitingPayment => 'भुगतान की प्रतीक्षा है';

  @override
  String get orderStatusOrderPlaced => 'ऑर्डर हो गया';

  @override
  String get orderStatusScheduled => 'शेड्यूल किया गया';

  @override
  String get orderStatusConfirmed => 'पुष्टि हो गई';

  @override
  String get orderStatusPreparing => 'आपका खाना तैयार हो रहा है';

  @override
  String get orderStatusReadyForPickup => 'पिकअप के लिए तैयार';

  @override
  String get orderStatusRiderAtRestaurant => 'राइडर रेस्टोरेंट पर है';

  @override
  String get orderStatusOnTheWay => 'रास्ते में है';

  @override
  String get orderStatusRiderArrived => 'राइडर पहुंच गया है';

  @override
  String get orderStageOrderConfirmed => 'ऑर्डर की पुष्टि हो गई';

  @override
  String get orderStageFoodReady => 'खाना तैयार है';

  @override
  String get orderStagePickedUp => 'ऑर्डर पिक अप हो गया';

  @override
  String get orderStageArrivingAtDoor => 'आपके दरवाज़े पर पहुंच रहा है';

  @override
  String get orderEtaArrivingSoon => 'जल्द पहुंच रहा है';

  @override
  String orderEtaArrivingInMins(int mins) {
    String _temp0 = intl.Intl.pluralLogic(
      mins,
      locale: localeName,
      other: '$mins मिनट में पहुंच रहा है',
      one: '1 मिनट में पहुंच रहा है',
    );
    return '$_temp0';
  }

  @override
  String orderEtaRiderReachingRestaurantInMins(int mins) {
    String _temp0 = intl.Intl.pluralLogic(
      mins,
      locale: localeName,
      other: 'राइडर $mins मिनट में रेस्टोरेंट पहुंच रहा है',
      one: 'राइडर 1 मिनट में रेस्टोरेंट पहुंच रहा है',
    );
    return '$_temp0';
  }

  @override
  String get orderEtaCalculating => 'गणना हो रही है...';

  @override
  String orderEtaMinsShort(int mins) {
    String _temp0 = intl.Intl.pluralLogic(
      mins,
      locale: localeName,
      other: '$mins मिनट',
      one: '1 मिनट',
    );
    return '$_temp0';
  }

  @override
  String orderDistanceKmAway(String km) {
    return '$km किमी दूर';
  }

  @override
  String get restaurantCurrentlyClosed => 'अभी बंद है';

  @override
  String restaurantClosedOpensAt(String time) {
    return 'अभी बंद है · $time बजे खुलेगा';
  }

  @override
  String get restaurantTagFreeDelivery => 'मुफ़्त डिलीवरी';

  @override
  String get chatStatusClosed => 'बंद';

  @override
  String get chatStatusInProgress => 'प्रगति में';

  @override
  String get chatStatusOpen => 'खुला';

  @override
  String get searchTypeRestaurant => 'रेस्टोरेंट';

  @override
  String get searchTypeDish => 'व्यंजन';

  @override
  String get searchTypeCategory => 'श्रेणी';

  @override
  String get searchTypeBrand => 'ब्रांड';

  @override
  String get searchTypeStore99Meal => '₹99 भोजन';

  @override
  String walletCashbackBanner(
    String value,
    String maxCashback,
    String minOrder,
  ) {
    return '$minOrder से अधिक के ऑर्डर पर $maxCashback तक $value कैशबैक पाएं';
  }

  @override
  String get referralFriendFallback => 'दोस्त';

  @override
  String get menuCategoryRecommended => 'अनुशंसित';

  @override
  String get menuCategoryOther => 'अन्य';

  @override
  String shareProductFromRestaurant(String product, String restaurant) {
    return 'Fudron पर $restaurant का \"$product\" ज़रूर देखें!';
  }

  @override
  String shareProduct(String product) {
    return 'Fudron पर \"$product\" ज़रूर देखें!';
  }

  @override
  String shareRestaurant(String restaurant) {
    return 'Fudron पर $restaurant ज़रूर देखें!';
  }

  @override
  String get shareOrderNowOnFudron => 'अभी Fudron पर ऑर्डर करें:';

  @override
  String get locationServicesOff =>
      'लोकेशन सेवाएं (GPS) बंद हैं। कृपया लोकेशन सेवाएं चालू करें और पुनः प्रयास करें।';

  @override
  String get locationPermissionDenied => 'लोकेशन की अनुमति नहीं दी गई।';

  @override
  String get locationPermissionPermanentlyDenied =>
      'लोकेशन की अनुमति स्थायी रूप से अस्वीकार है। कृपया ऐप सेटिंग्स में इसे चालू करें।';

  @override
  String get locationCouldNotObtain =>
      'मौजूदा लोकेशन नहीं मिल सकी। कृपया सुनिश्चित करें कि GPS चालू है।';

  @override
  String get notifOrderUpdateTitle => 'ऑर्डर अपडेट';

  @override
  String get notifChannelHighImportanceName => 'उच्च प्राथमिकता वाली सूचनाएं';

  @override
  String get notifChannelHighImportanceDescription =>
      'यह चैनल ऑर्डर स्थिति की पुश सूचनाओं के लिए उपयोग किया जाता है।';

  @override
  String get notifChannelOrderUpdatesName => 'ऑर्डर अपडेट';

  @override
  String get notifChannelOrderUpdatesDescription =>
      'ऑर्डर की पुष्टि, रद्दीकरण और डिलीवरी से जुड़े अपडेट।';

  @override
  String get notifDisabledTitle => 'सूचनाएं बंद हैं';

  @override
  String get notifDisabledMessage =>
      'अपने फ़ूड ऑर्डर के रीयल-टाइम अपडेट (ऑर्डर स्वीकार हुआ, डिलीवरी के लिए निकला, डिलीवर हुआ आदि) पाने के लिए सूचनाएं ज़रूरी हैं। कृपया ऐप सेटिंग्स में सूचनाएं चालू करें।';

  @override
  String get notifLater => 'बाद में';

  @override
  String get notifOpenSettings => 'सेटिंग्स खोलें';

  @override
  String get paymentOnlineUnavailable =>
      'ऑनलाइन भुगतान अभी उपलब्ध नहीं है। आपके ऑर्डर के लिए कोई राशि नहीं काटी गई।';

  @override
  String get paymentDescriptionOrder => 'ऑर्डर भुगतान';

  @override
  String get paymentTopUpUnavailable => 'वॉलेट टॉप-अप अभी उपलब्ध नहीं है।';

  @override
  String get paymentDescriptionWalletTopUp => 'वॉलेट टॉप-अप';

  @override
  String get paymentDescriptionPayLaterRepayment => 'पे लेटर भुगतान';

  @override
  String get paymentCouldNotOpen => 'भुगतान स्क्रीन नहीं खुल सकी।';

  @override
  String get paymentPayLaterDueCleared => 'पे लेटर की बकाया राशि चुका दी गई।';

  @override
  String get paymentWalletToppedUp => 'वॉलेट सफलतापूर्वक टॉप-अप हो गया।';

  @override
  String get paymentMissingOrderReference => 'ऑर्डर का संदर्भ नहीं मिला।';

  @override
  String get paymentSuccessful => 'भुगतान सफल रहा।';

  @override
  String get paymentConfirming =>
      'हम आपके भुगतान की पुष्टि कर रहे हैं। इसमें थोड़ा समय लग सकता है।';

  @override
  String get paymentCancelled => 'भुगतान रद्द किया गया।';

  @override
  String get paymentFailed => 'भुगतान विफल रहा।';

  @override
  String get paymentCompletingInWalletApp =>
      'आपके वॉलेट ऐप में भुगतान पूरा हो रहा है।';

  @override
  String get speechMicPermissionDenied =>
      'माइक्रोफ़ोन की अनुमति नहीं दी गई। कृपया डिवाइस सेटिंग्स में इसे चालू करें।';

  @override
  String get speechUnavailable =>
      'इस डिवाइस/ब्राउज़र पर वॉइस पहचान उपलब्ध नहीं है।';

  @override
  String speechUnableToStart(String error) {
    return 'वॉइस पहचान शुरू नहीं हो सकी: $error';
  }

  @override
  String get aboutUs => 'हमारे बारे में';

  @override
  String get aboutWhyChooseFudron => 'Fudron ही क्यों चुनें?';

  @override
  String aboutVersion(String version) {
    return 'संस्करण $version';
  }

  @override
  String get aboutTagline => 'सबसे तेज़ फ़ूड डिलीवरी';

  @override
  String get commonClose => 'बंद करें';

  @override
  String get aboutFoodAndDrink => 'खाना और पेय';

  @override
  String get aboutHeadlineLine1 => 'अच्छा खाना। यादगार पल।\n';

  @override
  String get aboutHeadlineLine2 => 'आप तक पहुँचाए।';

  @override
  String get aboutDescription =>
      'Fudron आपका भरोसेमंद फ़ूड डिलीवरी प्लेटफ़ॉर्म है, जो आपको सबसे अच्छे रेस्टोरेंट, कैफ़े और फ़ूड पार्टनर्स से जोड़ता है। ताज़ा खाना, तेज़ डिलीवरी और शानदार अनुभव – सब कुछ आपकी उंगलियों पर।';

  @override
  String get aboutStatFast => 'तेज़';

  @override
  String get aboutStatDelivery => 'डिलीवरी';

  @override
  String get aboutStatSecure => 'सुरक्षित';

  @override
  String get aboutStatPayments => 'भुगतान';

  @override
  String get aboutStatBest => 'बेहतरीन';

  @override
  String get aboutStatOffers => 'ऑफ़र';

  @override
  String get aboutOurMission => 'हमारा मिशन';

  @override
  String get aboutMissionText =>
      'स्मार्ट तकनीक और बेहतरीन सेवा के ज़रिए अच्छी गुणवत्ता का खाना जल्दी, सुरक्षित और किफ़ायती दाम में पहुँचाकर खाना ऑर्डर करना आसान बनाना।';

  @override
  String get aboutOurVision => 'हमारा विज़न';

  @override
  String get aboutVisionText =>
      'लाखों ग्राहकों को सबसे अच्छे स्थानीय रेस्टोरेंट से जोड़कर और यादगार फ़ूड अनुभव बनाकर सबसे भरोसेमंद खाना और पेय प्लेटफ़ॉर्म बनना।';

  @override
  String get aboutFeatureVarietyTitle => 'ढेरों विकल्प';

  @override
  String get aboutFeatureVarietyDesc =>
      'तरह-तरह के रेस्टोरेंट और व्यंजन देखें।';

  @override
  String get aboutFeatureFastTitle => 'तेज़ डिलीवरी';

  @override
  String get aboutFeatureFastDesc =>
      'आपके दरवाज़े तक जल्दी और भरोसेमंद डिलीवरी।';

  @override
  String get aboutFeatureTrackingTitle => 'लाइव ट्रैकिंग';

  @override
  String get aboutFeatureTrackingDesc => 'अपना ऑर्डर रियल-टाइम में ट्रैक करें।';

  @override
  String get aboutFeaturePaymentsTitle => 'सुरक्षित भुगतान';

  @override
  String get aboutFeaturePaymentsDesc => 'भुगतान के कई सुरक्षित विकल्प।';

  @override
  String get aboutFeatureOffersTitle => 'शानदार ऑफ़र';

  @override
  String get aboutFeatureOffersDesc => 'ख़ास डील और छूट का मज़ा लें।';

  @override
  String get aboutFeatureEasyTitle => 'इस्तेमाल में आसान';

  @override
  String get aboutFeatureEasyDesc => 'आसान, सहज और आधुनिक अनुभव।';

  @override
  String get aboutCompanyName => 'कंपनी का नाम';

  @override
  String get aboutCategory => 'श्रेणी';

  @override
  String get aboutWebsite => 'वेबसाइट';

  @override
  String get aboutEmail => 'ईमेल';

  @override
  String get aboutCustomerSupport => 'ग्राहक सहायता';

  @override
  String get aboutThankYouTitle => 'Fudron का हिस्सा बनने के लिए धन्यवाद!';

  @override
  String get aboutThankYouSubtitle => 'आपके भरोसे और साथ के लिए हम आभारी हैं।';

  @override
  String get addressLocationServicesDisabled => 'लोकेशन सेवाएं बंद हैं';

  @override
  String get addressTurnOnGps =>
      'कृपया अपने डिवाइस पर GPS लोकेशन सेवाएं चालू करें।';

  @override
  String get addressLocationPermissionNeeded => 'लोकेशन अनुमति ज़रूरी है';

  @override
  String get addressLocationPermanentlyDenied =>
      'लोकेशन एक्सेस स्थायी रूप से बंद है। कृपया ऐप सेटिंग्स में लोकेशन अनुमति चालू करें।';

  @override
  String get addressCouldNotDetectLocation =>
      'मौजूदा लोकेशन का पता नहीं चल सका। कृपया फिर से कोशिश करें।';

  @override
  String get addressLocationDetectedFilled =>
      'मौजूदा लोकेशन का पता चल गया और पता भर दिया गया!';

  @override
  String get commonOpenSettings => 'सेटिंग्स खोलें';

  @override
  String get addressEnterCity => 'कृपया अपना शहर दर्ज करें';

  @override
  String get addressEnterState => 'कृपया अपना राज्य दर्ज करें';

  @override
  String get addressCouldNotSave =>
      'पता सेव नहीं हो सका। कृपया फिर से कोशिश करें।';

  @override
  String get addressReceiverDetails => 'प्राप्तकर्ता का विवरण';

  @override
  String get addressUseMyAccountDetails => 'मेरे खाते का विवरण इस्तेमाल करें';

  @override
  String get addressLocationDetails => 'लोकेशन का विवरण';

  @override
  String get addressBuildingHint => 'बिल्डिंग / मंज़िल / फ़्लैट *';

  @override
  String get addressStreetHint => 'गली / लैंडमार्क';

  @override
  String get addressAreaHint => 'इलाका / मोहल्ला *';

  @override
  String get addressDetecting => 'पता लगा रहे हैं';

  @override
  String get addressGpsFix => 'GPS फ़िक्स';

  @override
  String get addressCityHint => 'शहर';

  @override
  String get addressStateHint => 'राज्य';

  @override
  String get addressPincodeHint => 'पिनकोड';

  @override
  String get addressSaveAsHint => 'पता इस नाम से सेव करें *';

  @override
  String get addressDeliveryInstructionsOptional =>
      'डिलीवरी निर्देश (वैकल्पिक)';

  @override
  String get addressSearchHint => 'इलाका, गली या लैंडमार्क खोजें';

  @override
  String get addressFindingAddress => 'पता खोज रहे हैं...';

  @override
  String get addressMoveMapToSetLocation =>
      'लोकेशन सेट करने के लिए मैप खिसकाएं';

  @override
  String get addressUseCurrentLocation => 'मौजूदा लोकेशन इस्तेमाल करें';

  @override
  String get addressDetectingGps => 'आपकी GPS लोकेशन और पता खोजा जा रहा है...';

  @override
  String addressGpsCoordinatesDetected(String lat, String lng) {
    return 'GPS निर्देशांक मिले: $lat, $lng';
  }

  @override
  String get addressTapToDetect => 'GPS से पता अपने-आप भरने के लिए टैप करें';

  @override
  String get addressPresetAvoidBell => 'घंटी न बजाएं';

  @override
  String get addressPresetLeaveAtDoor => 'दरवाज़े पर छोड़ दें';

  @override
  String get addressPresetCallOnArrival => 'पहुँचने पर कॉल करें';

  @override
  String get addressPresetBewarePets => 'पालतू जानवरों से सावधान';

  @override
  String get addressQuickSuggestions => 'झटपट सुझाव:';

  @override
  String get addressInstructionsHint =>
      'लोकेशन तक पहुँचने का रास्ता, लैंडमार्क, गेट कोड जोड़ें...';

  @override
  String get addressSaveAddress => 'पता सेव करें';

  @override
  String get addressTypeHome => 'घर';

  @override
  String get addressTypeOffice => 'ऑफ़िस';

  @override
  String get addressTypeOther => 'अन्य';

  @override
  String get addressCouldNotSwitch =>
      'पता बदला नहीं जा सका। कृपया फिर से कोशिश करें।';

  @override
  String get authCouldNotSendOtp =>
      'OTP नहीं भेजा जा सका। कृपया फिर से कोशिश करें।';

  @override
  String get authTrustSecureTitle => '100% सुरक्षित';

  @override
  String get authTrustSecureSubtitle => 'आपका डेटा हमारे पास\nसुरक्षित है';

  @override
  String get authTrustQuickTitle => 'तेज़ और आसान';

  @override
  String get authTrustQuickSubtitle => 'बस कुछ सेकंड में\nशुरू करें';

  @override
  String get authTrustLovedTitle => 'लाखों की पसंद';

  @override
  String get authTrustLovedSubtitle => 'आप जैसे खाने के शौकीनों\nका भरोसा';

  @override
  String get authEnterMobileHint => '10 अंकों का मोबाइल नंबर दर्ज करें';

  @override
  String get authEnter4DigitCode => 'कृपया 4 अंकों का कोड दर्ज करें';

  @override
  String get authInvalidOtp => 'गलत OTP। कृपया फिर से कोशिश करें।';

  @override
  String get authCouldNotResendOtp => 'OTP दोबारा नहीं भेजा जा सका।';

  @override
  String authNewOtpSent(String phone) {
    return '+91 $phone पर नया OTP भेजा गया';
  }

  @override
  String get authVerifyOtpTitle => 'OTP सत्यापित करें 🔒';

  @override
  String authEnterCodeSentTo(String phone) {
    return '+91 $phone पर भेजा गया 4 अंकों का कोड दर्ज करें';
  }

  @override
  String get authVerifyAndContinue => 'सत्यापित करें और जारी रखें';

  @override
  String get authDidntReceiveOtp => 'OTP नहीं मिला? ';

  @override
  String get authSending => 'भेज रहे हैं…';

  @override
  String authResendIn(int seconds) {
    return '$seconds सेकंड में दोबारा भेजें';
  }

  @override
  String get authResendOtp => 'OTP दोबारा भेजें';

  @override
  String get authCouldNotSaveDetails => 'आपका विवरण सेव नहीं हो सका।';

  @override
  String get authAlmostThere => 'बस थोड़ा और!';

  @override
  String get authTellUsName =>
      'हमें बताएं कि आपको क्या कहकर बुलाएं, ताकि हम आपके ऑर्डर को आपके हिसाब से बना सकें।';

  @override
  String get authFullName => 'पूरा नाम';

  @override
  String get authFullNameHint => 'जैसे Rahul';

  @override
  String get authEmail => 'ईमेल';

  @override
  String get authEmailHint => 'वैकल्पिक — ऑर्डर की रसीद के लिए';

  @override
  String get chatTyping => 'टाइप कर रहे हैं…';

  @override
  String get chatNewMessages => 'नए मैसेज';

  @override
  String get chatSayHello => 'नमस्ते कहें 👋';

  @override
  String get chatMessageHint => 'मैसेज...';

  @override
  String get chatCouldNotLoad =>
      'मैसेज लोड नहीं हो सके। फिर से कोशिश करने के लिए नीचे खींचें।';

  @override
  String get chatCouldNotSend =>
      'भेजा नहीं जा सका। अपना कनेक्शन जांचें और फिर से कोशिश करें।';

  @override
  String get checkoutItemMissingRestaurant =>
      'इस आइटम का रेस्टोरेंट नहीं मिला। कृपया इसे कार्ट में फिर से जोड़ें।';

  @override
  String get checkoutCouldNotCalculateBill => 'आपके बिल की गणना नहीं हो सकी।';

  @override
  String get checkoutCartEmpty => 'आपकी कार्ट खाली है।';

  @override
  String get checkoutBillNotReady =>
      'बिल अभी तैयार नहीं है। कृपया फिर से कोशिश करें।';

  @override
  String get checkoutPricesChanged =>
      'आइटम की कीमतें बदल गई हैं। ऑर्डर करने से पहले कृपया जांच लें।';

  @override
  String get checkoutCouldNotPlaceOrder =>
      'आपका ऑर्डर नहीं हो सका। कृपया फिर से कोशिश करें।';

  @override
  String get checkoutOrderPlacedCod => 'कैश ऑन डिलीवरी के साथ ऑर्डर हो गया 🎉';

  @override
  String get checkoutOrderPaidWallet =>
      'Fudron वॉलेट से ऑर्डर का भुगतान हो गया 🎉';

  @override
  String get commonInvalidWebUrl => 'अमान्य वेब पेज URL';

  @override
  String get commonCouldNotLaunchBrowser => 'बाहरी ब्राउज़र नहीं खुल सका।';

  @override
  String get commonReload => 'रीलोड करें';

  @override
  String get commonOpenInBrowser => 'ब्राउज़र में खोलें';

  @override
  String get commonFailedToLoadPage => 'पेज लोड नहीं हो सका';

  @override
  String get commonCheckInternet =>
      'कृपया अपना इंटरनेट कनेक्शन जांचें और फिर से कोशिश करें।';

  @override
  String get commonTryAgain => 'फिर से कोशिश करें';

  @override
  String get commonExitFudron => 'Fudron से बाहर निकलें?';

  @override
  String get commonExitConfirm => 'क्या आप वाकई ऐप से बाहर निकलना चाहते हैं?';

  @override
  String get commonExit => 'बाहर निकलें';

  @override
  String get commonReadLess => 'कम पढ़ें';

  @override
  String get commonReadMore => 'और पढ़ें';

  @override
  String get commonNoInternet => 'इंटरनेट कनेक्शन नहीं है';

  @override
  String get commonClosedCaps => 'बंद';

  @override
  String get commonClosed => 'बंद';

  @override
  String favoritesRestaurantsTab(int count) {
    return 'रेस्टोरेंट ($count)';
  }

  @override
  String favoritesDishesTab(int count) {
    return 'व्यंजन ($count)';
  }

  @override
  String get favoritesNoRestaurants => 'कोई पसंदीदा रेस्टोरेंट नहीं';

  @override
  String get favoritesNoRestaurantsSubtitle =>
      'किसी भी रेस्टोरेंट पर दिल के निशान को टैप करें, ताकि बाद में जल्दी देखने के लिए वह यहाँ सेव हो जाए।';

  @override
  String get favoritesNoDishes => 'कोई पसंदीदा व्यंजन नहीं';

  @override
  String get favoritesNoDishesSubtitle =>
      'किसी भी फ़ूड आइटम पर दिल के निशान को टैप करें, ताकि जल्दी ऑर्डर करने के लिए वह यहाँ सेव हो जाए।';

  @override
  String get favoritesTitle => 'पसंदीदा';

  @override
  String get favoritesYourSaved => 'आपके सेव किए गए पसंदीदा';

  @override
  String get favoritesQuickReorders => 'दोबारा ऑर्डर करना हुआ आसान';

  @override
  String get favoritesEverythingYouLove => 'आपकी हर पसंदीदा चीज़, एक ही जगह।';

  @override
  String get locationAllowAccess => 'लोकेशन एक्सेस की अनुमति दें';

  @override
  String get locationTapToSeeNearby =>
      'अपने पास के रेस्टोरेंट देखने के लिए टैप करें';

  @override
  String get locationOffForFudron => 'Fudron के लिए लोकेशन बंद है';

  @override
  String get locationTapToOpenSettings => 'सेटिंग्स खोलने के लिए टैप करें';

  @override
  String get locationTurnOn => 'लोकेशन चालू करें';

  @override
  String get locationTapToOpenLocationSettings =>
      'लोकेशन सेटिंग्स खोलने के लिए टैप करें';

  @override
  String get locationCouldNotFindYou => 'आपकी लोकेशन नहीं मिली';

  @override
  String get locationTapToTryAgain => 'फिर से कोशिश करने के लिए टैप करें';

  @override
  String get locationLocatingYou => 'आपकी लोकेशन खोज रहे हैं…';

  @override
  String get locationFetchingCurrent => 'आपकी मौजूदा लोकेशन ली जा रही है';

  @override
  String get locationCurrentLocation => 'मौजूदा लोकेशन';

  @override
  String get locationYourCurrentLocation => 'आपकी मौजूदा लोकेशन';

  @override
  String get addressSelectDeliveryAddress => 'डिलीवरी पता चुनें';

  @override
  String get addressUseCurrentLocationLower => 'मौजूदा लोकेशन इस्तेमाल करें';

  @override
  String get addressSavedAddressesCaps => 'सेव किए गए पते';

  @override
  String get addressNoSavedAddresses =>
      'आपके पास अभी कोई सेव किया हुआ पता नहीं है।';

  @override
  String get addressAddNewAddress => 'नया पता जोड़ें';

  @override
  String get addressNoLongerAvailable => 'यह पता अब उपलब्ध नहीं है।';

  @override
  String get commonSomethingWentWrongTryAgain =>
      'कुछ गलत हो गया। कृपया फिर से कोशिश करें।';

  @override
  String get navSupport => 'सहायता';

  @override
  String get navWebView => 'वेब व्यू';

  @override
  String get themeColorFudron => 'Fudron थीम';

  @override
  String get themeColorOrange => 'नारंगी';

  @override
  String get themeColorCoral => 'कोरल';

  @override
  String get themeColorGreen => 'हरा';

  @override
  String get themeColorBlue => 'नीला';

  @override
  String get themeColorPurple => 'बैंगनी';

  @override
  String get cartAddAddressToSeeFee =>
      'डिलीवरी शुल्क देखने और ऑर्डर करने के लिए डिलीवरी पता जोड़ें';

  @override
  String get cartAddCaps => '+ जोड़ें';

  @override
  String get cartAddNewAddress => 'नया पता जोड़ें';

  @override
  String get cartAddOns => 'ऐड-ऑन:';

  @override
  String cartAddressDeleted(String title) {
    return '\"$title\" हटा दिया गया';
  }

  @override
  String get cartApplyCaps => 'लागू करें';

  @override
  String get cartApplyCoupon => 'कूपन लागू करें';

  @override
  String cartAvailableBalance(String amount) {
    return 'उपलब्ध बैलेंस: ₹$amount';
  }

  @override
  String get cartCancellationPolicyBody =>
      'कृपया अपना ऑर्डर और पता दोबारा जांच लें।';

  @override
  String get cartChangeCaps => 'बदलें';

  @override
  String get cartChooseDeliveryAddress => 'डिलीवरी पता चुनें';

  @override
  String get cartCodNotAvailable =>
      'इस ऑर्डर के लिए कैश ऑन डिलीवरी उपलब्ध नहीं है';

  @override
  String cartCodNotAvailableAbove(String limit) {
    return '₹$limit से ज़्यादा के ऑर्डर पर उपलब्ध नहीं';
  }

  @override
  String get cartCompleteYourMeal => 'अपने खाने के साथ जोड़ें';

  @override
  String get cartCouldNotLoadCoupons => 'कूपन लोड नहीं हो सके।';

  @override
  String get cartCouldNotUseAddress =>
      'यह पता इस्तेमाल नहीं हो सका। कृपया फिर से कोशिश करें।';

  @override
  String cartCouponAppliedSaved(String code, String amount) {
    return '$code लागू · आपने ₹$amount बचाए';
  }

  @override
  String cartCouponAppliedToast(String code, String amount) {
    return 'कूपन $code लागू हो गया! आपने ₹$amount बचाए';
  }

  @override
  String get cartCouponNotApplicable => 'यह कूपन आपके ऑर्डर पर लागू नहीं होता।';

  @override
  String get cartCouponRemoved => 'कूपन हटा दिया गया';

  @override
  String get cartDelete => 'हटाएं';

  @override
  String get cartDeleteAddress => 'पता हटाएं';

  @override
  String cartDeleteAddressConfirm(String title) {
    return 'क्या आप वाकई \"$title\" को हटाना चाहते हैं?';
  }

  @override
  String get cartDeleteAddressTooltip => 'पता हटाएं';

  @override
  String get cartDeliveryAddress => 'डिलीवरी पता';

  @override
  String get cartEnterCouponCode => 'कूपन कोड डालें';

  @override
  String cartFudronWalletAmount(String amount) {
    return 'Fudron वॉलेट (₹$amount)';
  }

  @override
  String get cartInstant => 'तुरंत';

  @override
  String get cartLowBalance => 'कम बैलेंस';

  @override
  String cartMinOrder(String amount) {
    return 'न्यूनतम ऑर्डर ₹$amount';
  }

  @override
  String get cartNoAddressYet => 'अभी तक कोई पता नहीं जोड़ा गया';

  @override
  String get cartNoEligibleCoupon => 'कोई लागू होने वाला कूपन नहीं मिला।';

  @override
  String get cartNoSavedAddresses =>
      'अभी तक कोई पता सहेजा नहीं गया है। जारी रखने के लिए एक पता जोड़ें।';

  @override
  String get cartOnlinePaymentShort => 'ऑनलाइन भुगतान (UPI/कार्ड)';

  @override
  String cartOrderingPaused(String closedLabel) {
    return '$closedLabel। दोबारा खुलने तक ऑर्डर बंद हैं।';
  }

  @override
  String cartPayWithWallet(String amount) {
    return 'वॉलेट से भुगतान करें (₹$amount)';
  }

  @override
  String get cartPaymentOffersMore => 'भुगतान ऑफ़र और भी बहुत कुछ';

  @override
  String cartPlaceCodOrder(String amount) {
    return 'COD ऑर्डर करें (₹$amount)';
  }

  @override
  String cartProceedToPaymentAmount(String amount) {
    return 'भुगतान के लिए आगे बढ़ें (₹$amount)';
  }

  @override
  String get cartRemoveCaps => 'हटाएं';

  @override
  String get cartReplaceCartButton => 'कार्ट बदलें';

  @override
  String get cartReplaceCartMessage =>
      'आपकी कार्ट में किसी दूसरे रेस्टोरेंट के आइटम हैं।\n\nक्या आप मौजूदा कार्ट खाली करके इस रेस्टोरेंट के आइटम जोड़ना चाहेंगे?';

  @override
  String get cartSelectDeliveryAddress => 'डिलीवरी पता चुनें';

  @override
  String get cartSelected => 'चुना गया';

  @override
  String cartToPay(String amount) {
    return 'कुल देय  ₹$amount';
  }

  @override
  String get cartTryAgainCaps => 'फिर से कोशिश करें';

  @override
  String cartVariant(String variant) {
    return 'वैरिएंट: $variant';
  }

  @override
  String get homeAdBadge => 'विज्ञापन';

  @override
  String homeAdOpenSemantics(String name) {
    return 'विज्ञापन: $name खोलें';
  }

  @override
  String get homeAdRestaurantFallback => 'रेस्टोरेंट';

  @override
  String get homeAdd => 'जोड़ें';

  @override
  String get homeAllCuisines => 'सभी व्यंजन';

  @override
  String get homeChangeAddress => 'पता बदलें';

  @override
  String get homeCheckConnectionLocation =>
      'कृपया अपना इंटरनेट कनेक्शन और लोकेशन सेटिंग जांचें और फिर से कोशिश करें।';

  @override
  String get homeClosed => 'बंद';

  @override
  String get homeClosedNow => 'अभी बंद है';

  @override
  String get homeCouldNotLoadMore => 'और लोड नहीं हो सका।';

  @override
  String get homeCouldNotLoadNearby => 'आस-पास के रेस्टोरेंट लोड नहीं हो सके';

  @override
  String get homeCouldNotLoadRestaurants => 'रेस्टोरेंट लोड नहीं हो सके।';

  @override
  String homeDeliveryFeeLower(String amount) {
    return '₹$amount डिलीवरी';
  }

  @override
  String get homeFindRestaurantsOnMap => 'मैप पर रेस्टोरेंट खोजें';

  @override
  String get homeFreeDelivery => 'मुफ़्त डिलीवरी';

  @override
  String get homeMapCardSubtitle =>
      'आस-पास के रेस्टोरेंट देखें, दूरी जानें और ऑर्डर करें';

  @override
  String get homeMealsAt99 => '₹99 में खाना';

  @override
  String get homeMustTry => 'ज़रूर आज़माएं • ';

  @override
  String homeNearbyRestaurantsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count नज़दीकी\nरेस्टोरेंट',
      one: '$count नज़दीकी\nरेस्टोरेंट',
    );
    return '$_temp0';
  }

  @override
  String get homeNewBadge => 'नया';

  @override
  String homeNoCuisineRestaurantsNearby(String cuisine) {
    return 'अभी आस-पास कोई $cuisine रेस्टोरेंट नहीं है';
  }

  @override
  String get homeNoRestaurantLocations =>
      'अभी किसी रेस्टोरेंट की लोकेशन उपलब्ध नहीं है';

  @override
  String get homeNoRestaurantsNearby => 'आस-पास कोई रेस्टोरेंट नहीं';

  @override
  String get homeNoRestaurantsNearbyBody =>
      'हमें आपकी मौजूदा लोकेशन पर डिलीवरी करने वाला कोई रेस्टोरेंट नहीं मिला। अपना डिलीवरी पता बदलकर देखें या थोड़ी देर बाद फिर देखें।';

  @override
  String get homeNoRestaurantsNearbyNow => 'अभी आस-पास कोई रेस्टोरेंट नहीं है';

  @override
  String get homeOpenMapView => 'मैप व्यू खोलें';

  @override
  String get homePopularCuisines => 'लोकप्रिय व्यंजन';

  @override
  String homePriceForOne(String amount) {
    return '₹$amount एक व्यक्ति के लिए';
  }

  @override
  String get homeQuickDeliveryCaps => 'क्विक डिलीवरी';

  @override
  String get homeRefresh => 'रीफ़्रेश करें';

  @override
  String get homeRestaurantsNearYouTitle => 'आपके पास के रेस्टोरेंट';

  @override
  String get homeTopRestaurants => 'टॉप रेस्टोरेंट';

  @override
  String get homeTryAgain => 'फिर से कोशिश करें';

  @override
  String get homeUnavailable => 'उपलब्ध नहीं';

  @override
  String get navAccount => 'अकाउंट';

  @override
  String get navOffers => 'ऑफ़र';

  @override
  String get notificationsAllCaughtUp => 'आपने सब कुछ देख लिया! 🎉';

  @override
  String get notificationsClearAll => 'सभी हटाएं';

  @override
  String get notificationsCouldNotLoad => 'सूचनाएं लोड नहीं हो सकीं';

  @override
  String get notificationsCouldNotLoadDot => 'सूचनाएं लोड नहीं हो सकीं।';

  @override
  String get notificationsCouldNotLoadMore => 'और लोड नहीं हो सका।';

  @override
  String get notificationsEmptySubtitle =>
      'अभी कोई सूचना नहीं है। अपडेट के लिए बाद में फिर देखें।';

  @override
  String get notificationsHeaderSubtitle =>
      'अपने ऑर्डर और ऑफ़र की हर जानकारी पाते रहें';

  @override
  String get notificationsLoginSubtitle =>
      'अपने ऑर्डर और ख़ास ऑफ़र की जानकारी पाने के लिए कृपया लॉग इन करें।';

  @override
  String get notificationsLoginTitle => 'सूचनाएं देखने के लिए लॉग इन करें';

  @override
  String get notificationsLoginToContinue => 'जारी रखने के लिए लॉग इन करें';

  @override
  String get notificationsTitle => 'सूचनाएं';

  @override
  String get offersCheckBackSoon => 'नई डील और कूपन के लिए जल्द ही फिर देखें।';

  @override
  String get offersCheckConnection =>
      'अपना इंटरनेट कनेक्शन जांचें और फिर से कोशिश करें।';

  @override
  String offersCodeCopied(String code) {
    return 'कोड $code कॉपी हो गया';
  }

  @override
  String get offersCopy => 'कॉपी करें';

  @override
  String get offersCouldNotLoad => 'ऑफ़र लोड नहीं हो सके';

  @override
  String get offersFirstOrderOnly => 'सिर्फ़ पहले ऑर्डर पर';

  @override
  String offersMinOrder(String amount) {
    return 'न्यूनतम ऑर्डर $amount';
  }

  @override
  String get offersNoneNow => 'अभी कोई ऑफ़र नहीं है';

  @override
  String get offersOff => 'छूट';

  @override
  String get offersTitle => 'ऑफ़र';

  @override
  String get offersTryAgain => 'फिर से कोशिश करें';

  @override
  String offersUpToOff(String amount) {
    return '$amount तक की छूट';
  }

  @override
  String offersValidTill(String date) {
    return '$date तक मान्य';
  }

  @override
  String get searchAdd => 'जोड़ें';

  @override
  String searchAddedToCart(String name) {
    return '\"$name\" कार्ट में जोड़ा गया!';
  }

  @override
  String get searchBadgeDish => 'डिश';

  @override
  String get searchBadgeRestaurant => 'रेस्टोरेंट';

  @override
  String get searchClearAll => 'सभी हटाएं';

  @override
  String searchDeliveryFee(String amount) {
    return '₹$amount डिलीवरी';
  }

  @override
  String get searchFailed => 'खोज नहीं हो सकी।';

  @override
  String get searchFreeDelivery => 'मुफ़्त डिलीवरी';

  @override
  String get searchHintHome => '\"बर्गर\", \"पिज़्ज़ा\", \"Fudron\" खोजें...';

  @override
  String get searchHintQuickDelivery => 'क्विक डिलीवरी डील, डिश खोजें...';

  @override
  String get searchNoResults => 'कोई नतीजा नहीं मिला';

  @override
  String searchNoResultsBody(String query) {
    return '\"$query\" से मिलता-जुलता कुछ नहीं मिला। कोई दूसरा खाना या रेस्टोरेंट खोजकर देखें।';
  }

  @override
  String get searchPopularKeywords => 'लोकप्रिय खोजें';

  @override
  String get searchRecentSearches => 'हाल की खोजें';

  @override
  String get searchResults => 'नतीजे';

  @override
  String searchShowingResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count नतीजे मिले, खोज: ',
      one: '1 नतीजा मिला, खोज: ',
    );
    return '$_temp0';
  }

  @override
  String get searchTabDishes => 'डिश';

  @override
  String get searchTabQuickDelivery => 'क्विक डिलीवरी';

  @override
  String get searchTabRestaurants => 'रेस्टोरेंट';

  @override
  String get searchVeg => 'वेज';

  @override
  String get voiceListening => 'सुन रहे हैं...';

  @override
  String get voiceOrTapQuickQuery => 'या कोई क्विक खोज चुनें:';

  @override
  String get voiceProcessing => 'प्रोसेस हो रहा है...';

  @override
  String get voiceRecognized => 'पहचान लिया!';

  @override
  String get voiceSaySomething =>
      'कुछ ऐसा बोलें, जैसे \"बर्गर\", \"पिज़्ज़ा\" या \"KFC\"';

  @override
  String get voiceUnavailable => 'वॉइस सर्च उपलब्ध नहीं है';

  @override
  String get orderAddOns => 'ऐड-ऑन';

  @override
  String get orderAllConversationThreads => 'सभी बातचीत';

  @override
  String get orderBillDetailsCaps => 'बिल विवरण';

  @override
  String get orderBillTotal => 'बिल कुल';

  @override
  String orderByPartner(String name) {
    return '$name द्वारा';
  }

  @override
  String get orderCall => 'कॉल करें';

  @override
  String get orderCancelledAutomatically => 'यह ऑर्डर अपने-आप रद्द हो गया';

  @override
  String get orderCancelledByRestaurantFull =>
      'रेस्टोरेंट ने यह ऑर्डर रद्द कर दिया';

  @override
  String get orderCancelledBySupportFull =>
      'Fudron सपोर्ट ने यह ऑर्डर रद्द कर दिया';

  @override
  String get orderCancelledByYouFull => 'आपने यह ऑर्डर रद्द कर दिया';

  @override
  String get orderCancelledTitle => 'ऑर्डर रद्द हो गया';

  @override
  String get orderCardStatusAccepted => 'ऑर्डर स्वीकार हुआ';

  @override
  String get orderCardStatusOnTheWay => 'रास्ते में';

  @override
  String get orderCardStatusPlaced => 'ऑर्डर हो गया';

  @override
  String get orderCardStatusPreparing => 'तैयार हो रहा है';

  @override
  String get orderCardStatusReadyForPickup => 'पिकअप के लिए तैयार';

  @override
  String get orderCardStatusRiderAtRestaurant => 'राइडर रेस्टोरेंट पर है';

  @override
  String get orderChatWithDeliveryPartner => 'डिलीवरी पार्टनर से चैट';

  @override
  String get orderCouldNotCancel => 'यह ऑर्डर रद्द नहीं हो सका।';

  @override
  String get orderCouldNotLoadMoreOrders => 'और ऑर्डर लोड नहीं हो सके।';

  @override
  String get orderCouldNotLoadOrders => 'आपके ऑर्डर लोड नहीं हो सके।';

  @override
  String get orderCouldNotSubmitRating => 'आपकी रेटिंग सबमिट नहीं हो सकी।';

  @override
  String get orderDeliveredLabel => 'ऑर्डर डिलीवर हो गया';

  @override
  String get orderDeliveryAddressTitle => 'डिलीवरी पता';

  @override
  String get orderDeliveryDetails => 'डिलीवरी विवरण';

  @override
  String get orderDiscountApplied => 'छूट लागू';

  @override
  String get orderFoodBeingPrepared => 'आपका खाना तैयार हो रहा है';

  @override
  String get orderFoodOrder => 'फ़ूड ऑर्डर';

  @override
  String get orderHelpCaps => 'मदद';

  @override
  String get orderIdTitle => 'ऑर्डर आईडी';

  @override
  String orderItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम',
      one: '1 आइटम',
    );
    return '$_temp0';
  }

  @override
  String get orderItemsOrdered => 'ऑर्डर किए गए आइटम';

  @override
  String orderLandmark(String landmark) {
    return 'लैंडमार्क: $landmark';
  }

  @override
  String orderNumberCaps(String number) {
    return 'ऑर्डर #$number';
  }

  @override
  String orderNumberTitle(String number) {
    return 'ऑर्डर #$number';
  }

  @override
  String orderPaidViaMethod(String method) {
    return '$method से भुगतान किया';
  }

  @override
  String get orderPaidViaOnline => 'ऑनलाइन भुगतान किया';

  @override
  String get orderPayCashOnDelivery => 'कैश ऑन डिलीवरी';

  @override
  String get orderPayOnDeliveryQr => 'डिलीवरी पर भुगतान (QR)';

  @override
  String get orderPayUpiCard => 'UPI / कार्ड';

  @override
  String get orderPaymentDetails => 'भुगतान विवरण';

  @override
  String get orderPaymentLabel => 'भुगतान';

  @override
  String get orderPaymentMethod => 'तरीका';

  @override
  String get orderPaymentStatus => 'स्थिति';

  @override
  String get orderPaymentTime => 'समय';

  @override
  String get orderPlacedSuccessfully => 'आपका ऑर्डर सफलतापूर्वक हो गया।';

  @override
  String get orderPlatformFeeWithGst => 'प्लेटफ़ॉर्म शुल्क (GST सहित)';

  @override
  String orderQty(int quantity) {
    return 'मात्रा: $quantity';
  }

  @override
  String get orderRatingNew => 'नया';

  @override
  String get orderReasonLabel => 'कारण';

  @override
  String get orderReasonNotGiven => 'कोई कारण नहीं बताया गया।';

  @override
  String get orderReasonRestaurantNoResponse =>
      'रेस्टोरेंट ने समय पर जवाब नहीं दिया, इसलिए ऑर्डर रद्द कर दिया गया।';

  @override
  String get orderReasonRestaurantUnable =>
      'रेस्टोरेंट यह ऑर्डर स्वीकार नहीं कर सका।';

  @override
  String get orderRefundAmount => 'रिफंड राशि';

  @override
  String orderRefundLineFailed(String amount) {
    return '$amount का रिफंड विफल रहा। कृपया \'मदद चाहिए\' से सपोर्ट टीम से संपर्क करें।';
  }

  @override
  String orderRefundLinePending(String amount) {
    return '$amount का रिफ़ंड प्रक्रिया में है।';
  }

  @override
  String orderRefundLineProcessed(String amount) {
    return '$amount आपके मूल भुगतान माध्यम में रिफंड कर दिए गए हैं।';
  }

  @override
  String orderRefundLineWillStart(String amount) {
    return '$amount का रिफंड आपके मूल भुगतान माध्यम में शुरू किया जाएगा।';
  }

  @override
  String get orderRefundStatus => 'रिफंड स्थिति';

  @override
  String get orderRestaurantClosed => 'बंद';

  @override
  String get orderRestaurantLabel => 'रेस्टोरेंट';

  @override
  String get orderRestaurantOpen => 'खुला';

  @override
  String get orderRestaurantPackaging => 'रेस्टोरेंट पैकेजिंग';

  @override
  String get orderSomethingElse => 'कुछ और ऑर्डर करें';

  @override
  String orderStatusWithValue(String status) {
    return 'ऑर्डर स्थिति: $status';
  }

  @override
  String get orderSubAwaitingRestaurant =>
      'रेस्टोरेंट की पुष्टि का इंतज़ार है।';

  @override
  String get orderSubCancelled => 'आपका ऑर्डर रद्द कर दिया गया है।';

  @override
  String get orderSubDelivered => 'आपका ऑर्डर सफलतापूर्वक डिलीवर हो गया।';

  @override
  String get orderSubPreparing => 'रेस्टोरेंट आपका खाना तैयार कर रहा है।';

  @override
  String get orderSubProcessing => 'हम आपका ऑर्डर प्रोसेस कर रहे हैं।';

  @override
  String get orderSubRefundInitiated => 'रिफंड शुरू कर दिया गया है।';

  @override
  String get orderSubRefundProcessed => 'रिफंड प्रोसेस हो गया है।';

  @override
  String get orderSubRiderOnTheWay => 'राइडर आपकी लोकेशन की ओर आ रहा है।';

  @override
  String get orderSupport => 'सपोर्ट';

  @override
  String get orderSupportConversation => 'सपोर्ट से बातचीत';

  @override
  String get orderTotalLabel => 'ऑर्डर कुल';

  @override
  String get orderTransactionId => 'ट्रांज़ैक्शन आईडी';

  @override
  String get orderViewMenu => 'मेन्यू देखें';

  @override
  String get orderViewOrderDetails => 'ऑर्डर विवरण देखें';

  @override
  String get orderWaitingForRestaurantConfirmation =>
      'रेस्टोरेंट की पुष्टि का इंतज़ार...';

  @override
  String get orderWasCancelled => 'यह ऑर्डर रद्द कर दिया गया';

  @override
  String get orderYourOrderCaps => 'आपका ऑर्डर';

  @override
  String get paymentStatusFailed => 'विफल';

  @override
  String get paymentStatusPaid => 'भुगतान हो गया';

  @override
  String get paymentStatusPending => 'लंबित';

  @override
  String get paymentStatusRefunded => 'रिफंड हो गया';

  @override
  String get trackingAddress => 'पता';

  @override
  String get trackingCallRestaurant => 'रेस्टोरेंट को कॉल करें';

  @override
  String get trackingCallDeliveryPartner => 'डिलीवरी पार्टनर को कॉल करें';

  @override
  String get trackingCancelOrder => 'ऑर्डर रद्द करें';

  @override
  String get trackingCancelOrderQuestion => 'ऑर्डर रद्द करें?';

  @override
  String get trackingContact => 'संपर्क';

  @override
  String get trackingCouldNotLoadDetails => 'ट्रैकिंग विवरण लोड नहीं हो सका।';

  @override
  String get trackingCouldNotLoadOrder => 'आपका ऑर्डर लोड नहीं हो सका।';

  @override
  String get trackingCouldNotOpenDialer => 'डायलर नहीं खुल सका।';

  @override
  String trackingCouponCode(String code) {
    return 'कोड $code';
  }

  @override
  String get trackingDeliveryDetails => 'डिलीवरी विवरण';

  @override
  String get trackingDeliveryOtp => 'डिलीवरी OTP';

  @override
  String get trackingDeliveryPartnerFallback => 'डिलीवरी पार्टनर';

  @override
  String get trackingDeliveryPartnerTitle => 'डिलीवरी पार्टनर';

  @override
  String get trackingExpandMap => 'मैप बड़ा करें';

  @override
  String get trackingKeepOrder => 'ऑर्डर रखें';

  @override
  String get trackingLiveTrackingActive => 'लाइव ट्रैकिंग चालू है';

  @override
  String get trackingLocatingRider => 'आपके राइडर की लोकेशन ढूँढ रहे हैं';

  @override
  String get trackingOnTheWayToAddress => 'आपके डिलीवरी पते की ओर आ रहा है';

  @override
  String get trackingOrderCancelled => 'ऑर्डर रद्द कर दिया गया।';

  @override
  String get trackingOrderDeliveredEnjoy =>
      '🎉 ऑर्डर डिलीवर हो गया! खाने का आनंद लें।';

  @override
  String get trackingOrderStatus => 'ऑर्डर स्थिति';

  @override
  String get trackingOrderSummary => 'ऑर्डर सारांश';

  @override
  String trackingPaidVia(String method) {
    return '$method से भुगतान किया';
  }

  @override
  String trackingRatingsCount(int count) {
    return '$count रेटिंग';
  }

  @override
  String get trackingReasonOptional => 'कारण (वैकल्पिक)';

  @override
  String get trackingRecenterOnRoute => 'रूट पर वापस जाएँ';

  @override
  String get trackingSafetyNote =>
      'आपका ऑर्डर Fudron डिलीवरी सुरक्षा से सुरक्षित है।';

  @override
  String get trackingShareMyOrder => 'मेरा Fudron ऑर्डर';

  @override
  String trackingShareMyOrderFrom(String restaurant) {
    return '$restaurant से मेरा Fudron ऑर्डर';
  }

  @override
  String trackingShareOrderId(String id) {
    return 'ऑर्डर $id';
  }

  @override
  String get trackingShareOtpWithPartner =>
      'यह कोड अपने डिलीवरी पार्टनर को बताएँ';

  @override
  String trackingShareStatus(String status) {
    return 'स्थिति: $status';
  }

  @override
  String get trackingTotalPaid => 'कुल भुगतान';

  @override
  String get trackingTrackingDeliveryPartner =>
      'डिलीवरी पार्टनर को ट्रैक कर रहे हैं';

  @override
  String get trackingWaitingForDeliveryPartner =>
      'डिलीवरी पार्टनर का इंतज़ार है';

  @override
  String get trackingYourAddress => 'आपका पता';

  @override
  String get trackingYourOrder => 'आपका ऑर्डर';

  @override
  String get trackingZoomIn => 'ज़ूम इन करें';

  @override
  String get trackingZoomOut => 'ज़ूम आउट करें';

  @override
  String get foodInvalidLink => 'अमान्य प्रोडक्ट लिंक।';

  @override
  String get foodUnableToLoad =>
      'प्रोडक्ट लोड नहीं हो सका। लिंक की समय-सीमा समाप्त हो गई हो सकती है।';

  @override
  String get foodDishUnavailable => 'यह डिश अभी उपलब्ध नहीं है।';

  @override
  String get foodProductNotFound => 'प्रोडक्ट नहीं मिला';

  @override
  String get restaurantGoToHome => 'होम पर जाएं';

  @override
  String get restaurantInvalidLink => 'अमान्य रेस्टोरेंट लिंक।';

  @override
  String get restaurantUnableToLoad =>
      'रेस्टोरेंट लोड नहीं हो सका। लिंक की समय-सीमा समाप्त हो गई हो सकती है।';

  @override
  String get restaurantUnavailable => 'यह रेस्टोरेंट अभी उपलब्ध नहीं है।';

  @override
  String get restaurantNotFound => 'रेस्टोरेंट नहीं मिला';

  @override
  String foodKcal(int count) {
    return '$count कैलोरी';
  }

  @override
  String get foodServingSize => 'सर्विंग साइज़';

  @override
  String get foodCustomizeYourOrder => 'अपना ऑर्डर कस्टमाइज़ करें';

  @override
  String get foodBestseller => 'बेस्टसेलर';

  @override
  String get foodSpicy => 'तीखा';

  @override
  String foodPercentDiscount(int percent) {
    return '$percent% छूट';
  }

  @override
  String foodPercentOff(int percent) {
    return '$percent% छूट';
  }

  @override
  String get foodQuantity => 'मात्रा';

  @override
  String foodPriceEach(String price) {
    return '$price प्रति आइटम';
  }

  @override
  String get foodCookingInstructions => 'खाना बनाने के निर्देश';

  @override
  String get foodCookingInstructionsSubtitle =>
      'रेस्टोरेंट के लिए एलर्जी या पसंद बताएं';

  @override
  String get foodCookingInstructionsHint => 'जैसे: कम तीखा, प्याज़ नहीं';

  @override
  String get foodChooseASize => 'साइज़ चुनें';

  @override
  String get foodAddExtrasLower => 'एक्स्ट्रा जोड़ें';

  @override
  String foodAddItemAmount(String amount) {
    return 'आइटम जोड़ें • $amount';
  }

  @override
  String get foodRequiredLabel => 'ज़रूरी';

  @override
  String get store99PopularCuisines => 'लोकप्रिय व्यंजन';

  @override
  String get store99QuickDelivery => 'क्विक डिलीवरी';

  @override
  String get store99TrendingDishesNearYou => 'आपके पास ट्रेंडिंग डिशेज़';

  @override
  String get store99BigSavingsTopBrands => 'टॉप ब्रांड्स पर बड़ी बचत';

  @override
  String get store99ExploreMeals => '₹99 मील्स देखें';

  @override
  String get store99QuickDeliveryCaps => 'क्विक डिलीवरी';

  @override
  String get store99MealsAt99 => '₹99 में मील्स';

  @override
  String get store99HeroSubtitle => 'स्वादिष्ट पसंद, फटाफट डिलीवरी';

  @override
  String get store99SearchHint => '\'क्विक डिलीवरी\' मील्स खोजें...';

  @override
  String get store99AllCuisines => 'सभी व्यंजन';

  @override
  String get store99AllBrands => 'सभी ब्रांड';

  @override
  String get store99NoDeals => 'अभी कोई क्विक डिलीवरी डील उपलब्ध नहीं है।';

  @override
  String get store99CheckBackSoon =>
      '₹99 या उससे कम में स्वादिष्ट मील्स के लिए जल्द ही फिर देखें।';

  @override
  String get store99RestaurantFallback => 'रेस्टोरेंट';

  @override
  String get restaurantFailedToLoadMenu => 'मेन्यू लोड नहीं हो सका';

  @override
  String get restaurantFailedToLoadRestaurantMenu =>
      'रेस्टोरेंट का मेन्यू लोड नहीं हो सका।';

  @override
  String get store99FailedToLoad =>
      '99 स्टोर के प्रोडक्ट लोड नहीं हो सके। कृपया पुनः प्रयास करें।';

  @override
  String get store99FailedToFilter => 'व्यंजन के अनुसार फ़िल्टर नहीं हो सका।';

  @override
  String get payLaterCouldNotLoad => 'पे लेटर की जानकारी लोड नहीं हो सकी।';

  @override
  String get walletFailedToLoad =>
      'वॉलेट की जानकारी लोड नहीं हो सकी। कृपया अपना कनेक्शन जांचें।';

  @override
  String get walletEnterAmountBetween =>
      '₹10 से ₹50,000 के बीच राशि दर्ज करें।';

  @override
  String get payLaterDueCleared =>
      'आपके वॉलेट से पे लेटर का बकाया चुका दिया गया।';

  @override
  String get payLaterCouldNotStartRepayment => 'भुगतान शुरू नहीं हो सका।';

  @override
  String get payLaterNotEligibleYet => 'अभी पात्र नहीं हैं';

  @override
  String get payLaterNotEligibleBody =>
      '3 ऑर्डर डिलीवर होने और साफ़ भुगतान इतिहास होने पर पे लेटर अपने-आप अनलॉक हो जाएगा।';

  @override
  String get payLaterAmountDue => 'बकाया राशि';

  @override
  String get payLaterCreditLimit => 'क्रेडिट लिमिट';

  @override
  String get payLaterAvailableLabel => 'उपलब्ध';

  @override
  String get payLaterDueMustBeCleared =>
      'नया ऑर्डर देने से पहले आपको अपना बकाया चुकाना होगा।';

  @override
  String get payLaterPayFromWallet => 'Fudron वॉलेट से भुगतान करें';

  @override
  String get payLaterPayOnline => 'ऑनलाइन भुगतान करें (UPI / कार्ड)';

  @override
  String get payLaterNoOutstandingDue =>
      'आपका कोई बकाया नहीं है। अपनी लिमिट तक क्रेडिट पर ऑर्डर करने के लिए चेकआउट पर पे लेटर चुनें।';

  @override
  String get walletRefresh => 'वॉलेट रिफ्रेश करें';

  @override
  String get walletTransactionHistory => 'लेन-देन का इतिहास';

  @override
  String walletItemsCount(int count) {
    return '$count आइटम';
  }

  @override
  String get walletTotalCashbackEarned => 'कुल कमाया गया कैशबैक';

  @override
  String get walletTotalRefunded => 'कुल रिफंड';

  @override
  String get walletAvailableBalance => 'उपलब्ध बैलेंस';

  @override
  String walletIncludesCashback(String amount) {
    return '$amount रेफ़रल कमाई शामिल है';
  }

  @override
  String get walletAddMoneyToWalletCaps => 'वॉलेट में पैसे जोड़ें';

  @override
  String get walletBenefitInstantRefunds => 'तुरंत रिफंड';

  @override
  String get walletBenefitInstantRefundsDesc => 'सीधे वॉलेट में';

  @override
  String get walletBenefitOneClickPay => '1-क्लिक पेमेंट';

  @override
  String get walletBenefitOneClickPayDesc => 'पेमेंट फ़ेल होने का झंझट नहीं';

  @override
  String get walletBenefitSafe => '100% सुरक्षित';

  @override
  String get walletBenefitSafeDesc => 'Razorpay से सुरक्षित';

  @override
  String get walletBenefitNoExpiry => 'कोई समय-सीमा नहीं';

  @override
  String get walletBenefitNoExpiryDesc => 'कैशबैक रिवॉर्ड';

  @override
  String get walletWhyUse => 'Fudron वॉलेट क्यों इस्तेमाल करें?';

  @override
  String get walletFilterAllHistory => 'पूरा इतिहास';

  @override
  String get walletFilterCreditsCashback => 'क्रेडिट और कैशबैक';

  @override
  String get walletFilterRefundHistory => 'रिफंड इतिहास';

  @override
  String get walletRecent => 'हाल ही में';

  @override
  String get walletNoTransactions => 'कोई लेन-देन नहीं मिला';

  @override
  String get walletNoCredits => 'अभी तक कोई क्रेडिट या कैशबैक लेन-देन नहीं';

  @override
  String get walletNoRefunds => 'कोई रिफंड इतिहास नहीं मिला';

  @override
  String get walletEmptySubtitle =>
      'आपके आने वाले लेन-देन, कैशबैक रिवॉर्ड और ऑर्डर रिफंड यहां दिखाई देंगे।';

  @override
  String get walletUnableToLoad => 'वॉलेट लोड नहीं हो सका';

  @override
  String get walletRetryCaps => 'फिर से कोशिश करें';

  @override
  String get walletAddMoneyTitle => 'Fudron वॉलेट में पैसे जोड़ें';

  @override
  String get walletTopUpSubtitle =>
      'UPI, कार्ड या नेटबैंकिंग से तुरंत टॉप-अप करें';

  @override
  String get walletEnterAmount => 'राशि दर्ज करें';

  @override
  String walletAmountRange(String min, String max) {
    return '$min से $max के बीच';
  }

  @override
  String get walletRecommendedAmounts => 'सुझाई गई राशि';

  @override
  String walletProceedToPay(String amount) {
    return '$amount का भुगतान करें';
  }

  @override
  String get walletStatusCompleted => 'पूर्ण';

  @override
  String get walletStatusSuccess => 'सफल';

  @override
  String get walletStatusPending => 'लंबित';

  @override
  String get walletStatusProcessing => 'प्रोसेस हो रहा है';

  @override
  String get walletStatusProcessed => 'प्रोसेस हो गया';

  @override
  String get walletStatusFailed => 'विफल';

  @override
  String get walletStatusCancelled => 'रद्द';

  @override
  String get walletStatusRefunded => 'रिफंड हो गया';

  @override
  String referralEarnedAmount(String amount) {
    return '$amount कमाए';
  }

  @override
  String get referralStatusCredited => 'क्रेडिट हो गया';

  @override
  String get referralStatusRejected => 'अस्वीकृत';

  @override
  String get referralStatusWaiting => 'ऑर्डर का इंतज़ार';

  @override
  String get referralTitle => 'रेफ़र करें और कमाएं';

  @override
  String referralInviteHeadline(String amount) {
    return 'दोस्त को बुलाएं, $amount कमाएं';
  }

  @override
  String referralEarnWhenFriendOrders(String amount) {
    return 'जब आपका दोस्त अपना पहला ऑर्डर पूरा करेगा, तो आप $amount कमाएंगे!';
  }

  @override
  String referralTotalEarned(String amount) {
    return 'कमाए: $amount';
  }

  @override
  String referralCount(int count) {
    return '$count रेफ़रल';
  }

  @override
  String get referralPrinterLabel => 'fudron\nरिवॉर्ड्स';

  @override
  String get referralTapToCreate => 'बनाने के लिए टैप करें';

  @override
  String get referralInvitedFriends => 'आमंत्रित दोस्त';

  @override
  String referralError(String error) {
    return 'त्रुटि: $error';
  }

  @override
  String referralShareWithLink(String reward, String link) {
    return 'Fudron पर मेरे साथ जुड़ें और अपने पहले ऑर्डर पर $reward की छूट पाएं! $link';
  }

  @override
  String referralShareWithCode(String code) {
    return 'Fudron से जुड़ें। मेरा रेफ़रल कोड इस्तेमाल करें: $code';
  }

  @override
  String referralEarnOnEvery(String amount) {
    return 'हर रेफ़रल पर $amount कमाएं';
  }

  @override
  String get referralEarnCreditsSubtitle =>
      'जब आपका दोस्त अपना पहला ऑर्डर पूरा करेगा, तो आपको क्रेडिट मिलेंगे!';

  @override
  String referralCodeCopied(String code) {
    return 'कोड $code कॉपी हो गया!';
  }

  @override
  String referralCopyCode(String code) {
    return 'कोड कॉपी करें: $code';
  }

  @override
  String referralYouAndFriendEarn(String amount, String friendAmount) {
    return 'सफल रेफ़रल पर आपको $amount और आपके दोस्त को\n$friendAmount मिलेंगे';
  }

  @override
  String get referralTicketLabel => 'टिकट';

  @override
  String get referralYouAndFriendGet => 'आपको और दोस्त को मिलेंगे';

  @override
  String get referralOnFirstOrder => 'पहले सफल ऑर्डर पर';

  @override
  String get referralCodeLabel => 'रेफ़रल कोड';

  @override
  String get referralShareYourTicket => 'अपना टिकट शेयर करें';

  @override
  String supportCalling(String phone) {
    return '$phone पर कॉल किया जा रहा है...';
  }

  @override
  String supportOpeningMail(String email) {
    return '$email पर मेल खोला जा रहा है...';
  }

  @override
  String get supportClose => 'बंद करें';

  @override
  String get supportPhone => 'फ़ोन';

  @override
  String get supportEmail => 'ईमेल';

  @override
  String get supportThankYou => 'Fudron चुनने के लिए धन्यवाद!';

  @override
  String get editProfilePhotoSelected =>
      'प्रोफ़ाइल फ़ोटो चुन ली गई! लागू करने के लिए \"बदलाव सहेजें\" पर टैप करें।';

  @override
  String editProfileCameraError(String error) {
    return 'कैमरा/गैलरी तक पहुँच नहीं हो सकी: $error';
  }

  @override
  String get editProfileChangePhotoTitle => 'प्रोफ़ाइल फ़ोटो बदलें 📷';

  @override
  String get editProfileTakePhoto => 'फ़ोटो लें';

  @override
  String get editProfileTakePhotoSubtitle =>
      'फ़ोटो लेने के लिए कैमरे का उपयोग करें';

  @override
  String get editProfileChooseGallery => 'गैलरी से चुनें';

  @override
  String get editProfileChooseGallerySubtitle => 'अपनी गैलरी से फ़ोटो चुनें';

  @override
  String get editProfileEditNameTitle => 'पूरा नाम बदलें ✏️';

  @override
  String get editProfileFullName => 'पूरा नाम';

  @override
  String get editProfileNameHint => 'अपना पूरा नाम दर्ज करें';

  @override
  String get editProfileUpdateName => 'नाम अपडेट करें';

  @override
  String get editProfileEditEmailTitle => 'ईमेल पता बदलें ✉️';

  @override
  String get editProfileEmailAddress => 'ईमेल पता';

  @override
  String get editProfileUpdateEmail => 'ईमेल अपडेट करें';

  @override
  String get editProfileEditPhoneTitle => 'फ़ोन नंबर बदलें 📞';

  @override
  String get editProfileMobileNumber => 'मोबाइल नंबर';

  @override
  String get editProfilePhoneHint => '10 अंकों का मोबाइल नंबर';

  @override
  String get editProfileUpdatePhone => 'फ़ोन अपडेट करें';

  @override
  String editProfileUploadPhotoError(String error) {
    return 'आपकी फ़ोटो अपलोड नहीं हो सकी: $error';
  }

  @override
  String get editProfileSaveError =>
      'आपकी प्रोफ़ाइल सहेजी नहीं जा सकी। कृपया पुनः प्रयास करें।';

  @override
  String get editProfileSaveSuccess =>
      'प्रोफ़ाइल जानकारी सफलतापूर्वक अपडेट हो गई! 🎉';

  @override
  String get editProfileNotAdded => 'नहीं जोड़ा गया';

  @override
  String get editProfileSubtitle => 'अपनी प्रोफ़ाइल जानकारी अपडेट करें';

  @override
  String get editProfileChangePhoto => 'प्रोफ़ाइल फ़ोटो बदलें';

  @override
  String get editProfilePhotoFormats => 'JPG, PNG या WEBP। अधिकतम आकार 2MB';

  @override
  String get editProfilePersonalInfo => 'व्यक्तिगत जानकारी';

  @override
  String get editProfileDateOfBirth => 'जन्म तिथि';

  @override
  String get editProfileAddress => 'पता';

  @override
  String get editProfileHomeAddress => 'घर का पता';

  @override
  String get editProfileAddWorkAddress => 'ऑफ़िस का पता जोड़ें (वैकल्पिक)';

  @override
  String get editProfileAddWorkAddressSubtitle =>
      'बेहतर डिलीवरी के लिए अपने ऑफ़िस का पता जोड़ें';

  @override
  String get editProfileSaveChanges => 'बदलाव सहेजें';

  @override
  String get editProfileVerified => 'सत्यापित';

  @override
  String helpDialerError(String phone) {
    return '$phone के लिए डायलर नहीं खुल सका';
  }

  @override
  String helpEmailClientError(String email) {
    return '$email के लिए ईमेल ऐप नहीं खुल सका';
  }

  @override
  String get helpGotIt => 'समझ गया';

  @override
  String get helpQuickHelp => 'त्वरित सहायता';

  @override
  String get helpContactUs => 'संपर्क करें';

  @override
  String get helpAlwaysHere => 'हम आपकी मदद के लिए हमेशा मौजूद हैं।';

  @override
  String get helpHeroLine1 => 'हम यहाँ हैं';

  @override
  String get helpHeroLine2 => 'आपकी मदद के लिए!';

  @override
  String get helpHeroSubtitle =>
      'कोई समस्या आ रही है? हमारी सहायता टीम आपकी मदद के लिए तैयार है।';

  @override
  String get helpFaqsTitle => 'सामान्य प्रश्न';

  @override
  String get helpFaqsSubtitle => 'आम सवालों के जवाब पाएं';

  @override
  String get helpOrderIssuesTitle => 'ऑर्डर से जुड़ी समस्याएं';

  @override
  String get helpOrderIssuesSubtitle => 'आपके ऑर्डर और ट्रैकिंग में मदद';

  @override
  String get helpRefundTitle => 'रिफंड और भुगतान';

  @override
  String get helpRefundSubtitle => 'रिफंड और भुगतान से जुड़े सवाल';

  @override
  String get helpReportTitle => 'समस्या की रिपोर्ट करें';

  @override
  String get helpReportSubtitle => 'कुछ गलत हुआ हो तो हमें बताएं';

  @override
  String get helpCallUs => 'हमें कॉल करें';

  @override
  String get helpCallUsSubtitle => 'हमारी सहायता टीम से बात करें';

  @override
  String get helpEmailUs => 'हमें ईमेल करें';

  @override
  String get helpEmailUsSubtitle => 'हम जल्द से जल्द जवाब देते हैं';

  @override
  String get helpLiveChat => 'लाइव चैट';

  @override
  String get helpLiveChatSubtitle => 'हमारी सहायता टीम से चैट करें';

  @override
  String get helpLiveChatHours => 'सुबह 9 से रात 9 बजे तक उपलब्ध';

  @override
  String privacyCopyright(String year) {
    return '© $year Fudron. सर्वाधिकार सुरक्षित।';
  }

  @override
  String get privacyFooter => 'आपकी गोपनीयता हमारी प्राथमिकता है।';

  @override
  String get privacyHeroLine1 => 'आपकी गोपनीयता\n';

  @override
  String get privacyHeroLine2 => 'मायने रखती है';

  @override
  String get privacyHeroSubtitle =>
      'Fudron में, हम आपकी व्यक्तिगत जानकारी की सुरक्षा करने और आपको एक सुरक्षित अनुभव देने के लिए प्रतिबद्ध हैं।';

  @override
  String get termsTitle => 'नियम और शर्तें';

  @override
  String get termsFooterAgree =>
      'Fudron का उपयोग करके, आप इन नियमों और शर्तों से सहमत होते हैं।';

  @override
  String get termsHeroLine1 => 'नियम और\n';

  @override
  String get termsHeroLine2 => 'शर्तें';

  @override
  String get termsHeroIntroPrefix => 'कृपया ';

  @override
  String get termsHeroIntroSuffix =>
      ' ऐप का उपयोग करने से पहले इन शर्तों को ध्यान से पढ़ें।';

  @override
  String get termsNeedHelp => 'मदद चाहिए?';

  @override
  String get termsNeedHelpSubtitle =>
      'यदि आपके कोई प्रश्न हैं, तो बेझिझक हमसे संपर्क करें।';

  @override
  String get orderDeliveredByPrefix => 'डिलीवरी पार्टनर: ';

  @override
  String get orderDeliveredContactPartner => 'डिलीवरी पार्टनर से संपर्क करें';

  @override
  String get orderDeliveredEarnRewards => 'रिवॉर्ड कमाएं';

  @override
  String orderDeliveredEarnUpTo(String amount) {
    return '$amount तक कमाएं';
  }

  @override
  String get orderDeliveredFudronSafety => 'Fudron डिलीवरी सुरक्षा।';

  @override
  String get orderDeliveredHowWasDelivery => 'आपका डिलीवरी अनुभव कैसा रहा?';

  @override
  String get orderDeliveredHowWasFood => 'खाना कैसा था?';

  @override
  String orderDeliveredItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम',
      one: '1 आइटम',
    );
    return '$_temp0';
  }

  @override
  String get orderDeliveredNotDelivered => 'ऑर्डर डिलीवर नहीं हुआ?';

  @override
  String get orderDeliveredOrderSummary => 'ऑर्डर सारांश';

  @override
  String get orderDeliveredProtectedWith => 'आपका ऑर्डर सुरक्षित है\n';

  @override
  String get orderDeliveredRateBoth =>
      'कृपया खाने और डिलीवरी, दोनों को रेटिंग दें।';

  @override
  String get orderDeliveredRateFood => 'कृपया अपने खाने को रेटिंग दें।';

  @override
  String get orderDeliveredReferFriends => 'दोस्तों को रेफ़र करें और';

  @override
  String get orderDeliveredReferNow => 'अभी रेफ़र करें';

  @override
  String get orderDeliveredSubmitRating => 'रेटिंग सबमिट करें';

  @override
  String get orderDeliveredThanksForRating => 'रेटिंग देने के लिए धन्यवाद!';

  @override
  String orderDeliveredTo(String name) {
    return 'डिलीवर किया गया: $name';
  }

  @override
  String get orderDetailsCancelCaps => 'रद्द करें';

  @override
  String get orderDetailsCancelConfirm =>
      'क्या आप वाकई यह ऑर्डर रद्द करना चाहते हैं?';

  @override
  String get orderDetailsCancelOrderCaps => 'ऑर्डर रद्द करें';

  @override
  String get orderDetailsCancelReasonLabel => 'रद्द करने का कारण (वैकल्पिक)';

  @override
  String get orderDetailsCancelTitle => 'ऑर्डर रद्द करें';

  @override
  String get orderDetailsCancelledSuccess => 'ऑर्डर सफलतापूर्वक रद्द हो गया।';

  @override
  String get orderDetailsCouldNotLoad => 'ऑर्डर का विवरण लोड नहीं हो सका।';

  @override
  String get orderDetailsKeepOrder => 'नहीं, ऑर्डर रखें';

  @override
  String get orderDetailsTrackLive => 'लाइव ट्रैक करें';

  @override
  String get ordersListContactSupport => 'सहायता से संपर्क करें';

  @override
  String get ordersListFilterTitle => 'ऑर्डर फ़िल्टर करें 🔍';

  @override
  String get ordersListNeedHelpSubtitle =>
      'ऑर्डर से जुड़ी किसी भी समस्या के लिए हमारी सहायता टीम से संपर्क करें।';

  @override
  String get ordersListNoActive => 'कोई सक्रिय ऑर्डर नहीं';

  @override
  String get ordersListNoActiveSubtitle =>
      'आपके सक्रिय फ़ूड ऑर्डर यहां दिखाई देंगे।';

  @override
  String get ordersListNoPast => 'कोई पिछला ऑर्डर नहीं';

  @override
  String get ordersListNoPastSubtitle =>
      'आपका कोई पूरा हुआ या रद्द किया गया पिछला ऑर्डर नहीं है।';

  @override
  String get ordersListRateCta => 'अपने खाने और डिलीवरी अनुभव को रेटिंग दें';

  @override
  String get ordersListThanksForRating =>
      'अपने ऑर्डर को रेटिंग देने के लिए धन्यवाद!';

  @override
  String get rateOrderDeliveryCommentHint =>
      'डिलीवरी के बारे में टिप्पणी जोड़ें (वैकल्पिक)';

  @override
  String get rateOrderFoodCommentHint =>
      'खाने के बारे में टिप्पणी जोड़ें (वैकल्पिक)';

  @override
  String get rateOrderFoodRating => 'खाने की रेटिंग';

  @override
  String get rateOrderItemCommentHint => 'इस आइटम पर टिप्पणी करें (वैकल्पिक)';

  @override
  String get rateOrderPartnerRating => 'डिलीवरी पार्टनर की रेटिंग';

  @override
  String get rateOrderRateBoth =>
      'कृपया खाने और डिलीवरी पार्टनर, दोनों को रेटिंग दें।';

  @override
  String get rateOrderRateItems => 'आइटम को रेटिंग दें';

  @override
  String get rateOrderSubmit => 'रेटिंग सबमिट करें';

  @override
  String get rateOrderTitle => 'अपने ऑर्डर को रेटिंग दें';

  @override
  String get reviewsTitle => 'रेटिंग और रिव्यू';

  @override
  String get reviewsNoRatingsYet => 'अभी तक कोई रेटिंग नहीं';

  @override
  String reviewsRatingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count रेटिंग',
      one: '$count रेटिंग',
    );
    return '$_temp0';
  }

  @override
  String get reviewsYourReviews => 'आपके रिव्यू';

  @override
  String get reviewsNoneYet =>
      'आपने अभी तक इस रेस्टोरेंट का रिव्यू नहीं किया है। अपने अगले ऑर्डर के बाद इसे रेट करें।';

  @override
  String get restaurantMenuUnavailable => 'रेस्टोरेंट उपलब्ध नहीं है';

  @override
  String get restaurantMenuLocation => 'रेस्टोरेंट की लोकेशन';

  @override
  String get restaurantMenuNew => 'नया';

  @override
  String get restaurantMenuFeatured => 'फ़ीचर्ड';

  @override
  String get restaurantMenuClosedBrowseNote =>
      'आप मेनू देख सकते हैं; रेस्टोरेंट दोबारा खुलने पर ऑर्डर कर सकेंगे।';

  @override
  String restaurantMenuSearchHint(String name) {
    return '$name में व्यंजन खोजें';
  }

  @override
  String get restaurantMenuVeg => 'वेज';

  @override
  String get restaurantMenuNonVeg => 'नॉन-वेज';

  @override
  String get restaurantMenuNoDishesMatch =>
      'आपके फ़िल्टर से मेल खाता कोई व्यंजन नहीं है।';

  @override
  String restaurantMenuItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count आइटम',
      one: '$count आइटम',
    );
    return '$_temp0';
  }

  @override
  String get restaurantMenuButton => 'मेनू';

  @override
  String get restaurantMenuCategories => 'मेनू श्रेणियां';

  @override
  String get profileScreenThemeLight => 'लाइट';

  @override
  String get profileScreenThemeDark => 'डार्क';

  @override
  String get profileScreenThemeSystem => 'सिस्टम';

  @override
  String get profileScreenUserFallback => 'उपयोगकर्ता';

  @override
  String profileScreenShareInviteText(String appName, String url) {
    return 'स्वादिष्ट खाने की डिलीवरी के लिए $appName ऐप आज़माएं: $url';
  }

  @override
  String get profileScreenInviteCopied =>
      'ऐप इनवाइट लिंक क्लिपबोर्ड पर कॉपी हो गया! 🚀';

  @override
  String get profileScreenDeleteAccountFailed =>
      'खाता नहीं हटाया जा सका। कृपया पुनः प्रयास करें।';

  @override
  String get profileScreenSavedAddressesTitle => 'सहेजे गए पते 📍';

  @override
  String get profileScreenNoSavedAddresses => 'अभी तक कोई पता सहेजा नहीं गया';

  @override
  String get profileScreenDefaultBadge => 'डिफ़ॉल्ट';

  @override
  String get profileScreenAddNewAddress => 'नया पता जोड़ें';

  @override
  String get profileScreenDeleteAddressFailed =>
      'यह पता नहीं हटाया जा सका। कृपया पुनः प्रयास करें।';

  @override
  String get profileScreenAvailableCoupons => 'उपलब्ध कूपन 🏷️';

  @override
  String profileScreenCouponCopied(String code) {
    return 'कूपन कोड $code कॉपी हो गया!';
  }

  @override
  String get profileScreenSelectThemeAppearance => 'थीम का रूप चुनें 🎨';

  @override
  String get profileScreenLightMode => 'लाइट मोड';

  @override
  String get profileScreenDarkMode => 'डार्क मोड';

  @override
  String get profileScreenSystemDefault => 'सिस्टम डिफ़ॉल्ट';

  @override
  String get profileScreenAppThemeTitle => 'ऐप थीम 🎨';

  @override
  String get reviewsLoadMore => 'और रिव्यू देखें';

  @override
  String get reviewsEmpty => 'अभी तक कोई रिव्यू नहीं';

  @override
  String get reviewsEmptyHint =>
      'यहाँ से ऑर्डर करने वाले ग्राहकों के रिव्यू यहाँ दिखेंगे।';

  @override
  String get reviewsLoadError => 'रिव्यू लोड नहीं हो सके';

  @override
  String get reviewsLoadErrorHint =>
      'अपना इंटरनेट कनेक्शन जाँचें और फिर से कोशिश करें।';

  @override
  String get chatOrderTitle => 'ऑर्डर चैट';

  @override
  String get chatWithRestaurant => 'रेस्टोरेंट से चैट करें';

  @override
  String chatWithName(String name) {
    return '$name से चैट करें';
  }

  @override
  String get chatEmptyBodyRestaurant =>
      'यहाँ भेजे गए संदेश केवल इस ऑर्डर के रेस्टोरेंट तक पहुँचते हैं।';

  @override
  String get chatEmptyBodyPartner =>
      'यहाँ भेजे गए संदेश केवल आपके डिलीवरी पार्टनर तक पहुँचते हैं।';

  @override
  String chatOrderSubtitle(String number) {
    return 'ऑर्डर #$number · रेस्टोरेंट और डिलीवरी पार्टनर';
  }

  @override
  String chatOrderSubtitleRestaurant(String number) {
    return 'ऑर्डर #$number · रेस्टोरेंट';
  }

  @override
  String chatOrderSubtitlePartner(String number) {
    return 'ऑर्डर #$number · डिलीवरी पार्टनर';
  }

  @override
  String get chatConnecting => 'कनेक्ट हो रहा है…';

  @override
  String get chatOnline => 'लाइव';

  @override
  String get chatReconnecting => 'ऑफ़लाइन · दोबारा कनेक्ट हो रहा है…';

  @override
  String get chatEmptyTitle => 'नमस्ते कहें 👋';

  @override
  String get chatEmptyBody =>
      'यहाँ भेजे गए संदेश इस ऑर्डर के रेस्टोरेंट और आपके डिलीवरी पार्टनर तक पहुँचते हैं।';

  @override
  String get chatClosedNote => 'चैट बंद · यह ऑर्डर अब सक्रिय नहीं है';

  @override
  String get chatNotSentRetry => 'नहीं भेजा गया · दोबारा भेजने के लिए टैप करें';

  @override
  String get chatSending => 'भेजा जा रहा है…';

  @override
  String get chatSenderRestaurant => 'रेस्टोरेंट';

  @override
  String get chatSenderDriver => 'डिलीवरी पार्टनर';

  @override
  String get chatNoAccess => 'आपको इस चैट को देखने की अनुमति नहीं है।';

  @override
  String get chatLoadFailed => 'संदेश लोड नहीं हो सके';

  @override
  String get chatToday => 'आज';

  @override
  String get chatYesterday => 'कल';

  @override
  String get chatSend => 'भेजें';

  @override
  String get chatOpen => 'चैट';

  @override
  String chatUnreadBadge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count अपठित संदेश',
      one: '1 अपठित संदेश',
    );
    return '$_temp0';
  }

  @override
  String chatMessagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count संदेश',
      one: '1 संदेश',
    );
    return '$_temp0';
  }

  @override
  String get chatHistoryHint => 'संदेश 7 दिनों तक सुरक्षित रहते हैं';

  @override
  String get chatTypeMessage => 'संदेश लिखें';

  @override
  String get chatCompletedReadOnly =>
      'ऑर्डर पूरा हुआ — संदेश केवल पढ़ने के लिए हैं';

  @override
  String get cmsNoContent => 'फ़िलहाल कोई सामग्री उपलब्ध नहीं है।';

  @override
  String referralCodeShort(String code) {
    return 'कोड: $code';
  }

  @override
  String referralShareEarnAmount(String amount) {
    return 'शेयर करें और $amount कमाएं';
  }

  @override
  String get referralShareEarn => 'शेयर करें और रिवॉर्ड कमाएं';

  @override
  String get referralInviteHeadlineNoAmount => 'दोस्त को बुलाएं, रिवॉर्ड कमाएं';

  @override
  String get referralYouGet => 'आपको मिलेंगे';

  @override
  String referralFriendGets(String amount) {
    return 'दोस्त को पहले ऑर्डर पर $amount मिलेंगे';
  }
}
