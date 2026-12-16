// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Fudron';

  @override
  String exitMessage(Object user) {
    return 'Hello $user';
  }

  @override
  String get home => 'Home';

  @override
  String get search => 'Search';

  @override
  String get cart => 'Cart';

  @override
  String get orders => 'Orders';

  @override
  String get profile => 'Profile';

  @override
  String get add => 'ADD';

  @override
  String get addToCart => 'Add to Cart';

  @override
  String get addItems => 'Add Items';

  @override
  String get viewCart => 'View Cart';

  @override
  String get checkout => 'Checkout';

  @override
  String get placeOrder => 'Place Order';

  @override
  String get proceedToPayment => 'Proceed to Payment';

  @override
  String get totalPaid => 'Total Paid';

  @override
  String get billDetails => 'Bill Details';

  @override
  String get itemTotal => 'Item Total';

  @override
  String get deliveryFee => 'Delivery Fee';

  @override
  String get platformFee => 'Platform Fee';

  @override
  String get taxesAndCharges => 'GST / Taxes';

  @override
  String get discount => 'Discount';

  @override
  String get couponDiscount => 'Coupon Discount';

  @override
  String get walletDiscount => 'Wallet Discount';

  @override
  String get packingCharges => 'Packing Charges';

  @override
  String get tip => 'Tip';

  @override
  String get ratings => 'Ratings';

  @override
  String get prepTime => 'Prep Time';

  @override
  String get calories => 'Calories';

  @override
  String get orderPlaced => 'Order placed!';

  @override
  String get orderConfirmed => 'Order confirmed!';

  @override
  String get trackOrder => 'Track Order';

  @override
  String get continueShopping => 'Continue Shopping';

  @override
  String get reorderItems => 'Reorder these items';

  @override
  String get deliveryAddress => 'Delivering to';

  @override
  String get cookingRequests => 'Cooking requests';

  @override
  String get replaceCart => 'Replace Cart?';

  @override
  String get store99 => '99 Store';

  @override
  String get loginTitleNewUser => 'Complete your Profile';

  @override
  String get loginTitleExisting => 'Enter your phone number';

  @override
  String loginSubtitleNewUser(Object phone) {
    return 'Enter your name to register your account with +91 $phone';
  }

  @override
  String get loginSubtitleExisting =>
      'We will send a 4-digit verification code to verify your phone number.';

  @override
  String get fullNameHint => 'Full Name (Required)';

  @override
  String get emailHintOptional => 'Email Address (Optional)';

  @override
  String get alreadyRegistered => 'Already registered? ';

  @override
  String get newToFudron => 'New to Fudron? ';

  @override
  String get signIn => 'Sign In';

  @override
  String get createAccount => 'Create Account';

  @override
  String get continueAndSendOtp => 'Continue & Send OTP';

  @override
  String get continueLabel => 'Continue';

  @override
  String get agreeToTermsPrefix => 'By continuing, you agree to our ';

  @override
  String get termsOfService => 'Terms of Service';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get orDivider => 'OR';

  @override
  String get continueAsGuest => 'Continue as Guest';

  @override
  String get language => 'Language';

  @override
  String get english => 'English';

  @override
  String get hindi => 'Hindi';

  @override
  String get restaurantsNearYou => 'RESTAURANTS NEAR YOU';

  @override
  String get popularBrands => 'POPULAR BRANDS';

  @override
  String restaurantsDeliveringToYou(Object count) {
    return '$count RESTAURANTS DELIVERING TO YOU';
  }

  @override
  String get searchHint => 'Search for \'Pizza\', \'Burger\', \'Fries\'...';

  @override
  String get viewAll => 'View All';

  @override
  String get pillTrending => 'Trending';

  @override
  String get pillNow => 'Now';

  @override
  String get pillStore => 'Store';

  @override
  String get pillBuy1Get1 => 'Buy 1 Get 1';

  @override
  String get pillFree => 'Free';

  @override
  String get pillFreeCaps => 'FREE';

  @override
  String get pillDelivery => 'Delivery';

  @override
  String get pillPureVeg => 'Pure Veg';

  @override
  String get pillNearYou => 'Near You';

  @override
  String get myCart => 'My Cart';

  @override
  String get savedAddresses => 'Saved Addresses';

  @override
  String get wallet => 'Wallet';

  @override
  String get coupons => 'Coupons';

  @override
  String get favorites => 'Favorites';

  @override
  String get myOrders => 'My Orders';

  @override
  String get logout => 'Logout';

  @override
  String get selectPaymentMethod => 'Select Payment Method';

  @override
  String totalPayableAmount(Object amount) {
    return 'Total Payable Amount: $amount';
  }

  @override
  String get onlinePayment => 'Online Payment (UPI, Cards, NetBanking)';

  @override
  String get cashOnDelivery => 'Cash on Delivery (COD)';

  @override
  String get fudronWallet => 'Fudron Wallet';

  @override
  String get change => 'Change';

  @override
  String get activeOrders => 'Active Orders';

  @override
  String get pastOrders => 'Past Orders';

  @override
  String get profileSubtitle => 'Manage your account, orders & preferences';

  @override
  String get guestUser => 'Guest User';

  @override
  String get loginPromptOrders =>
      'Log in to unlock orders, addresses & rewards';

  @override
  String get loginPromptDetails =>
      'Sign in to access your orders, saved addresses & profile details.';

  @override
  String get loginSignUp => 'LOG IN / SIGN UP';

  @override
  String get notificationsAndAlerts => 'Notifications & Alerts';

  @override
  String get pushAlertsSubtitle => 'Push alerts & promo settings';

  @override
  String get vegMode => 'Veg Mode';

  @override
  String get vegModeSubtitle => 'Show only vegetarian food items';

  @override
  String get appearanceSettings => 'Appearance Settings';

  @override
  String themeMode(Object mode) {
    return 'Theme: $mode mode';
  }

  @override
  String get appTheme => 'App Theme';

  @override
  String get favoritesSubtitle => 'Your favorite restaurants & dishes';

  @override
  String get viewAllOrders => 'View All Orders';

  @override
  String get upcoming => 'Upcoming';

  @override
  String get completed => 'Completed';

  @override
  String get cancelled => 'Cancelled';

  @override
  String get refunds => 'Refunds';

  @override
  String get referAndEarn => 'Refer & Earn';

  @override
  String get helpAndSupport => 'Help & Support';

  @override
  String get helpSupportSubtitle => 'FAQs, orders, refunds & support';

  @override
  String get rateApp => 'Rate App';

  @override
  String get rateAppSubtitle => 'Rate us on the app store';

  @override
  String get shareApp => 'Share App';

  @override
  String get shareAppSubtitle => 'Share Fudron food delivery app with friends';

  @override
  String get logOut => 'Log Out';

  @override
  String get logOutConfirm =>
      'Are you sure you want to log out of your account?';

  @override
  String get loggedOutSuccess => 'Logged out successfully';

  @override
  String get cancelLabel => 'Cancel';

  @override
  String get deleteAccount => 'Delete Account';

  @override
  String get editProfile => 'Edit Profile';

  @override
  String get logInToAccount => 'Log In to Account';

  @override
  String get unlocksAfterOrders => 'Unlocks after 3 orders';

  @override
  String get viewBalance => 'View Balance';

  @override
  String get emptyCart => 'Your cart is empty';

  @override
  String get noRestaurantsFound => 'No restaurants found';

  @override
  String get somethingWentWrong => 'Something went wrong';

  @override
  String get pleaseSelectAddress => 'Please select an address';

  @override
  String get confirm => 'Confirm';

  @override
  String get retry => 'Retry';

  @override
  String get save => 'Save';

  @override
  String activeCoupons(Object count) {
    return '$count Active';
  }

  @override
  String payLaterDue(Object amount) {
    return 'Due: $amount';
  }

  @override
  String payLaterAvailable(Object amount) {
    return 'Available: $amount';
  }

  @override
  String get payLater => 'Pay Later';

  @override
  String clearDueToUseAgain(Object amount) {
    return 'Clear your $amount due to use this again';
  }

  @override
  String availableCreditPayNextTime(Object amount) {
    return 'Available credit: $amount · pay next time';
  }

  @override
  String get paySecurelyRazorpay => 'Pay securely via Razorpay payment gateway';

  @override
  String get payInCashOnDelivery => 'Pay in cash when your food is delivered';

  @override
  String get grandTotal => 'Grand Total';

  @override
  String get addMoney => 'Add Money';

  @override
  String get inclTaxes => 'Incl. taxes';

  @override
  String get gstLabel => 'GST';

  @override
  String get taxesLabel => 'Taxes';

  @override
  String get couldNotCalculateBill =>
      'Could not calculate bill. Please try again.';

  @override
  String get addDeliveryAddressToProceed =>
      'Add a delivery address to place your order.';

  @override
  String get pleaseSelectDeliveryAddress =>
      'Please select a delivery address to proceed.';

  @override
  String get couldNotLoadAddress =>
      'Could not load your saved address. Check your connection and try again.';

  @override
  String insufficientWalletBalance(Object balance, Object needed) {
    return 'Insufficient wallet balance ($balance). Need $needed.';
  }

  @override
  String get cookingRequestHint => 'e.g. Make it less spicy, no onions...';

  @override
  String get saveRequest => 'Save Request';

  @override
  String get editRequest => 'Edit request';

  @override
  String get cookingRequest => 'Cooking request';

  @override
  String get cartEmptySubtitle =>
      'Looks like you haven\'t added anything\nto your cart yet.';

  @override
  String get startShopping => 'Start Shopping';

  @override
  String get explorePopularCategories => 'Explore popular categories';

  @override
  String get categoryMeals => 'Meals';

  @override
  String get categoryPizza => 'Pizza';

  @override
  String get categoryDesserts => 'Desserts';

  @override
  String get categoryBeverages => 'Beverages';

  @override
  String get exclusiveOffers => 'Exclusive offers!';

  @override
  String get exclusiveOffersSubtitle => 'Grab the best deals and save more.';

  @override
  String activeOrdersCount(Object count) {
    return 'Active Orders ($count)';
  }

  @override
  String pastOrdersCount(Object count) {
    return 'Past Orders ($count)';
  }

  @override
  String get notificationsSubtitle => 'Open notification settings';

  @override
  String savedCount(int count) {
    return '$count Saved';
  }

  @override
  String appearanceThemeMode(String mode) {
    return 'Theme: $mode mode';
  }

  @override
  String get helpSupport => 'Help & Support';

  @override
  String get cancel => 'Cancel';

  @override
  String get pickBrandColor => 'Pick your favorite brand color';

  @override
  String get selectLanguage => 'Select Language';

  @override
  String get deleteAccountConfirm =>
      'This will permanently delete your account and all data. This cannot be undone.';

  @override
  String get logOutMessage =>
      'Are you sure you want to log out of your account?';

  @override
  String get deleteAccountMessage =>
      'This permanently deletes your account, orders, addresses, wallet balance and saved data. This cannot be undone.';

  @override
  String get typeDeleteToConfirm => 'Type DELETE to confirm';

  @override
  String get required => 'REQUIRED';

  @override
  String get optional => 'OPTIONAL';

  @override
  String get chooseSize => 'Choose Size';

  @override
  String get selectOneOption => 'Select 1 option';

  @override
  String get includedLabel => 'Included';

  @override
  String get addExtras => 'Add Extras';

  @override
  String get selectAnyYouLike => 'Select any that you like';

  @override
  String addToCartAmount(String amount) {
    return 'Add to Cart • $amount';
  }

  @override
  String updateCartAmount(String amount) {
    return 'Update Cart • $amount';
  }

  @override
  String get ordersSubtitle => 'Track, view and reorder your food';

  @override
  String orderIdLabel(String id) {
    return 'Order ID: $id';
  }

  @override
  String get reorder => 'REORDER';

  @override
  String get trackOrderUpper => 'TRACK ORDER';

  @override
  String orderedAtLabel(String time) {
    return 'Ordered: $time';
  }

  @override
  String get billTotalLabel => 'Bill Total: ';

  @override
  String get statusDelivered => 'Delivered';

  @override
  String get cancelledByRestaurant => 'Cancelled by restaurant';

  @override
  String get cancelledByYou => 'Cancelled by you';

  @override
  String get onTheWay => 'On the Way';

  @override
  String get filterAll => 'All';

  @override
  String get filterDelivered => 'Delivered';

  @override
  String get filterCancelled => 'Cancelled';

  @override
  String itemCountPlural(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get errSomethingWentWrongTryAgain =>
      'Something went wrong. Please try again.';

  @override
  String get errNoInternetConnection => 'No internet connection.';

  @override
  String get errRequestTimedOut => 'The request timed out. Please try again.';

  @override
  String get errSessionExpired => 'Session expired. Please log in again.';

  @override
  String get errCheckDetailsTryAgain =>
      'Please check the details and try again.';

  @override
  String get errTooManyAttempts =>
      'Too many attempts. Please wait a moment and try again.';

  @override
  String get errNotFound => 'Not found.';

  @override
  String get errSecureConnectionFailed => 'Secure connection failed.';

  @override
  String get errRequestCancelled => 'Request cancelled.';

  @override
  String get errTooManyRequests =>
      'Too many requests, please try again in a moment.';

  @override
  String get validationInvalidEmail => 'Please enter a valid email address';

  @override
  String validationDidYouMeanDomain(String domain) {
    return 'Did you mean $domain? Please check your email address';
  }

  @override
  String get validationInvalidPhone =>
      'Please enter a valid 10-digit mobile number';

  @override
  String get validationInvalidPincode => 'Please enter a valid 6-digit pincode';

  @override
  String get validationEnterFullName => 'Please enter your full name';

  @override
  String get validationNameLettersOnly =>
      'Name can only contain letters and spaces';

  @override
  String get authLoginSuccessful => 'Login successful';

  @override
  String get authLoggedOut => 'Logged out';

  @override
  String get profileNothingToUpdate => 'Nothing to update';

  @override
  String get profileUpdated => 'Profile updated';

  @override
  String get accountDeleted => 'Account deleted';

  @override
  String get orderRefunded => 'Refunded';

  @override
  String get orderRefundInProgress => 'Refund in progress';

  @override
  String get orderRefundFailed => 'Refund failed';

  @override
  String get orderConfirmingAnyMoment => 'Confirming any moment now';

  @override
  String orderConfirmingWithinSecs(int secs) {
    return 'Confirming within ${secs}s';
  }

  @override
  String orderUsuallyConfirmedWithin(int mins, int secs) {
    return 'Usually confirmed within ${mins}m ${secs}s';
  }

  @override
  String get orderStatusAwaitingPayment => 'Awaiting payment';

  @override
  String get orderStatusOrderPlaced => 'Order placed';

  @override
  String get orderStatusScheduled => 'Scheduled';

  @override
  String get orderStatusConfirmed => 'Confirmed';

  @override
  String get orderStatusPreparing => 'Preparing your food';

  @override
  String get orderStatusReadyForPickup => 'Ready for pickup';

  @override
  String get orderStatusRiderAtRestaurant => 'Rider at restaurant';

  @override
  String get orderStatusOnTheWay => 'On the way';

  @override
  String get orderStatusRiderArrived => 'Rider has arrived';

  @override
  String get orderStageOrderConfirmed => 'Order confirmed';

  @override
  String get orderStageFoodReady => 'Food is ready';

  @override
  String get orderStagePickedUp => 'Order picked up';

  @override
  String get orderStageArrivingAtDoor => 'Arriving at your door';

  @override
  String get orderEtaArrivingSoon => 'Arriving soon';

  @override
  String orderEtaArrivingInMins(int mins) {
    String _temp0 = intl.Intl.pluralLogic(
      mins,
      locale: localeName,
      other: 'Arriving in $mins mins',
      one: 'Arriving in 1 min',
    );
    return '$_temp0';
  }

  @override
  String orderEtaRiderReachingRestaurantInMins(int mins) {
    String _temp0 = intl.Intl.pluralLogic(
      mins,
      locale: localeName,
      other: 'Rider reaching restaurant in $mins mins',
      one: 'Rider reaching restaurant in 1 min',
    );
    return '$_temp0';
  }

  @override
  String get orderEtaCalculating => 'Calculating...';

  @override
  String orderEtaMinsShort(int mins) {
    String _temp0 = intl.Intl.pluralLogic(
      mins,
      locale: localeName,
      other: '$mins mins',
      one: '1 min',
    );
    return '$_temp0';
  }

  @override
  String orderDistanceKmAway(String km) {
    return '$km km away';
  }

  @override
  String get restaurantCurrentlyClosed => 'Currently closed';

  @override
  String restaurantClosedOpensAt(String time) {
    return 'Currently closed · Opens at $time';
  }

  @override
  String get restaurantTagFreeDelivery => 'Free Delivery';

  @override
  String get chatStatusClosed => 'Closed';

  @override
  String get chatStatusInProgress => 'In Progress';

  @override
  String get chatStatusOpen => 'Open';

  @override
  String get searchTypeRestaurant => 'Restaurant';

  @override
  String get searchTypeDish => 'Dish';

  @override
  String get searchTypeCategory => 'Category';

  @override
  String get searchTypeBrand => 'Brand';

  @override
  String get searchTypeStore99Meal => '₹99 Meal';

  @override
  String walletCashbackBanner(
    String value,
    String maxCashback,
    String minOrder,
  ) {
    return 'Get $value cashback up to $maxCashback on orders above $minOrder';
  }

  @override
  String get referralFriendFallback => 'Friend';

  @override
  String get menuCategoryRecommended => 'Recommended';

  @override
  String get menuCategoryOther => 'Other';

  @override
  String shareProductFromRestaurant(String product, String restaurant) {
    return 'Check out \"$product\" from $restaurant on Fudron!';
  }

  @override
  String shareProduct(String product) {
    return 'Check out \"$product\" on Fudron!';
  }

  @override
  String shareRestaurant(String restaurant) {
    return 'Check out $restaurant on Fudron!';
  }

  @override
  String get shareOrderNowOnFudron => 'Order now on Fudron:';

  @override
  String get locationServicesOff =>
      'Location services (GPS) are turned off. Please turn on location services and try again.';

  @override
  String get locationPermissionDenied => 'Location permission was denied.';

  @override
  String get locationPermissionPermanentlyDenied =>
      'Location permission is permanently denied. Please enable it in app settings.';

  @override
  String get locationCouldNotObtain =>
      'Could not obtain current location. Please make sure GPS is active.';

  @override
  String get notifOrderUpdateTitle => 'Order Update';

  @override
  String get notifChannelHighImportanceName => 'High Importance Notifications';

  @override
  String get notifChannelHighImportanceDescription =>
      'This channel is used for order status push notifications.';

  @override
  String get notifChannelOrderUpdatesName => 'Order updates';

  @override
  String get notifChannelOrderUpdatesDescription =>
      'Order confirmed, cancelled and delivery updates.';

  @override
  String get notifDisabledTitle => 'Notifications Disabled';

  @override
  String get notifDisabledMessage =>
      'Notifications are required to receive real-time updates about your food orders (Order Accepted, Out for Delivery, Delivered, etc.). Please enable notifications in App Settings.';

  @override
  String get notifLater => 'Later';

  @override
  String get notifOpenSettings => 'Open Settings';

  @override
  String get paymentOnlineUnavailable =>
      'Online payment is not available right now. Your order was not charged.';

  @override
  String get paymentDescriptionOrder => 'Order payment';

  @override
  String get paymentTopUpUnavailable =>
      'Wallet top-up is unavailable right now.';

  @override
  String get paymentDescriptionWalletTopUp => 'Wallet top-up';

  @override
  String get paymentDescriptionPayLaterRepayment => 'Pay Later repayment';

  @override
  String get paymentCouldNotOpen => 'Could not open the payment screen.';

  @override
  String get paymentPayLaterDueCleared => 'Pay Later due cleared.';

  @override
  String get paymentWalletToppedUp => 'Wallet topped up successfully.';

  @override
  String get paymentMissingOrderReference => 'Missing order reference.';

  @override
  String get paymentSuccessful => 'Payment successful.';

  @override
  String get paymentConfirming =>
      'We are confirming your payment. This can take a moment.';

  @override
  String get paymentCancelled => 'Payment cancelled.';

  @override
  String get paymentFailed => 'Payment failed.';

  @override
  String get paymentCompletingInWalletApp =>
      'Completing payment in your wallet app.';

  @override
  String get speechMicPermissionDenied =>
      'Microphone permission denied. Please enable it in device Settings.';

  @override
  String get speechUnavailable =>
      'Voice recognition unavailable on this device/browser.';

  @override
  String speechUnableToStart(String error) {
    return 'Unable to start speech recognition: $error';
  }

  @override
  String get aboutUs => 'About Us';

  @override
  String get aboutWhyChooseFudron => 'Why Choose Fudron?';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutTagline => 'Fastest Food Delivery';

  @override
  String get commonClose => 'Close';

  @override
  String get aboutFoodAndDrink => 'Food & Drink';

  @override
  String get aboutHeadlineLine1 => 'Good Food. Great Moments.\n';

  @override
  String get aboutHeadlineLine2 => 'Delivered to You.';

  @override
  String get aboutDescription =>
      'Fudron is your trusted food delivery platform, connecting you with the best restaurants, cafés and food partners. Fresh meals, quick delivery and delightful experiences – all at your fingertips.';

  @override
  String get aboutStatFast => 'Fast';

  @override
  String get aboutStatDelivery => 'Delivery';

  @override
  String get aboutStatSecure => 'Secure';

  @override
  String get aboutStatPayments => 'Payments';

  @override
  String get aboutStatBest => 'Best';

  @override
  String get aboutStatOffers => 'Offers';

  @override
  String get aboutOurMission => 'Our Mission';

  @override
  String get aboutMissionText =>
      'To make food ordering effortless by delivering quality meals quickly, safely and affordably through smart technology and excellent service.';

  @override
  String get aboutOurVision => 'Our Vision';

  @override
  String get aboutVisionText =>
      'To become the most trusted Food & Drink platform, connecting millions of customers with the best local restaurants and creating memorable food experiences.';

  @override
  String get aboutFeatureVarietyTitle => 'Wide Variety';

  @override
  String get aboutFeatureVarietyDesc =>
      'Explore diverse restaurants and cuisines.';

  @override
  String get aboutFeatureFastTitle => 'Fast Delivery';

  @override
  String get aboutFeatureFastDesc =>
      'Quick and reliable delivery at your doorstep.';

  @override
  String get aboutFeatureTrackingTitle => 'Live Tracking';

  @override
  String get aboutFeatureTrackingDesc => 'Track your order in real-time.';

  @override
  String get aboutFeaturePaymentsTitle => 'Secure Payments';

  @override
  String get aboutFeaturePaymentsDesc => 'Multiple secure payment options.';

  @override
  String get aboutFeatureOffersTitle => 'Exciting Offers';

  @override
  String get aboutFeatureOffersDesc => 'Enjoy exclusive deals and discounts.';

  @override
  String get aboutFeatureEasyTitle => 'Easy to Use';

  @override
  String get aboutFeatureEasyDesc => 'Simple, smooth and modern experience.';

  @override
  String get aboutCompanyName => 'Company Name';

  @override
  String get aboutCategory => 'Category';

  @override
  String get aboutWebsite => 'Website';

  @override
  String get aboutEmail => 'Email';

  @override
  String get aboutCustomerSupport => 'Customer Support';

  @override
  String get aboutThankYouTitle => 'Thank you for being a part of Fudron!';

  @override
  String get aboutThankYouSubtitle =>
      'We are grateful for your trust and support.';

  @override
  String get addressLocationServicesDisabled => 'Location Services Disabled';

  @override
  String get addressTurnOnGps =>
      'Please turn on GPS location services on your device.';

  @override
  String get addressLocationPermissionNeeded => 'Location Permission Needed';

  @override
  String get addressLocationPermanentlyDenied =>
      'Location access is permanently denied. Please enable location permissions in App Settings.';

  @override
  String get addressCouldNotDetectLocation =>
      'Could not detect current location. Please try again.';

  @override
  String get addressLocationDetectedFilled =>
      'Current location detected and filled successfully!';

  @override
  String get commonOpenSettings => 'Open Settings';

  @override
  String get addressEnterCity => 'Please enter your city';

  @override
  String get addressEnterState => 'Please enter your state';

  @override
  String get addressCouldNotSave => 'Could not save address. Please try again.';

  @override
  String get addressReceiverDetails => 'Receiver Details';

  @override
  String get addressUseMyAccountDetails => 'Use my account details';

  @override
  String get addressLocationDetails => 'Location Details';

  @override
  String get addressBuildingHint => 'Building / Floor / Flat *';

  @override
  String get addressStreetHint => 'Street / Landmark';

  @override
  String get addressAreaHint => 'Area / Locality *';

  @override
  String get addressDetecting => 'Detecting';

  @override
  String get addressGpsFix => 'GPS Fix';

  @override
  String get addressCityHint => 'City';

  @override
  String get addressStateHint => 'State';

  @override
  String get addressPincodeHint => 'Pincode';

  @override
  String get addressSaveAsHint => 'Save address as *';

  @override
  String get addressDeliveryInstructionsOptional =>
      'Delivery Instructions (optional)';

  @override
  String get addressSearchHint => 'Search for area, street or landmark';

  @override
  String get addressFindingAddress => 'Finding address...';

  @override
  String get addressMoveMapToSetLocation => 'Move map to set location';

  @override
  String get addressUseCurrentLocation => 'Use Current Location';

  @override
  String get addressDetectingGps =>
      'Detecting your GPS position & reverse geocoding...';

  @override
  String addressGpsCoordinatesDetected(String lat, String lng) {
    return 'GPS coordinates detected: $lat, $lng';
  }

  @override
  String get addressTapToDetect =>
      'Tap to automatically detect & fill address via GPS';

  @override
  String get addressPresetAvoidBell => 'Avoid ringing bell';

  @override
  String get addressPresetLeaveAtDoor => 'Leave at door';

  @override
  String get addressPresetCallOnArrival => 'Call upon arrival';

  @override
  String get addressPresetBewarePets => 'Beware of pets';

  @override
  String get addressQuickSuggestions => 'Quick Suggestions:';

  @override
  String get addressInstructionsHint =>
      'Add directions to reach location, landmark, gate code...';

  @override
  String get addressSaveAddress => 'Save Address';

  @override
  String get addressTypeHome => 'Home';

  @override
  String get addressTypeOffice => 'Office';

  @override
  String get addressTypeOther => 'Other';

  @override
  String get addressCouldNotSwitch =>
      'Couldn\'t switch address. Please try again.';

  @override
  String get authCouldNotSendOtp => 'Could not send OTP. Please try again.';

  @override
  String get authTrustSecureTitle => '100% Secure';

  @override
  String get authTrustSecureSubtitle => 'Your data is safe\nwith us';

  @override
  String get authTrustQuickTitle => 'Quick & Easy';

  @override
  String get authTrustQuickSubtitle => 'Get started in\njust seconds';

  @override
  String get authTrustLovedTitle => 'Loved by Millions';

  @override
  String get authTrustLovedSubtitle => 'Trusted by food\nlovers like you';

  @override
  String get authEnterMobileHint => 'Enter 10-digit mobile number';

  @override
  String get authEnter4DigitCode => 'Please enter the 4-digit code';

  @override
  String get authInvalidOtp => 'Invalid OTP. Please try again.';

  @override
  String get authCouldNotResendOtp => 'Could not resend OTP.';

  @override
  String authNewOtpSent(String phone) {
    return 'New OTP code sent to +91 $phone';
  }

  @override
  String get authVerifyOtpTitle => 'Verify OTP 🔒';

  @override
  String authEnterCodeSentTo(String phone) {
    return 'Enter the 4-digit code sent to +91 $phone';
  }

  @override
  String get authVerifyAndContinue => 'Verify & Continue';

  @override
  String get authDidntReceiveOtp => 'Didn\'t receive OTP? ';

  @override
  String get authSending => 'Sending…';

  @override
  String authResendIn(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get authResendOtp => 'Resend OTP';

  @override
  String get authCouldNotSaveDetails => 'Could not save your details.';

  @override
  String get authAlmostThere => 'Almost there!';

  @override
  String get authTellUsName =>
      'Tell us what to call you so we can personalise your orders.';

  @override
  String get authFullName => 'Full Name';

  @override
  String get authFullNameHint => 'e.g. Rahul';

  @override
  String get authEmail => 'Email';

  @override
  String get authEmailHint => 'Optional — for order receipts';

  @override
  String get chatTyping => 'typing…';

  @override
  String get chatNewMessages => 'New Messages';

  @override
  String get chatSayHello => 'Say hello 👋';

  @override
  String get chatMessageHint => 'Message...';

  @override
  String get chatCouldNotLoad => 'Could not load messages. Pull down to retry.';

  @override
  String get chatCouldNotSend =>
      'Could not send. Check your connection and try again.';

  @override
  String get checkoutItemMissingRestaurant =>
      'This item is missing its restaurant. Please re-add it to the cart.';

  @override
  String get checkoutCouldNotCalculateBill => 'Could not calculate your bill.';

  @override
  String get checkoutCartEmpty => 'Your cart is empty.';

  @override
  String get checkoutBillNotReady => 'Bill not ready. Please try again.';

  @override
  String get checkoutPricesChanged =>
      'Item prices changed. Please review before ordering.';

  @override
  String get checkoutCouldNotPlaceOrder =>
      'Could not place your order. Please try again.';

  @override
  String get checkoutOrderPlacedCod => 'Order placed with Cash on Delivery 🎉';

  @override
  String get checkoutOrderPaidWallet =>
      'Order paid successfully using Fudron Wallet 🎉';

  @override
  String get commonInvalidWebUrl => 'Invalid web page URL';

  @override
  String get commonCouldNotLaunchBrowser =>
      'Could not launch external browser.';

  @override
  String get commonReload => 'Reload';

  @override
  String get commonOpenInBrowser => 'Open in Browser';

  @override
  String get commonFailedToLoadPage => 'Failed to load page';

  @override
  String get commonCheckInternet =>
      'Please check your internet connection and try again.';

  @override
  String get commonTryAgain => 'Try Again';

  @override
  String get commonExitFudron => 'Exit Fudron?';

  @override
  String get commonExitConfirm => 'Are you sure you want to exit the app?';

  @override
  String get commonExit => 'Exit';

  @override
  String get commonReadLess => 'Read less';

  @override
  String get commonReadMore => 'Read more';

  @override
  String get commonNoInternet => 'No internet connection';

  @override
  String get commonClosedCaps => 'CLOSED';

  @override
  String get commonClosed => 'Closed';

  @override
  String favoritesRestaurantsTab(int count) {
    return 'Restaurants ($count)';
  }

  @override
  String favoritesDishesTab(int count) {
    return 'Dishes ($count)';
  }

  @override
  String get favoritesNoRestaurants => 'No favorite restaurants';

  @override
  String get favoritesNoRestaurantsSubtitle =>
      'Tap the heart on any restaurant to save it here for quick access later.';

  @override
  String get favoritesNoDishes => 'No favorite dishes';

  @override
  String get favoritesNoDishesSubtitle =>
      'Tap the heart on any food item to save it here for fast ordering.';

  @override
  String get favoritesTitle => 'Favorites';

  @override
  String get favoritesYourSaved => 'Your saved favorites';

  @override
  String get favoritesQuickReorders => 'Quick re-orders made easy';

  @override
  String get favoritesEverythingYouLove =>
      'Everything you love, all in one place.';

  @override
  String get locationAllowAccess => 'Allow location access';

  @override
  String get locationTapToSeeNearby => 'Tap to see restaurants near you';

  @override
  String get locationOffForFudron => 'Location is off for Fudron';

  @override
  String get locationTapToOpenSettings => 'Tap to open settings';

  @override
  String get locationTurnOn => 'Turn on location';

  @override
  String get locationTapToOpenLocationSettings =>
      'Tap to open location settings';

  @override
  String get locationCouldNotFindYou => 'Couldn\'t find you';

  @override
  String get locationTapToTryAgain => 'Tap to try again';

  @override
  String get locationLocatingYou => 'Locating you…';

  @override
  String get locationFetchingCurrent => 'Fetching your current location';

  @override
  String get locationCurrentLocation => 'Current location';

  @override
  String get locationYourCurrentLocation => 'Your current location';

  @override
  String get addressSelectDeliveryAddress => 'Select delivery address';

  @override
  String get addressUseCurrentLocationLower => 'Use current location';

  @override
  String get addressSavedAddressesCaps => 'SAVED ADDRESSES';

  @override
  String get addressNoSavedAddresses => 'You have no saved addresses yet.';

  @override
  String get addressAddNewAddress => 'Add new address';

  @override
  String get addressNoLongerAvailable => 'That address is no longer available.';

  @override
  String get commonSomethingWentWrongTryAgain =>
      'Something went wrong. Please try again.';

  @override
  String get navSupport => 'Support';

  @override
  String get navWebView => 'Web View';

  @override
  String get themeColorFudron => 'Fudron Theme';

  @override
  String get themeColorOrange => 'Orange';

  @override
  String get themeColorCoral => 'Coral';

  @override
  String get themeColorGreen => 'Green';

  @override
  String get themeColorBlue => 'Blue';

  @override
  String get themeColorPurple => 'Purple';

  @override
  String get cartAddAddressToSeeFee =>
      'Add a delivery address to see the delivery fee and place your order';

  @override
  String get cartAddCaps => '+ ADD';

  @override
  String get cartAddNewAddress => 'Add new Address';

  @override
  String get cartAddOns => 'Add-ons:';

  @override
  String cartAddressDeleted(String title) {
    return '\"$title\" deleted';
  }

  @override
  String get cartApplyCaps => 'APPLY';

  @override
  String get cartApplyCoupon => 'Apply Coupon';

  @override
  String cartAvailableBalance(String amount) {
    return 'Available balance: ₹$amount';
  }

  @override
  String get cartCancellationPolicyBody =>
      'Please double-check your order and address details.';

  @override
  String get cartChangeCaps => 'CHANGE';

  @override
  String get cartChooseDeliveryAddress => 'Choose a delivery address';

  @override
  String get cartCodNotAvailable =>
      'Cash on delivery is not available for this order';

  @override
  String cartCodNotAvailableAbove(String limit) {
    return 'Not available for orders above ₹$limit';
  }

  @override
  String get cartCompleteYourMeal => 'Complete your meal with';

  @override
  String get cartCouldNotLoadCoupons => 'Couldn\'t load coupons.';

  @override
  String get cartCouldNotUseAddress =>
      'Couldn\'t use that address. Please try again.';

  @override
  String cartCouponAppliedSaved(String code, String amount) {
    return '$code applied · You saved ₹$amount';
  }

  @override
  String cartCouponAppliedToast(String code, String amount) {
    return 'Coupon $code applied! You saved ₹$amount';
  }

  @override
  String get cartCouponNotApplicable =>
      'This coupon is not applicable to your order.';

  @override
  String get cartCouponRemoved => 'Coupon removed';

  @override
  String get cartDelete => 'Delete';

  @override
  String get cartDeleteAddress => 'Delete Address';

  @override
  String cartDeleteAddressConfirm(String title) {
    return 'Are you sure you want to delete \"$title\"?';
  }

  @override
  String get cartDeleteAddressTooltip => 'Delete address';

  @override
  String get cartDeliveryAddress => 'Delivery Address';

  @override
  String get cartEnterCouponCode => 'Enter coupon code';

  @override
  String cartFudronWalletAmount(String amount) {
    return 'Fudron Wallet (₹$amount)';
  }

  @override
  String get cartInstant => 'INSTANT';

  @override
  String get cartLowBalance => 'LOW BALANCE';

  @override
  String cartMinOrder(String amount) {
    return 'Min order ₹$amount';
  }

  @override
  String get cartNoAddressYet => 'No address added yet';

  @override
  String get cartNoEligibleCoupon => 'No eligible coupon found.';

  @override
  String get cartNoSavedAddresses =>
      'No saved addresses yet. Add one to continue.';

  @override
  String get cartOnlinePaymentShort => 'Online Payment (UPI/Cards)';

  @override
  String cartOrderingPaused(String closedLabel) {
    return '$closedLabel. Ordering is paused until it reopens.';
  }

  @override
  String cartPayWithWallet(String amount) {
    return 'PAY WITH WALLET (₹$amount)';
  }

  @override
  String get cartPaymentOffersMore => 'Payment offers & more';

  @override
  String cartPlaceCodOrder(String amount) {
    return 'PLACE COD ORDER (₹$amount)';
  }

  @override
  String cartProceedToPaymentAmount(String amount) {
    return 'PROCEED TO PAYMENT (₹$amount)';
  }

  @override
  String get cartRemoveCaps => 'REMOVE';

  @override
  String get cartReplaceCartButton => 'Replace Cart';

  @override
  String get cartReplaceCartMessage =>
      'Your cart contains items from another restaurant.\n\nWould you like to clear your current cart and add items from this restaurant instead?';

  @override
  String get cartSelectDeliveryAddress => 'Select a delivery address';

  @override
  String get cartSelected => 'Selected';

  @override
  String cartToPay(String amount) {
    return 'To Pay  ₹$amount';
  }

  @override
  String get cartTryAgainCaps => 'TRY AGAIN';

  @override
  String cartVariant(String variant) {
    return 'Variant: $variant';
  }

  @override
  String get homeAdBadge => 'AD';

  @override
  String homeAdOpenSemantics(String name) {
    return 'Ad: open $name';
  }

  @override
  String get homeAdRestaurantFallback => 'restaurant';

  @override
  String get homeAdd => 'Add';

  @override
  String get homeAllCuisines => 'All Cuisines';

  @override
  String get homeChangeAddress => 'Change Address';

  @override
  String get homeCheckConnectionLocation =>
      'Please check your connection and location settings and try again.';

  @override
  String get homeClosed => 'Closed';

  @override
  String get homeClosedNow => 'Closed now';

  @override
  String get homeCouldNotLoadMore => 'Could not load more.';

  @override
  String get homeCouldNotLoadNearby => 'Couldn\'t load nearby restaurants';

  @override
  String get homeCouldNotLoadRestaurants => 'Could not load restaurants.';

  @override
  String homeDeliveryFeeLower(String amount) {
    return '₹$amount delivery';
  }

  @override
  String get homeFindRestaurantsOnMap => 'Find Restaurants on Map';

  @override
  String get homeFreeDelivery => 'Free Delivery';

  @override
  String get homeMapCardSubtitle =>
      'Explore nearby restaurants, check distance & order';

  @override
  String get homeMealsAt99 => 'Meals at ₹99';

  @override
  String get homeMustTry => 'Must Try • ';

  @override
  String homeNearbyRestaurantsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nearby\nrestaurants',
      one: '$count nearby\nrestaurant',
    );
    return '$_temp0';
  }

  @override
  String get homeNewBadge => 'New';

  @override
  String homeNoCuisineRestaurantsNearby(String cuisine) {
    return 'No $cuisine restaurants nearby right now';
  }

  @override
  String get homeNoRestaurantLocations =>
      'No restaurant locations available right now';

  @override
  String get homeNoRestaurantsNearby => 'No restaurants nearby';

  @override
  String get homeNoRestaurantsNearbyBody =>
      'We couldn\'t find any restaurants delivering to your current location. Try changing your delivery address or check back later.';

  @override
  String get homeNoRestaurantsNearbyNow => 'No restaurants nearby right now';

  @override
  String get homeOpenMapView => 'Open Map View';

  @override
  String get homePopularCuisines => 'Popular Cuisines';

  @override
  String homePriceForOne(String amount) {
    return '₹$amount for one';
  }

  @override
  String get homeQuickDeliveryCaps => 'QUICK DELIVERY';

  @override
  String get homeRefresh => 'Refresh';

  @override
  String get homeRestaurantsNearYouTitle => 'Restaurants near you';

  @override
  String get homeTopRestaurants => 'Top Restaurants';

  @override
  String get homeTryAgain => 'Try Again';

  @override
  String get homeUnavailable => 'Unavailable';

  @override
  String get navAccount => 'Account';

  @override
  String get navOffers => 'Offers';

  @override
  String get notificationsAllCaughtUp => 'You\'re all caught up! 🎉';

  @override
  String get notificationsClearAll => 'Clear All';

  @override
  String get notificationsCouldNotLoad => 'Could not load notifications';

  @override
  String get notificationsCouldNotLoadDot => 'Could not load notifications.';

  @override
  String get notificationsCouldNotLoadMore => 'Could not load more.';

  @override
  String get notificationsEmptySubtitle =>
      'No notifications at this time. Check back later for updates.';

  @override
  String get notificationsHeaderSubtitle =>
      'Stay updated with your orders & offers';

  @override
  String get notificationsLoginSubtitle =>
      'Please log in to receive updates on your orders and exclusive offers.';

  @override
  String get notificationsLoginTitle => 'Login to View Notifications';

  @override
  String get notificationsLoginToContinue => 'LOG IN TO CONTINUE';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get offersCheckBackSoon =>
      'Check back soon for new deals and coupons.';

  @override
  String get offersCheckConnection => 'Check your connection and try again.';

  @override
  String offersCodeCopied(String code) {
    return 'Code $code copied';
  }

  @override
  String get offersCopy => 'COPY';

  @override
  String get offersCouldNotLoad => 'Couldn\'t load offers';

  @override
  String get offersFirstOrderOnly => 'First order only';

  @override
  String offersMinOrder(String amount) {
    return 'Min order $amount';
  }

  @override
  String get offersNoneNow => 'There are no offers right now';

  @override
  String get offersOff => 'OFF';

  @override
  String get offersTitle => 'Offers';

  @override
  String get offersTryAgain => 'Try again';

  @override
  String offersUpToOff(String amount) {
    return 'Up to $amount off';
  }

  @override
  String offersValidTill(String date) {
    return 'Valid till $date';
  }

  @override
  String get searchAdd => 'Add';

  @override
  String searchAddedToCart(String name) {
    return 'Added \"$name\" to cart!';
  }

  @override
  String get searchBadgeDish => 'Dish';

  @override
  String get searchBadgeRestaurant => 'Restaurant';

  @override
  String get searchClearAll => 'Clear All';

  @override
  String searchDeliveryFee(String amount) {
    return '₹$amount Delivery';
  }

  @override
  String get searchFailed => 'Search failed.';

  @override
  String get searchFreeDelivery => 'Free Delivery';

  @override
  String get searchHintHome => 'Search \"Burger\", \"Pizza\", \"Fudron\"...';

  @override
  String get searchHintQuickDelivery =>
      'Search Quick Delivery deals, dishes...';

  @override
  String get searchNoResults => 'No results found';

  @override
  String searchNoResultsBody(String query) {
    return 'We couldn\'t find any matches for \"$query\". Try searching for another food item or restaurant.';
  }

  @override
  String get searchPopularKeywords => 'Popular Keywords';

  @override
  String get searchRecentSearches => 'Recent Searches';

  @override
  String get searchResults => 'Results';

  @override
  String searchShowingResults(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Showing $count results for ',
      one: 'Showing 1 result for ',
    );
    return '$_temp0';
  }

  @override
  String get searchTabDishes => 'Dishes';

  @override
  String get searchTabQuickDelivery => 'Quick Delivery';

  @override
  String get searchTabRestaurants => 'Restaurants';

  @override
  String get searchVeg => 'Veg';

  @override
  String get voiceListening => 'Listening...';

  @override
  String get voiceOrTapQuickQuery => 'Or tap a quick search query:';

  @override
  String get voiceProcessing => 'Processing...';

  @override
  String get voiceRecognized => 'Recognized!';

  @override
  String get voiceSaySomething =>
      'Say something like \"Burger\", \"Pizza\", or \"KFC\"';

  @override
  String get voiceUnavailable => 'Voice Search Unavailable';

  @override
  String get orderAddOns => 'Add-ons';

  @override
  String get orderAllConversationThreads => 'ALL CONVERSATION THREADS';

  @override
  String get orderBillDetailsCaps => 'BILL DETAILS';

  @override
  String get orderBillTotal => 'Bill Total';

  @override
  String orderByPartner(String name) {
    return 'by $name';
  }

  @override
  String get orderCall => 'Call';

  @override
  String get orderCancelledAutomatically =>
      'This order was cancelled automatically';

  @override
  String get orderCancelledByRestaurantFull =>
      'The restaurant cancelled this order';

  @override
  String get orderCancelledBySupportFull =>
      'Fudron support cancelled this order';

  @override
  String get orderCancelledByYouFull => 'You cancelled this order';

  @override
  String get orderCancelledTitle => 'Order cancelled';

  @override
  String get orderCardStatusAccepted => 'Order Accepted';

  @override
  String get orderCardStatusOnTheWay => 'On The Way';

  @override
  String get orderCardStatusPlaced => 'Order Placed';

  @override
  String get orderCardStatusPreparing => 'Preparing';

  @override
  String get orderCardStatusReadyForPickup => 'Ready for Pickup';

  @override
  String get orderCardStatusRiderAtRestaurant => 'Rider at Restaurant';

  @override
  String get orderChatWithDeliveryPartner => 'Chat with delivery partner';

  @override
  String get orderCouldNotCancel => 'Could not cancel this order.';

  @override
  String get orderCouldNotLoadMoreOrders => 'Could not load more orders.';

  @override
  String get orderCouldNotLoadOrders => 'Could not load your orders.';

  @override
  String get orderCouldNotSubmitRating => 'Could not submit your rating.';

  @override
  String get orderDeliveredLabel => 'Order delivered';

  @override
  String get orderDeliveryAddressTitle => 'Delivery Address';

  @override
  String get orderDeliveryDetails => 'Delivery Details';

  @override
  String get orderDiscountApplied => 'Discount Applied';

  @override
  String get orderFoodBeingPrepared => 'Your food is being prepared';

  @override
  String get orderFoodOrder => 'Food Order';

  @override
  String get orderHelpCaps => 'HELP';

  @override
  String get orderIdTitle => 'Order ID';

  @override
  String orderItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Items',
      one: '1 Item',
    );
    return '$_temp0';
  }

  @override
  String get orderItemsOrdered => 'Items Ordered';

  @override
  String orderLandmark(String landmark) {
    return 'Landmark: $landmark';
  }

  @override
  String orderNumberCaps(String number) {
    return 'ORDER #$number';
  }

  @override
  String orderNumberTitle(String number) {
    return 'Order #$number';
  }

  @override
  String orderPaidViaMethod(String method) {
    return 'Paid Via $method';
  }

  @override
  String get orderPaidViaOnline => 'Paid Via Online';

  @override
  String get orderPayCashOnDelivery => 'Cash on Delivery';

  @override
  String get orderPayOnDeliveryQr => 'Pay on delivery (QR)';

  @override
  String get orderPayUpiCard => 'UPI / Card';

  @override
  String get orderPaymentDetails => 'Payment Details';

  @override
  String get orderPaymentLabel => 'Payment';

  @override
  String get orderPaymentMethod => 'Method';

  @override
  String get orderPaymentStatus => 'Status';

  @override
  String get orderPaymentTime => 'Time';

  @override
  String get orderPlacedSuccessfully => 'Your order was placed successfully.';

  @override
  String get orderPlatformFeeWithGst => 'Platform fee with GST';

  @override
  String orderQty(int quantity) {
    return 'Qty: $quantity';
  }

  @override
  String get orderRatingNew => 'New';

  @override
  String get orderReasonLabel => 'Reason';

  @override
  String get orderReasonNotGiven => 'No reason was given.';

  @override
  String get orderReasonRestaurantNoResponse =>
      'The restaurant did not respond in time, so the order was cancelled.';

  @override
  String get orderReasonRestaurantUnable =>
      'The restaurant was unable to accept this order.';

  @override
  String get orderRefundAmount => 'Refund Amount';

  @override
  String orderRefundLineFailed(String amount) {
    return 'Refund of $amount failed. Please contact support from Need help.';
  }

  @override
  String orderRefundLinePending(String amount) {
    return 'Refund of $amount is in progress.';
  }

  @override
  String orderRefundLineProcessed(String amount) {
    return '$amount has been refunded to your original payment method.';
  }

  @override
  String orderRefundLineWillStart(String amount) {
    return 'Refund of $amount will be started to your original payment method.';
  }

  @override
  String get orderRefundStatus => 'Refund Status';

  @override
  String get orderRestaurantClosed => 'Closed';

  @override
  String get orderRestaurantLabel => 'Restaurant';

  @override
  String get orderRestaurantOpen => 'Open';

  @override
  String get orderRestaurantPackaging => 'Restaurant Packaging';

  @override
  String get orderSomethingElse => 'Order something else';

  @override
  String orderStatusWithValue(String status) {
    return 'Order status: $status';
  }

  @override
  String get orderSubAwaitingRestaurant => 'Waiting for restaurant to confirm.';

  @override
  String get orderSubCancelled => 'Your order has been cancelled.';

  @override
  String get orderSubDelivered => 'Your order was delivered successfully.';

  @override
  String get orderSubPreparing => 'The restaurant is preparing your food.';

  @override
  String get orderSubProcessing => 'We are processing your order.';

  @override
  String get orderSubRefundInitiated => 'Refund has been initiated.';

  @override
  String get orderSubRefundProcessed => 'Refund has been processed.';

  @override
  String get orderSubRiderOnTheWay => 'Rider is on the way to your location.';

  @override
  String get orderSupport => 'Support';

  @override
  String get orderSupportConversation => 'Support conversation';

  @override
  String get orderTotalLabel => 'Order total';

  @override
  String get orderTransactionId => 'Transaction ID';

  @override
  String get orderViewMenu => 'View menu';

  @override
  String get orderViewOrderDetails => 'View order details';

  @override
  String get orderWaitingForRestaurantConfirmation =>
      'Waiting for restaurant confirmation...';

  @override
  String get orderWasCancelled => 'This order was cancelled';

  @override
  String get orderYourOrderCaps => 'YOUR ORDER';

  @override
  String get paymentStatusFailed => 'Failed';

  @override
  String get paymentStatusPaid => 'Paid';

  @override
  String get paymentStatusPending => 'Pending';

  @override
  String get paymentStatusRefunded => 'Refunded';

  @override
  String get trackingAddress => 'Address';

  @override
  String get trackingCallRestaurant => 'Call restaurant';

  @override
  String get trackingCallDeliveryPartner => 'Call delivery partner';

  @override
  String get trackingCancelOrder => 'Cancel order';

  @override
  String get trackingCancelOrderQuestion => 'Cancel order?';

  @override
  String get trackingContact => 'Contact';

  @override
  String get trackingCouldNotLoadDetails => 'Could not load tracking details.';

  @override
  String get trackingCouldNotLoadOrder => 'Could not load your order.';

  @override
  String get trackingCouldNotOpenDialer => 'Could not open the dialer.';

  @override
  String trackingCouponCode(String code) {
    return 'Code $code';
  }

  @override
  String get trackingDeliveryDetails => 'Delivery details';

  @override
  String get trackingDeliveryOtp => 'DELIVERY OTP';

  @override
  String get trackingDeliveryPartnerFallback => 'Delivery partner';

  @override
  String get trackingDeliveryPartnerTitle => 'Delivery Partner';

  @override
  String get trackingExpandMap => 'Expand Map';

  @override
  String get trackingKeepOrder => 'Keep order';

  @override
  String get trackingLiveTrackingActive => 'Live tracking active';

  @override
  String get trackingLocatingRider => 'Locating your rider';

  @override
  String get trackingOnTheWayToAddress => 'On the way to your delivery address';

  @override
  String get trackingOrderCancelled => 'Order cancelled.';

  @override
  String get trackingOrderDeliveredEnjoy =>
      '🎉 Order Delivered! Enjoy your meal.';

  @override
  String get trackingOrderStatus => 'Order status';

  @override
  String get trackingOrderSummary => 'Order summary';

  @override
  String trackingPaidVia(String method) {
    return 'Paid via $method';
  }

  @override
  String trackingRatingsCount(int count) {
    return '$count ratings';
  }

  @override
  String get trackingReasonOptional => 'Reason (optional)';

  @override
  String get trackingRecenterOnRoute => 'Recenter on route';

  @override
  String get trackingSafetyNote =>
      'Your order is protected with Fudron delivery safety.';

  @override
  String get trackingShareMyOrder => 'My Fudron order';

  @override
  String trackingShareMyOrderFrom(String restaurant) {
    return 'My Fudron order from $restaurant';
  }

  @override
  String trackingShareOrderId(String id) {
    return 'Order $id';
  }

  @override
  String get trackingShareOtpWithPartner =>
      'Share this code with your delivery partner';

  @override
  String trackingShareStatus(String status) {
    return 'Status: $status';
  }

  @override
  String get trackingTotalPaid => 'Total paid';

  @override
  String get trackingTrackingDeliveryPartner => 'Tracking Delivery Partner';

  @override
  String get trackingWaitingForDeliveryPartner =>
      'Waiting for delivery partner';

  @override
  String get trackingYourAddress => 'Your address';

  @override
  String get trackingYourOrder => 'Your order';

  @override
  String get trackingZoomIn => 'Zoom in';

  @override
  String get trackingZoomOut => 'Zoom out';

  @override
  String get foodInvalidLink => 'Invalid product link.';

  @override
  String get foodUnableToLoad => 'Unable to load product. Link may be expired.';

  @override
  String get foodDishUnavailable => 'This dish is currently unavailable.';

  @override
  String get foodProductNotFound => 'Product Not Found';

  @override
  String get restaurantGoToHome => 'GO TO HOME';

  @override
  String get restaurantInvalidLink => 'Invalid restaurant link.';

  @override
  String get restaurantUnableToLoad =>
      'Unable to load restaurant. Link may be expired.';

  @override
  String get restaurantUnavailable =>
      'This restaurant is currently unavailable.';

  @override
  String get restaurantNotFound => 'Restaurant Not Found';

  @override
  String foodKcal(int count) {
    return '$count Kcal';
  }

  @override
  String get foodServingSize => 'Serving Size';

  @override
  String get foodCustomizeYourOrder => 'Customize your order';

  @override
  String get foodBestseller => 'Bestseller';

  @override
  String get foodSpicy => 'Spicy';

  @override
  String foodPercentDiscount(int percent) {
    return '$percent% Discount';
  }

  @override
  String foodPercentOff(int percent) {
    return '$percent% OFF';
  }

  @override
  String get foodQuantity => 'Quantity';

  @override
  String foodPriceEach(String price) {
    return '$price each';
  }

  @override
  String get foodCookingInstructions => 'Cooking instructions';

  @override
  String get foodCookingInstructionsSubtitle =>
      'Allergies or preferences for the restaurant';

  @override
  String get foodCookingInstructionsHint => 'e.g. Less spicy, no onions';

  @override
  String get foodChooseASize => 'Choose a size';

  @override
  String get foodAddExtrasLower => 'Add extras';

  @override
  String foodAddItemAmount(String amount) {
    return 'Add item • $amount';
  }

  @override
  String get foodRequiredLabel => 'Required';

  @override
  String get store99PopularCuisines => 'Popular Cuisines';

  @override
  String get store99QuickDelivery => 'Quick Delivery';

  @override
  String get store99TrendingDishesNearYou => 'Trending dishes near you';

  @override
  String get store99BigSavingsTopBrands => 'Big Savings with Top Brands';

  @override
  String get store99ExploreMeals => 'Explore ₹99 Meals';

  @override
  String get store99QuickDeliveryCaps => 'QUICK DELIVERY';

  @override
  String get store99MealsAt99 => 'Meals at ₹99';

  @override
  String get store99HeroSubtitle => 'Delicious picks, delivered fast';

  @override
  String get store99SearchHint => 'Search for \'quick delivery\' meals...';

  @override
  String get store99AllCuisines => 'All Cuisines';

  @override
  String get store99AllBrands => 'All Brands';

  @override
  String get store99NoDeals => 'No Quick Delivery deals available right now.';

  @override
  String get store99CheckBackSoon =>
      'Check back soon for delicious meals at ₹99 or less.';

  @override
  String get store99RestaurantFallback => 'Restaurant';

  @override
  String get restaurantFailedToLoadMenu => 'Failed to load menu';

  @override
  String get restaurantFailedToLoadRestaurantMenu =>
      'Failed to load restaurant menu.';

  @override
  String get store99FailedToLoad =>
      'Failed to load 99 Store products. Please try again.';

  @override
  String get store99FailedToFilter => 'Failed to filter by cuisine.';

  @override
  String get payLaterCouldNotLoad => 'Could not load Pay Later details.';

  @override
  String get walletFailedToLoad =>
      'Failed to load wallet information. Please check your connection.';

  @override
  String get walletEnterAmountBetween =>
      'Enter an amount between ₹10 and ₹50,000.';

  @override
  String get payLaterDueCleared => 'Pay Later due cleared from your wallet.';

  @override
  String get payLaterCouldNotStartRepayment => 'Could not start repayment.';

  @override
  String get payLaterNotEligibleYet => 'Not eligible yet';

  @override
  String get payLaterNotEligibleBody =>
      'Pay Later unlocks automatically once you have 3 delivered orders with a clean payment history.';

  @override
  String get payLaterAmountDue => 'Amount due';

  @override
  String get payLaterCreditLimit => 'Credit limit';

  @override
  String get payLaterAvailableLabel => 'Available';

  @override
  String get payLaterDueMustBeCleared =>
      'Your due must be cleared before placing any new order.';

  @override
  String get payLaterPayFromWallet => 'Pay from Fudron Wallet';

  @override
  String get payLaterPayOnline => 'Pay Online (UPI / Card)';

  @override
  String get payLaterNoOutstandingDue =>
      'You have no outstanding due. Choose Pay Later at checkout to order on credit, up to your limit.';

  @override
  String get walletRefresh => 'Refresh Wallet';

  @override
  String get walletTransactionHistory => 'Transaction History';

  @override
  String walletItemsCount(int count) {
    return '$count Items';
  }

  @override
  String get walletTotalCashbackEarned => 'Total cashback earned';

  @override
  String get walletTotalRefunded => 'Total refunded';

  @override
  String get walletAvailableBalance => 'Available Balance';

  @override
  String walletIncludesCashback(String amount) {
    return 'Includes $amount referral earnings';
  }

  @override
  String get walletAddMoneyToWalletCaps => 'ADD MONEY TO WALLET';

  @override
  String get walletBenefitInstantRefunds => 'Instant Refunds';

  @override
  String get walletBenefitInstantRefundsDesc => 'Direct to wallet';

  @override
  String get walletBenefitOneClickPay => '1-Click Pay';

  @override
  String get walletBenefitOneClickPayDesc => 'Zero payment failures';

  @override
  String get walletBenefitSafe => '100% Safe';

  @override
  String get walletBenefitSafeDesc => 'Razorpay protected';

  @override
  String get walletBenefitNoExpiry => 'No Expiry';

  @override
  String get walletBenefitNoExpiryDesc => 'Cashback rewards';

  @override
  String get walletWhyUse => 'Why use Fudron Wallet?';

  @override
  String get walletFilterAllHistory => 'All History';

  @override
  String get walletFilterCreditsCashback => 'Credits & Cashback';

  @override
  String get walletFilterRefundHistory => 'Refund History';

  @override
  String get walletRecent => 'Recent';

  @override
  String get walletNoTransactions => 'No transactions found';

  @override
  String get walletNoCredits => 'No credits or cashback transactions yet';

  @override
  String get walletNoRefunds => 'No refund history found';

  @override
  String get walletEmptySubtitle =>
      'Your future transactions, cashback rewards & order refunds will appear here.';

  @override
  String get walletUnableToLoad => 'Unable to Load Wallet';

  @override
  String get walletRetryCaps => 'RETRY';

  @override
  String get walletAddMoneyTitle => 'Add Money to Fudron Wallet';

  @override
  String get walletTopUpSubtitle =>
      'Top up instantly using UPI, Cards, or NetBanking';

  @override
  String get walletEnterAmount => 'Enter Amount';

  @override
  String walletAmountRange(String min, String max) {
    return 'Between $min and $max';
  }

  @override
  String get walletRecommendedAmounts => 'Recommended Amounts';

  @override
  String walletProceedToPay(String amount) {
    return 'PROCEED TO PAY $amount';
  }

  @override
  String get walletStatusCompleted => 'COMPLETED';

  @override
  String get walletStatusSuccess => 'SUCCESS';

  @override
  String get walletStatusPending => 'PENDING';

  @override
  String get walletStatusProcessing => 'PROCESSING';

  @override
  String get walletStatusProcessed => 'PROCESSED';

  @override
  String get walletStatusFailed => 'FAILED';

  @override
  String get walletStatusCancelled => 'CANCELLED';

  @override
  String get walletStatusRefunded => 'REFUNDED';

  @override
  String referralEarnedAmount(String amount) {
    return 'Earned $amount';
  }

  @override
  String get referralStatusCredited => 'Credited';

  @override
  String get referralStatusRejected => 'Rejected';

  @override
  String get referralStatusWaiting => 'Waiting for order';

  @override
  String get referralTitle => 'Refer & earn';

  @override
  String referralInviteHeadline(String amount) {
    return 'Invite a friend, earn $amount';
  }

  @override
  String referralEarnWhenFriendOrders(String amount) {
    return 'Earn $amount when your friend completes their first order!';
  }

  @override
  String referralTotalEarned(String amount) {
    return 'Earned: $amount';
  }

  @override
  String referralCount(int count) {
    return '$count referrals';
  }

  @override
  String get referralPrinterLabel => 'fudron\nrewards';

  @override
  String get referralTapToCreate => 'TAP TO CREATE';

  @override
  String get referralInvitedFriends => 'Invited Friends';

  @override
  String referralError(String error) {
    return 'Error: $error';
  }

  @override
  String referralShareWithLink(String reward, String link) {
    return 'Join me on Fudron and get $reward off on your first order! $link';
  }

  @override
  String referralShareWithCode(String code) {
    return 'Join Fudron as a user. Use my referral code: $code';
  }

  @override
  String referralEarnOnEvery(String amount) {
    return 'Earn $amount on every referral';
  }

  @override
  String get referralEarnCreditsSubtitle =>
      'Earn credits when your friend completes their first order!';

  @override
  String referralCodeCopied(String code) {
    return 'Code $code copied!';
  }

  @override
  String referralCopyCode(String code) {
    return 'Copy code: $code';
  }

  @override
  String referralYouAndFriendEarn(String amount, String friendAmount) {
    return 'You earn $amount & your friend gets\n$friendAmount on successful referral';
  }

  @override
  String get referralTicketLabel => 'TICKET';

  @override
  String get referralYouAndFriendGet => 'YOU & YOUR FRIEND GET';

  @override
  String get referralOnFirstOrder => 'On 1st successful order';

  @override
  String get referralCodeLabel => 'REFERRAL CODE';

  @override
  String get referralShareYourTicket => 'SHARE YOUR TICKET';

  @override
  String supportCalling(String phone) {
    return 'Calling $phone...';
  }

  @override
  String supportOpeningMail(String email) {
    return 'Opening mail to $email...';
  }

  @override
  String get supportClose => 'Close';

  @override
  String get supportPhone => 'Phone';

  @override
  String get supportEmail => 'Email';

  @override
  String get supportThankYou => 'Thank you for choosing Fudron!';

  @override
  String get editProfilePhotoSelected =>
      'Profile photo selected! Tap \"Save Changes\" to apply.';

  @override
  String editProfileCameraError(String error) {
    return 'Could not access camera/gallery: $error';
  }

  @override
  String get editProfileChangePhotoTitle => 'Change Profile Photo 📷';

  @override
  String get editProfileTakePhoto => 'Take a Photo';

  @override
  String get editProfileTakePhotoSubtitle => 'Use camera to capture photo';

  @override
  String get editProfileChooseGallery => 'Choose from Gallery';

  @override
  String get editProfileChooseGallerySubtitle =>
      'Select photo from your gallery';

  @override
  String get editProfileEditNameTitle => 'Edit Full Name ✏️';

  @override
  String get editProfileFullName => 'Full Name';

  @override
  String get editProfileNameHint => 'Enter your full name';

  @override
  String get editProfileUpdateName => 'Update Name';

  @override
  String get editProfileEditEmailTitle => 'Edit Email Address ✉️';

  @override
  String get editProfileEmailAddress => 'Email Address';

  @override
  String get editProfileUpdateEmail => 'Update Email';

  @override
  String get editProfileEditPhoneTitle => 'Edit Phone Number 📞';

  @override
  String get editProfileMobileNumber => 'Mobile Number';

  @override
  String get editProfilePhoneHint => '10-digit mobile number';

  @override
  String get editProfileUpdatePhone => 'Update Phone';

  @override
  String editProfileUploadPhotoError(String error) {
    return 'Could not upload your photo: $error';
  }

  @override
  String get editProfileSaveError =>
      'Could not save your profile. Please try again.';

  @override
  String get editProfileSaveSuccess =>
      'Profile information updated successfully! 🎉';

  @override
  String get editProfileNotAdded => 'Not added';

  @override
  String get editProfileSubtitle => 'Update your profile information';

  @override
  String get editProfileChangePhoto => 'Change Profile Photo';

  @override
  String get editProfilePhotoFormats => 'JPG, PNG or WEBP. Max size 2MB';

  @override
  String get editProfilePersonalInfo => 'Personal Information';

  @override
  String get editProfileDateOfBirth => 'Date of Birth';

  @override
  String get editProfileAddress => 'Address';

  @override
  String get editProfileHomeAddress => 'Home Address';

  @override
  String get editProfileAddWorkAddress => 'Add Work Address (Optional)';

  @override
  String get editProfileAddWorkAddressSubtitle =>
      'Add your work address for better delivery';

  @override
  String get editProfileSaveChanges => 'Save Changes';

  @override
  String get editProfileVerified => 'Verified';

  @override
  String helpDialerError(String phone) {
    return 'Could not launch dialer for $phone';
  }

  @override
  String helpEmailClientError(String email) {
    return 'Could not open email client for $email';
  }

  @override
  String get helpGotIt => 'Got It';

  @override
  String get helpQuickHelp => 'Quick Help';

  @override
  String get helpContactUs => 'Contact Us';

  @override
  String get helpAlwaysHere => 'We\'re always here to help you.';

  @override
  String get helpHeroLine1 => 'We\'re here to';

  @override
  String get helpHeroLine2 => 'help you!';

  @override
  String get helpHeroSubtitle =>
      'Facing an issue? Our support team is ready to assist you.';

  @override
  String get helpFaqsTitle => 'FAQs';

  @override
  String get helpFaqsSubtitle => 'Find answers to common questions';

  @override
  String get helpOrderIssuesTitle => 'Order Issues';

  @override
  String get helpOrderIssuesSubtitle => 'Help with your orders and tracking';

  @override
  String get helpRefundTitle => 'Refund & Payments';

  @override
  String get helpRefundSubtitle => 'Queries about refunds and payments';

  @override
  String get helpReportTitle => 'Report a Problem';

  @override
  String get helpReportSubtitle => 'Let us know if something went wrong';

  @override
  String get helpCallUs => 'Call Us';

  @override
  String get helpCallUsSubtitle => 'Speak with our support team';

  @override
  String get helpEmailUs => 'Email Us';

  @override
  String get helpEmailUsSubtitle => 'We reply as soon as possible';

  @override
  String get helpLiveChat => 'Live Chat';

  @override
  String get helpLiveChatSubtitle => 'Chat with our support team';

  @override
  String get helpLiveChatHours => 'Available 9AM - 9PM';

  @override
  String privacyCopyright(String year) {
    return '© $year Fudron. All rights reserved.';
  }

  @override
  String get privacyFooter => 'Your privacy is our priority.';

  @override
  String get privacyHeroLine1 => 'Your Privacy\n';

  @override
  String get privacyHeroLine2 => 'Matters';

  @override
  String get privacyHeroSubtitle =>
      'At Fudron, we are committed to protecting your personal information and ensuring a safe and secure experience.';

  @override
  String get termsTitle => 'Terms and Conditions';

  @override
  String get termsFooterAgree =>
      'By using Fudron, you agree to these Terms and Conditions.';

  @override
  String get termsHeroLine1 => 'Terms &\n';

  @override
  String get termsHeroLine2 => 'Conditions';

  @override
  String get termsHeroIntroPrefix =>
      'Please read these terms carefully before using the ';

  @override
  String get termsHeroIntroSuffix => ' app.';

  @override
  String get termsNeedHelp => 'Need Help?';

  @override
  String get termsNeedHelpSubtitle =>
      'If you have any questions, feel free to contact us.';

  @override
  String get orderDeliveredByPrefix => 'Delivered by ';

  @override
  String get orderDeliveredContactPartner => 'Contact Delivery Partner';

  @override
  String get orderDeliveredEarnRewards => 'Earn Rewards';

  @override
  String orderDeliveredEarnUpTo(String amount) {
    return 'Earn Up to $amount';
  }

  @override
  String get orderDeliveredFudronSafety => 'Fudron delivery safety.';

  @override
  String get orderDeliveredHowWasDelivery =>
      'How was your delivery experience?';

  @override
  String get orderDeliveredHowWasFood => 'How was the food?';

  @override
  String orderDeliveredItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Items',
      one: '1 Item',
    );
    return '$_temp0';
  }

  @override
  String get orderDeliveredNotDelivered => 'Order not delivered?';

  @override
  String get orderDeliveredOrderSummary => 'ORDER SUMMARY';

  @override
  String get orderDeliveredProtectedWith => 'Your order is protected with\n';

  @override
  String get orderDeliveredRateBoth =>
      'Please rate both the food and the delivery.';

  @override
  String get orderDeliveredRateFood => 'Please rate your food.';

  @override
  String get orderDeliveredReferFriends => 'Refer Friends &';

  @override
  String get orderDeliveredReferNow => 'Refer Now';

  @override
  String get orderDeliveredSubmitRating => 'Submit rating';

  @override
  String get orderDeliveredThanksForRating => 'Thank you for your rating!';

  @override
  String orderDeliveredTo(String name) {
    return 'Delivered to $name';
  }

  @override
  String get orderDetailsCancelCaps => 'CANCEL';

  @override
  String get orderDetailsCancelConfirm =>
      'Are you sure you want to cancel this order?';

  @override
  String get orderDetailsCancelOrderCaps => 'CANCEL ORDER';

  @override
  String get orderDetailsCancelReasonLabel =>
      'Reason for cancellation (optional)';

  @override
  String get orderDetailsCancelTitle => 'Cancel Order';

  @override
  String get orderDetailsCancelledSuccess => 'Order cancelled successfully.';

  @override
  String get orderDetailsCouldNotLoad => 'Could not load order details.';

  @override
  String get orderDetailsKeepOrder => 'NO, KEEP ORDER';

  @override
  String get orderDetailsTrackLive => 'TRACK LIVE';

  @override
  String get ordersListContactSupport => 'Contact Support';

  @override
  String get ordersListFilterTitle => 'Filter Orders 🔍';

  @override
  String get ordersListNeedHelpSubtitle =>
      'For any issue with your order, contact our support team.';

  @override
  String get ordersListNoActive => 'No Active Orders';

  @override
  String get ordersListNoActiveSubtitle =>
      'Your active food orders will appear here.';

  @override
  String get ordersListNoPast => 'No Past Orders';

  @override
  String get ordersListNoPastSubtitle =>
      'You have no past completed or cancelled orders.';

  @override
  String get ordersListRateCta => 'Rate your food & delivery experience';

  @override
  String get ordersListThanksForRating => 'Thanks for rating your order!';

  @override
  String get rateOrderDeliveryCommentHint =>
      'Add a comment about the delivery (optional)';

  @override
  String get rateOrderFoodCommentHint =>
      'Add a comment about the food (optional)';

  @override
  String get rateOrderFoodRating => 'Food Rating';

  @override
  String get rateOrderItemCommentHint => 'Comment on this item (optional)';

  @override
  String get rateOrderPartnerRating => 'Delivery Partner Rating';

  @override
  String get rateOrderRateBoth =>
      'Please rate both the food and the delivery partner.';

  @override
  String get rateOrderRateItems => 'Rate Items';

  @override
  String get rateOrderSubmit => 'Submit Rating';

  @override
  String get rateOrderTitle => 'Rate Your Order';

  @override
  String get reviewsTitle => 'Ratings & Reviews';

  @override
  String get reviewsNoRatingsYet => 'No ratings yet';

  @override
  String reviewsRatingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ratings',
      one: '$count rating',
    );
    return '$_temp0';
  }

  @override
  String get reviewsYourReviews => 'Your reviews';

  @override
  String get reviewsNoneYet =>
      'You have not reviewed this restaurant yet. Rate it after your next order.';

  @override
  String get restaurantMenuUnavailable => 'Restaurant unavailable';

  @override
  String get restaurantMenuLocation => 'Restaurant location';

  @override
  String get restaurantMenuNew => 'New';

  @override
  String get restaurantMenuFeatured => 'Featured';

  @override
  String get restaurantMenuClosedBrowseNote =>
      'You can browse the menu; ordering opens when it reopens.';

  @override
  String restaurantMenuSearchHint(String name) {
    return 'Search for dishes in $name';
  }

  @override
  String get restaurantMenuVeg => 'Veg';

  @override
  String get restaurantMenuNonVeg => 'Non-Veg';

  @override
  String get restaurantMenuNoDishesMatch => 'No dishes match your filters.';

  @override
  String restaurantMenuItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '$count items',
    );
    return '$_temp0';
  }

  @override
  String get restaurantMenuButton => 'MENU';

  @override
  String get restaurantMenuCategories => 'Menu Categories';

  @override
  String get profileScreenThemeLight => 'Light';

  @override
  String get profileScreenThemeDark => 'Dark';

  @override
  String get profileScreenThemeSystem => 'System';

  @override
  String get profileScreenUserFallback => 'User';

  @override
  String profileScreenShareInviteText(String appName, String url) {
    return 'Check out $appName app for delicious food delivery: $url';
  }

  @override
  String get profileScreenInviteCopied =>
      'App invite link copied to clipboard! 🚀';

  @override
  String get profileScreenDeleteAccountFailed =>
      'Could not delete account. Please try again.';

  @override
  String get profileScreenSavedAddressesTitle => 'Saved Addresses 📍';

  @override
  String get profileScreenNoSavedAddresses => 'No saved addresses yet';

  @override
  String get profileScreenDefaultBadge => 'DEFAULT';

  @override
  String get profileScreenAddNewAddress => 'Add New Address';

  @override
  String get profileScreenDeleteAddressFailed =>
      'Could not delete this address. Please try again.';

  @override
  String get profileScreenAvailableCoupons => 'Available Coupons 🏷️';

  @override
  String profileScreenCouponCopied(String code) {
    return 'Coupon code $code copied!';
  }

  @override
  String get profileScreenSelectThemeAppearance => 'Select Theme Appearance 🎨';

  @override
  String get profileScreenLightMode => 'Light Mode';

  @override
  String get profileScreenDarkMode => 'Dark Mode';

  @override
  String get profileScreenSystemDefault => 'System Default';

  @override
  String get profileScreenAppThemeTitle => 'App Theme 🎨';

  @override
  String get reviewsLoadMore => 'Load more reviews';

  @override
  String get reviewsEmpty => 'No reviews yet';

  @override
  String get reviewsEmptyHint =>
      'Reviews from customers who ordered here will show up here.';

  @override
  String get reviewsLoadError => 'Could not load reviews';

  @override
  String get reviewsLoadErrorHint => 'Check your connection and try again.';

  @override
  String get chatOrderTitle => 'Order chat';

  @override
  String get chatWithRestaurant => 'Chat with restaurant';

  @override
  String chatWithName(String name) {
    return 'Chat with $name';
  }

  @override
  String get chatEmptyBodyRestaurant =>
      'Messages you send here go only to the restaurant for this order.';

  @override
  String get chatEmptyBodyPartner =>
      'Messages you send here go only to your delivery partner for this order.';

  @override
  String chatOrderSubtitle(String number) {
    return 'Order #$number · Restaurant & delivery partner';
  }

  @override
  String chatOrderSubtitleRestaurant(String number) {
    return 'Order #$number · Restaurant';
  }

  @override
  String chatOrderSubtitlePartner(String number) {
    return 'Order #$number · Delivery partner';
  }

  @override
  String get chatConnecting => 'Connecting…';

  @override
  String get chatOnline => 'Live';

  @override
  String get chatReconnecting => 'Offline · reconnecting…';

  @override
  String get chatEmptyTitle => 'Say hi 👋';

  @override
  String get chatEmptyBody =>
      'Messages you send here reach the restaurant and your delivery partner for this order.';

  @override
  String get chatClosedNote => 'Chat closed · this order is no longer active';

  @override
  String get chatNotSentRetry => 'Not sent · Tap to retry';

  @override
  String get chatSending => 'Sending…';

  @override
  String get chatSenderRestaurant => 'Restaurant';

  @override
  String get chatSenderDriver => 'Delivery partner';

  @override
  String get chatNoAccess => 'You don\'t have access to this chat.';

  @override
  String get chatLoadFailed => 'Couldn\'t load messages';

  @override
  String get chatToday => 'Today';

  @override
  String get chatYesterday => 'Yesterday';

  @override
  String get chatSend => 'Send';

  @override
  String get chatOpen => 'Chat';

  @override
  String chatUnreadBadge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread messages',
      one: '1 unread message',
    );
    return '$_temp0';
  }

  @override
  String chatMessagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages',
      one: '1 message',
    );
    return '$_temp0';
  }

  @override
  String get chatHistoryHint => 'Messages are kept for 7 days';

  @override
  String get chatTypeMessage => 'Type a message';

  @override
  String get chatCompletedReadOnly =>
      'Order completed — messages are read-only';

  @override
  String get cmsNoContent => 'No content available at the moment.';

  @override
  String referralCodeShort(String code) {
    return 'Code: $code';
  }

  @override
  String referralShareEarnAmount(String amount) {
    return 'Share & earn $amount';
  }

  @override
  String get referralShareEarn => 'Share & earn rewards';

  @override
  String get referralInviteHeadlineNoAmount => 'Invite a friend, earn rewards';

  @override
  String get referralYouGet => 'YOU GET';

  @override
  String referralFriendGets(String amount) {
    return 'Your friend gets $amount on 1st order';
  }
}
