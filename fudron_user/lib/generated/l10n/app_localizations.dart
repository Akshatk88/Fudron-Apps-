import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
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
    Locale('en'),
    Locale('hi'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Fudron'**
  String get appName;

  /// No description provided for @exitMessage.
  ///
  /// In en, this message translates to:
  /// **'Hello {user}'**
  String exitMessage(Object user);

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @cart.
  ///
  /// In en, this message translates to:
  /// **'Cart'**
  String get cart;

  /// No description provided for @orders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get orders;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'ADD'**
  String get add;

  /// No description provided for @addToCart.
  ///
  /// In en, this message translates to:
  /// **'Add to Cart'**
  String get addToCart;

  /// No description provided for @addItems.
  ///
  /// In en, this message translates to:
  /// **'Add Items'**
  String get addItems;

  /// No description provided for @viewCart.
  ///
  /// In en, this message translates to:
  /// **'View Cart'**
  String get viewCart;

  /// No description provided for @checkout.
  ///
  /// In en, this message translates to:
  /// **'Checkout'**
  String get checkout;

  /// No description provided for @placeOrder.
  ///
  /// In en, this message translates to:
  /// **'Place Order'**
  String get placeOrder;

  /// No description provided for @proceedToPayment.
  ///
  /// In en, this message translates to:
  /// **'Proceed to Payment'**
  String get proceedToPayment;

  /// No description provided for @totalPaid.
  ///
  /// In en, this message translates to:
  /// **'Total Paid'**
  String get totalPaid;

  /// No description provided for @billDetails.
  ///
  /// In en, this message translates to:
  /// **'Bill Details'**
  String get billDetails;

  /// No description provided for @itemTotal.
  ///
  /// In en, this message translates to:
  /// **'Item Total'**
  String get itemTotal;

  /// No description provided for @deliveryFee.
  ///
  /// In en, this message translates to:
  /// **'Delivery Fee'**
  String get deliveryFee;

  /// No description provided for @platformFee.
  ///
  /// In en, this message translates to:
  /// **'Platform Fee'**
  String get platformFee;

  /// No description provided for @taxesAndCharges.
  ///
  /// In en, this message translates to:
  /// **'GST / Taxes'**
  String get taxesAndCharges;

  /// No description provided for @discount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get discount;

  /// No description provided for @couponDiscount.
  ///
  /// In en, this message translates to:
  /// **'Coupon Discount'**
  String get couponDiscount;

  /// No description provided for @walletDiscount.
  ///
  /// In en, this message translates to:
  /// **'Wallet Discount'**
  String get walletDiscount;

  /// No description provided for @packingCharges.
  ///
  /// In en, this message translates to:
  /// **'Packing Charges'**
  String get packingCharges;

  /// No description provided for @tip.
  ///
  /// In en, this message translates to:
  /// **'Tip'**
  String get tip;

  /// No description provided for @ratings.
  ///
  /// In en, this message translates to:
  /// **'Ratings'**
  String get ratings;

  /// No description provided for @prepTime.
  ///
  /// In en, this message translates to:
  /// **'Prep Time'**
  String get prepTime;

  /// No description provided for @calories.
  ///
  /// In en, this message translates to:
  /// **'Calories'**
  String get calories;

  /// No description provided for @orderPlaced.
  ///
  /// In en, this message translates to:
  /// **'Order placed!'**
  String get orderPlaced;

  /// No description provided for @orderConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Order confirmed!'**
  String get orderConfirmed;

  /// No description provided for @trackOrder.
  ///
  /// In en, this message translates to:
  /// **'Track Order'**
  String get trackOrder;

  /// No description provided for @continueShopping.
  ///
  /// In en, this message translates to:
  /// **'Continue Shopping'**
  String get continueShopping;

  /// No description provided for @reorderItems.
  ///
  /// In en, this message translates to:
  /// **'Reorder these items'**
  String get reorderItems;

  /// No description provided for @deliveryAddress.
  ///
  /// In en, this message translates to:
  /// **'Delivering to'**
  String get deliveryAddress;

  /// No description provided for @cookingRequests.
  ///
  /// In en, this message translates to:
  /// **'Cooking requests'**
  String get cookingRequests;

  /// No description provided for @replaceCart.
  ///
  /// In en, this message translates to:
  /// **'Replace Cart?'**
  String get replaceCart;

  /// No description provided for @store99.
  ///
  /// In en, this message translates to:
  /// **'99 Store'**
  String get store99;

  /// No description provided for @loginTitleNewUser.
  ///
  /// In en, this message translates to:
  /// **'Complete your Profile'**
  String get loginTitleNewUser;

  /// No description provided for @loginTitleExisting.
  ///
  /// In en, this message translates to:
  /// **'Enter your phone number'**
  String get loginTitleExisting;

  /// No description provided for @loginSubtitleNewUser.
  ///
  /// In en, this message translates to:
  /// **'Enter your name to register your account with +91 {phone}'**
  String loginSubtitleNewUser(Object phone);

  /// No description provided for @loginSubtitleExisting.
  ///
  /// In en, this message translates to:
  /// **'We will send a 4-digit verification code to verify your phone number.'**
  String get loginSubtitleExisting;

  /// No description provided for @fullNameHint.
  ///
  /// In en, this message translates to:
  /// **'Full Name (Required)'**
  String get fullNameHint;

  /// No description provided for @emailHintOptional.
  ///
  /// In en, this message translates to:
  /// **'Email Address (Optional)'**
  String get emailHintOptional;

  /// No description provided for @alreadyRegistered.
  ///
  /// In en, this message translates to:
  /// **'Already registered? '**
  String get alreadyRegistered;

  /// No description provided for @newToFudron.
  ///
  /// In en, this message translates to:
  /// **'New to Fudron? '**
  String get newToFudron;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signIn;

  /// No description provided for @createAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get createAccount;

  /// No description provided for @continueAndSendOtp.
  ///
  /// In en, this message translates to:
  /// **'Continue & Send OTP'**
  String get continueAndSendOtp;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @agreeToTermsPrefix.
  ///
  /// In en, this message translates to:
  /// **'By continuing, you agree to our '**
  String get agreeToTermsPrefix;

  /// No description provided for @termsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get termsOfService;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @orDivider.
  ///
  /// In en, this message translates to:
  /// **'OR'**
  String get orDivider;

  /// No description provided for @continueAsGuest.
  ///
  /// In en, this message translates to:
  /// **'Continue as Guest'**
  String get continueAsGuest;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @hindi.
  ///
  /// In en, this message translates to:
  /// **'Hindi'**
  String get hindi;

  /// No description provided for @restaurantsNearYou.
  ///
  /// In en, this message translates to:
  /// **'RESTAURANTS NEAR YOU'**
  String get restaurantsNearYou;

  /// No description provided for @popularBrands.
  ///
  /// In en, this message translates to:
  /// **'POPULAR BRANDS'**
  String get popularBrands;

  /// No description provided for @restaurantsDeliveringToYou.
  ///
  /// In en, this message translates to:
  /// **'{count} RESTAURANTS DELIVERING TO YOU'**
  String restaurantsDeliveringToYou(Object count);

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search for \'Pizza\', \'Burger\', \'Fries\'...'**
  String get searchHint;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View All'**
  String get viewAll;

  /// No description provided for @pillTrending.
  ///
  /// In en, this message translates to:
  /// **'Trending'**
  String get pillTrending;

  /// No description provided for @pillNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get pillNow;

  /// No description provided for @pillStore.
  ///
  /// In en, this message translates to:
  /// **'Store'**
  String get pillStore;

  /// No description provided for @pillBuy1Get1.
  ///
  /// In en, this message translates to:
  /// **'Buy 1 Get 1'**
  String get pillBuy1Get1;

  /// No description provided for @pillFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get pillFree;

  /// No description provided for @pillFreeCaps.
  ///
  /// In en, this message translates to:
  /// **'FREE'**
  String get pillFreeCaps;

  /// No description provided for @pillDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get pillDelivery;

  /// No description provided for @pillPureVeg.
  ///
  /// In en, this message translates to:
  /// **'Pure Veg'**
  String get pillPureVeg;

  /// No description provided for @pillNearYou.
  ///
  /// In en, this message translates to:
  /// **'Near You'**
  String get pillNearYou;

  /// No description provided for @myCart.
  ///
  /// In en, this message translates to:
  /// **'My Cart'**
  String get myCart;

  /// No description provided for @savedAddresses.
  ///
  /// In en, this message translates to:
  /// **'Saved Addresses'**
  String get savedAddresses;

  /// No description provided for @wallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get wallet;

  /// No description provided for @coupons.
  ///
  /// In en, this message translates to:
  /// **'Coupons'**
  String get coupons;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @myOrders.
  ///
  /// In en, this message translates to:
  /// **'My Orders'**
  String get myOrders;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @selectPaymentMethod.
  ///
  /// In en, this message translates to:
  /// **'Select Payment Method'**
  String get selectPaymentMethod;

  /// No description provided for @totalPayableAmount.
  ///
  /// In en, this message translates to:
  /// **'Total Payable Amount: {amount}'**
  String totalPayableAmount(Object amount);

  /// No description provided for @onlinePayment.
  ///
  /// In en, this message translates to:
  /// **'Online Payment (UPI, Cards, NetBanking)'**
  String get onlinePayment;

  /// No description provided for @cashOnDelivery.
  ///
  /// In en, this message translates to:
  /// **'Cash on Delivery (COD)'**
  String get cashOnDelivery;

  /// No description provided for @fudronWallet.
  ///
  /// In en, this message translates to:
  /// **'Fudron Wallet'**
  String get fudronWallet;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @activeOrders.
  ///
  /// In en, this message translates to:
  /// **'Active Orders'**
  String get activeOrders;

  /// No description provided for @pastOrders.
  ///
  /// In en, this message translates to:
  /// **'Past Orders'**
  String get pastOrders;

  /// No description provided for @profileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage your account, orders & preferences'**
  String get profileSubtitle;

  /// No description provided for @guestUser.
  ///
  /// In en, this message translates to:
  /// **'Guest User'**
  String get guestUser;

  /// No description provided for @loginPromptOrders.
  ///
  /// In en, this message translates to:
  /// **'Log in to unlock orders, addresses & rewards'**
  String get loginPromptOrders;

  /// No description provided for @loginPromptDetails.
  ///
  /// In en, this message translates to:
  /// **'Sign in to access your orders, saved addresses & profile details.'**
  String get loginPromptDetails;

  /// No description provided for @loginSignUp.
  ///
  /// In en, this message translates to:
  /// **'LOG IN / SIGN UP'**
  String get loginSignUp;

  /// No description provided for @notificationsAndAlerts.
  ///
  /// In en, this message translates to:
  /// **'Notifications & Alerts'**
  String get notificationsAndAlerts;

  /// No description provided for @pushAlertsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Push alerts & promo settings'**
  String get pushAlertsSubtitle;

  /// No description provided for @vegMode.
  ///
  /// In en, this message translates to:
  /// **'Veg Mode'**
  String get vegMode;

  /// No description provided for @vegModeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show only vegetarian food items'**
  String get vegModeSubtitle;

  /// No description provided for @appearanceSettings.
  ///
  /// In en, this message translates to:
  /// **'Appearance Settings'**
  String get appearanceSettings;

  /// No description provided for @themeMode.
  ///
  /// In en, this message translates to:
  /// **'Theme: {mode} mode'**
  String themeMode(Object mode);

  /// No description provided for @appTheme.
  ///
  /// In en, this message translates to:
  /// **'App Theme'**
  String get appTheme;

  /// No description provided for @favoritesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your favorite restaurants & dishes'**
  String get favoritesSubtitle;

  /// No description provided for @viewAllOrders.
  ///
  /// In en, this message translates to:
  /// **'View All Orders'**
  String get viewAllOrders;

  /// No description provided for @upcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get upcoming;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get cancelled;

  /// No description provided for @refunds.
  ///
  /// In en, this message translates to:
  /// **'Refunds'**
  String get refunds;

  /// No description provided for @referAndEarn.
  ///
  /// In en, this message translates to:
  /// **'Refer & Earn'**
  String get referAndEarn;

  /// No description provided for @helpAndSupport.
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get helpAndSupport;

  /// No description provided for @helpSupportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'FAQs, orders, refunds & support'**
  String get helpSupportSubtitle;

  /// No description provided for @rateApp.
  ///
  /// In en, this message translates to:
  /// **'Rate App'**
  String get rateApp;

  /// No description provided for @rateAppSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Rate us on the app store'**
  String get rateAppSubtitle;

  /// No description provided for @shareApp.
  ///
  /// In en, this message translates to:
  /// **'Share App'**
  String get shareApp;

  /// No description provided for @shareAppSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share Fudron food delivery app with friends'**
  String get shareAppSubtitle;

  /// No description provided for @logOut.
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get logOut;

  /// No description provided for @logOutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to log out of your account?'**
  String get logOutConfirm;

  /// No description provided for @loggedOutSuccess.
  ///
  /// In en, this message translates to:
  /// **'Logged out successfully'**
  String get loggedOutSuccess;

  /// No description provided for @cancelLabel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelLabel;

  /// No description provided for @deleteAccount.
  ///
  /// In en, this message translates to:
  /// **'Delete Account'**
  String get deleteAccount;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get editProfile;

  /// No description provided for @logInToAccount.
  ///
  /// In en, this message translates to:
  /// **'Log In to Account'**
  String get logInToAccount;

  /// No description provided for @unlocksAfterOrders.
  ///
  /// In en, this message translates to:
  /// **'Unlocks after 3 orders'**
  String get unlocksAfterOrders;

  /// No description provided for @viewBalance.
  ///
  /// In en, this message translates to:
  /// **'View Balance'**
  String get viewBalance;

  /// No description provided for @emptyCart.
  ///
  /// In en, this message translates to:
  /// **'Your cart is empty'**
  String get emptyCart;

  /// No description provided for @noRestaurantsFound.
  ///
  /// In en, this message translates to:
  /// **'No restaurants found'**
  String get noRestaurantsFound;

  /// No description provided for @somethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get somethingWentWrong;

  /// No description provided for @pleaseSelectAddress.
  ///
  /// In en, this message translates to:
  /// **'Please select an address'**
  String get pleaseSelectAddress;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @activeCoupons.
  ///
  /// In en, this message translates to:
  /// **'{count} Active'**
  String activeCoupons(Object count);

  /// No description provided for @payLaterDue.
  ///
  /// In en, this message translates to:
  /// **'Due: {amount}'**
  String payLaterDue(Object amount);

  /// No description provided for @payLaterAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available: {amount}'**
  String payLaterAvailable(Object amount);

  /// No description provided for @payLater.
  ///
  /// In en, this message translates to:
  /// **'Pay Later'**
  String get payLater;

  /// No description provided for @clearDueToUseAgain.
  ///
  /// In en, this message translates to:
  /// **'Clear your {amount} due to use this again'**
  String clearDueToUseAgain(Object amount);

  /// No description provided for @availableCreditPayNextTime.
  ///
  /// In en, this message translates to:
  /// **'Available credit: {amount} · pay next time'**
  String availableCreditPayNextTime(Object amount);

  /// No description provided for @paySecurelyRazorpay.
  ///
  /// In en, this message translates to:
  /// **'Pay securely via Razorpay payment gateway'**
  String get paySecurelyRazorpay;

  /// No description provided for @payInCashOnDelivery.
  ///
  /// In en, this message translates to:
  /// **'Pay in cash when your food is delivered'**
  String get payInCashOnDelivery;

  /// No description provided for @grandTotal.
  ///
  /// In en, this message translates to:
  /// **'Grand Total'**
  String get grandTotal;

  /// No description provided for @addMoney.
  ///
  /// In en, this message translates to:
  /// **'Add Money'**
  String get addMoney;

  /// No description provided for @inclTaxes.
  ///
  /// In en, this message translates to:
  /// **'Incl. taxes'**
  String get inclTaxes;

  /// No description provided for @gstLabel.
  ///
  /// In en, this message translates to:
  /// **'GST'**
  String get gstLabel;

  /// No description provided for @taxesLabel.
  ///
  /// In en, this message translates to:
  /// **'Taxes'**
  String get taxesLabel;

  /// No description provided for @couldNotCalculateBill.
  ///
  /// In en, this message translates to:
  /// **'Could not calculate bill. Please try again.'**
  String get couldNotCalculateBill;

  /// No description provided for @addDeliveryAddressToProceed.
  ///
  /// In en, this message translates to:
  /// **'Add a delivery address to place your order.'**
  String get addDeliveryAddressToProceed;

  /// No description provided for @pleaseSelectDeliveryAddress.
  ///
  /// In en, this message translates to:
  /// **'Please select a delivery address to proceed.'**
  String get pleaseSelectDeliveryAddress;

  /// No description provided for @couldNotLoadAddress.
  ///
  /// In en, this message translates to:
  /// **'Could not load your saved address. Check your connection and try again.'**
  String get couldNotLoadAddress;

  /// No description provided for @insufficientWalletBalance.
  ///
  /// In en, this message translates to:
  /// **'Insufficient wallet balance ({balance}). Need {needed}.'**
  String insufficientWalletBalance(Object balance, Object needed);

  /// No description provided for @cookingRequestHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Make it less spicy, no onions...'**
  String get cookingRequestHint;

  /// No description provided for @saveRequest.
  ///
  /// In en, this message translates to:
  /// **'Save Request'**
  String get saveRequest;

  /// No description provided for @editRequest.
  ///
  /// In en, this message translates to:
  /// **'Edit request'**
  String get editRequest;

  /// No description provided for @cookingRequest.
  ///
  /// In en, this message translates to:
  /// **'Cooking request'**
  String get cookingRequest;

  /// No description provided for @cartEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Looks like you haven\'t added anything\nto your cart yet.'**
  String get cartEmptySubtitle;

  /// No description provided for @startShopping.
  ///
  /// In en, this message translates to:
  /// **'Start Shopping'**
  String get startShopping;

  /// No description provided for @explorePopularCategories.
  ///
  /// In en, this message translates to:
  /// **'Explore popular categories'**
  String get explorePopularCategories;

  /// No description provided for @categoryMeals.
  ///
  /// In en, this message translates to:
  /// **'Meals'**
  String get categoryMeals;

  /// No description provided for @categoryPizza.
  ///
  /// In en, this message translates to:
  /// **'Pizza'**
  String get categoryPizza;

  /// No description provided for @categoryDesserts.
  ///
  /// In en, this message translates to:
  /// **'Desserts'**
  String get categoryDesserts;

  /// No description provided for @categoryBeverages.
  ///
  /// In en, this message translates to:
  /// **'Beverages'**
  String get categoryBeverages;

  /// No description provided for @exclusiveOffers.
  ///
  /// In en, this message translates to:
  /// **'Exclusive offers!'**
  String get exclusiveOffers;

  /// No description provided for @exclusiveOffersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Grab the best deals and save more.'**
  String get exclusiveOffersSubtitle;

  /// No description provided for @activeOrdersCount.
  ///
  /// In en, this message translates to:
  /// **'Active Orders ({count})'**
  String activeOrdersCount(Object count);

  /// No description provided for @pastOrdersCount.
  ///
  /// In en, this message translates to:
  /// **'Past Orders ({count})'**
  String pastOrdersCount(Object count);

  /// No description provided for @notificationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Open notification settings'**
  String get notificationsSubtitle;

  /// No description provided for @savedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Saved'**
  String savedCount(int count);

  /// No description provided for @appearanceThemeMode.
  ///
  /// In en, this message translates to:
  /// **'Theme: {mode} mode'**
  String appearanceThemeMode(String mode);

  /// No description provided for @helpSupport.
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get helpSupport;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @pickBrandColor.
  ///
  /// In en, this message translates to:
  /// **'Pick your favorite brand color'**
  String get pickBrandColor;

  /// No description provided for @selectLanguage.
  ///
  /// In en, this message translates to:
  /// **'Select Language'**
  String get selectLanguage;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In en, this message translates to:
  /// **'This will permanently delete your account and all data. This cannot be undone.'**
  String get deleteAccountConfirm;

  /// No description provided for @logOutMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to log out of your account?'**
  String get logOutMessage;

  /// No description provided for @deleteAccountMessage.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes your account, orders, addresses, wallet balance and saved data. This cannot be undone.'**
  String get deleteAccountMessage;

  /// No description provided for @typeDeleteToConfirm.
  ///
  /// In en, this message translates to:
  /// **'Type DELETE to confirm'**
  String get typeDeleteToConfirm;

  /// No description provided for @required.
  ///
  /// In en, this message translates to:
  /// **'REQUIRED'**
  String get required;

  /// No description provided for @optional.
  ///
  /// In en, this message translates to:
  /// **'OPTIONAL'**
  String get optional;

  /// No description provided for @chooseSize.
  ///
  /// In en, this message translates to:
  /// **'Choose Size'**
  String get chooseSize;

  /// No description provided for @selectOneOption.
  ///
  /// In en, this message translates to:
  /// **'Select 1 option'**
  String get selectOneOption;

  /// No description provided for @includedLabel.
  ///
  /// In en, this message translates to:
  /// **'Included'**
  String get includedLabel;

  /// No description provided for @addExtras.
  ///
  /// In en, this message translates to:
  /// **'Add Extras'**
  String get addExtras;

  /// No description provided for @selectAnyYouLike.
  ///
  /// In en, this message translates to:
  /// **'Select any that you like'**
  String get selectAnyYouLike;

  /// No description provided for @addToCartAmount.
  ///
  /// In en, this message translates to:
  /// **'Add to Cart • {amount}'**
  String addToCartAmount(String amount);

  /// No description provided for @updateCartAmount.
  ///
  /// In en, this message translates to:
  /// **'Update Cart • {amount}'**
  String updateCartAmount(String amount);

  /// No description provided for @ordersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Track, view and reorder your food'**
  String get ordersSubtitle;

  /// No description provided for @orderIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Order ID: {id}'**
  String orderIdLabel(String id);

  /// No description provided for @reorder.
  ///
  /// In en, this message translates to:
  /// **'REORDER'**
  String get reorder;

  /// No description provided for @trackOrderUpper.
  ///
  /// In en, this message translates to:
  /// **'TRACK ORDER'**
  String get trackOrderUpper;

  /// No description provided for @orderedAtLabel.
  ///
  /// In en, this message translates to:
  /// **'Ordered: {time}'**
  String orderedAtLabel(String time);

  /// No description provided for @billTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Bill Total: '**
  String get billTotalLabel;

  /// No description provided for @statusDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get statusDelivered;

  /// No description provided for @cancelledByRestaurant.
  ///
  /// In en, this message translates to:
  /// **'Cancelled by restaurant'**
  String get cancelledByRestaurant;

  /// No description provided for @cancelledByYou.
  ///
  /// In en, this message translates to:
  /// **'Cancelled by you'**
  String get cancelledByYou;

  /// No description provided for @onTheWay.
  ///
  /// In en, this message translates to:
  /// **'On the Way'**
  String get onTheWay;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterDelivered.
  ///
  /// In en, this message translates to:
  /// **'Delivered'**
  String get filterDelivered;

  /// No description provided for @filterCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get filterCancelled;

  /// No description provided for @itemCountPlural.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}}'**
  String itemCountPlural(int count);

  /// No description provided for @errSomethingWentWrongTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errSomethingWentWrongTryAgain;

  /// No description provided for @errNoInternetConnection.
  ///
  /// In en, this message translates to:
  /// **'No internet connection.'**
  String get errNoInternetConnection;

  /// No description provided for @errRequestTimedOut.
  ///
  /// In en, this message translates to:
  /// **'The request timed out. Please try again.'**
  String get errRequestTimedOut;

  /// No description provided for @errSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Session expired. Please log in again.'**
  String get errSessionExpired;

  /// No description provided for @errCheckDetailsTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Please check the details and try again.'**
  String get errCheckDetailsTryAgain;

  /// No description provided for @errTooManyAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a moment and try again.'**
  String get errTooManyAttempts;

  /// No description provided for @errNotFound.
  ///
  /// In en, this message translates to:
  /// **'Not found.'**
  String get errNotFound;

  /// No description provided for @errSecureConnectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Secure connection failed.'**
  String get errSecureConnectionFailed;

  /// No description provided for @errRequestCancelled.
  ///
  /// In en, this message translates to:
  /// **'Request cancelled.'**
  String get errRequestCancelled;

  /// No description provided for @errTooManyRequests.
  ///
  /// In en, this message translates to:
  /// **'Too many requests, please try again in a moment.'**
  String get errTooManyRequests;

  /// No description provided for @validationInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address'**
  String get validationInvalidEmail;

  /// No description provided for @validationDidYouMeanDomain.
  ///
  /// In en, this message translates to:
  /// **'Did you mean {domain}? Please check your email address'**
  String validationDidYouMeanDomain(String domain);

  /// No description provided for @validationInvalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid 10-digit mobile number'**
  String get validationInvalidPhone;

  /// No description provided for @validationInvalidPincode.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid 6-digit pincode'**
  String get validationInvalidPincode;

  /// No description provided for @validationEnterFullName.
  ///
  /// In en, this message translates to:
  /// **'Please enter your full name'**
  String get validationEnterFullName;

  /// No description provided for @validationNameLettersOnly.
  ///
  /// In en, this message translates to:
  /// **'Name can only contain letters and spaces'**
  String get validationNameLettersOnly;

  /// No description provided for @authLoginSuccessful.
  ///
  /// In en, this message translates to:
  /// **'Login successful'**
  String get authLoginSuccessful;

  /// No description provided for @authLoggedOut.
  ///
  /// In en, this message translates to:
  /// **'Logged out'**
  String get authLoggedOut;

  /// No description provided for @profileNothingToUpdate.
  ///
  /// In en, this message translates to:
  /// **'Nothing to update'**
  String get profileNothingToUpdate;

  /// No description provided for @profileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get profileUpdated;

  /// No description provided for @accountDeleted.
  ///
  /// In en, this message translates to:
  /// **'Account deleted'**
  String get accountDeleted;

  /// No description provided for @orderRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get orderRefunded;

  /// No description provided for @orderRefundInProgress.
  ///
  /// In en, this message translates to:
  /// **'Refund in progress'**
  String get orderRefundInProgress;

  /// No description provided for @orderRefundFailed.
  ///
  /// In en, this message translates to:
  /// **'Refund failed'**
  String get orderRefundFailed;

  /// No description provided for @orderConfirmingAnyMoment.
  ///
  /// In en, this message translates to:
  /// **'Confirming any moment now'**
  String get orderConfirmingAnyMoment;

  /// No description provided for @orderConfirmingWithinSecs.
  ///
  /// In en, this message translates to:
  /// **'Confirming within {secs}s'**
  String orderConfirmingWithinSecs(int secs);

  /// No description provided for @orderUsuallyConfirmedWithin.
  ///
  /// In en, this message translates to:
  /// **'Usually confirmed within {mins}m {secs}s'**
  String orderUsuallyConfirmedWithin(int mins, int secs);

  /// No description provided for @orderStatusAwaitingPayment.
  ///
  /// In en, this message translates to:
  /// **'Awaiting payment'**
  String get orderStatusAwaitingPayment;

  /// No description provided for @orderStatusOrderPlaced.
  ///
  /// In en, this message translates to:
  /// **'Order placed'**
  String get orderStatusOrderPlaced;

  /// No description provided for @orderStatusScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get orderStatusScheduled;

  /// No description provided for @orderStatusConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get orderStatusConfirmed;

  /// No description provided for @orderStatusPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing your food'**
  String get orderStatusPreparing;

  /// No description provided for @orderStatusReadyForPickup.
  ///
  /// In en, this message translates to:
  /// **'Ready for pickup'**
  String get orderStatusReadyForPickup;

  /// No description provided for @orderStatusRiderAtRestaurant.
  ///
  /// In en, this message translates to:
  /// **'Rider at restaurant'**
  String get orderStatusRiderAtRestaurant;

  /// No description provided for @orderStatusOnTheWay.
  ///
  /// In en, this message translates to:
  /// **'On the way'**
  String get orderStatusOnTheWay;

  /// No description provided for @orderStatusRiderArrived.
  ///
  /// In en, this message translates to:
  /// **'Rider has arrived'**
  String get orderStatusRiderArrived;

  /// No description provided for @orderStageOrderConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Order confirmed'**
  String get orderStageOrderConfirmed;

  /// No description provided for @orderStageFoodReady.
  ///
  /// In en, this message translates to:
  /// **'Food is ready'**
  String get orderStageFoodReady;

  /// No description provided for @orderStagePickedUp.
  ///
  /// In en, this message translates to:
  /// **'Order picked up'**
  String get orderStagePickedUp;

  /// No description provided for @orderStageArrivingAtDoor.
  ///
  /// In en, this message translates to:
  /// **'Arriving at your door'**
  String get orderStageArrivingAtDoor;

  /// No description provided for @orderEtaArrivingSoon.
  ///
  /// In en, this message translates to:
  /// **'Arriving soon'**
  String get orderEtaArrivingSoon;

  /// No description provided for @orderEtaArrivingInMins.
  ///
  /// In en, this message translates to:
  /// **'{mins, plural, =1{Arriving in 1 min} other{Arriving in {mins} mins}}'**
  String orderEtaArrivingInMins(int mins);

  /// No description provided for @orderEtaRiderReachingRestaurantInMins.
  ///
  /// In en, this message translates to:
  /// **'{mins, plural, =1{Rider reaching restaurant in 1 min} other{Rider reaching restaurant in {mins} mins}}'**
  String orderEtaRiderReachingRestaurantInMins(int mins);

  /// No description provided for @orderEtaCalculating.
  ///
  /// In en, this message translates to:
  /// **'Calculating...'**
  String get orderEtaCalculating;

  /// No description provided for @orderEtaMinsShort.
  ///
  /// In en, this message translates to:
  /// **'{mins, plural, =1{1 min} other{{mins} mins}}'**
  String orderEtaMinsShort(int mins);

  /// No description provided for @orderDistanceKmAway.
  ///
  /// In en, this message translates to:
  /// **'{km} km away'**
  String orderDistanceKmAway(String km);

  /// No description provided for @restaurantCurrentlyClosed.
  ///
  /// In en, this message translates to:
  /// **'Currently closed'**
  String get restaurantCurrentlyClosed;

  /// No description provided for @restaurantClosedOpensAt.
  ///
  /// In en, this message translates to:
  /// **'Currently closed · Opens at {time}'**
  String restaurantClosedOpensAt(String time);

  /// No description provided for @restaurantTagFreeDelivery.
  ///
  /// In en, this message translates to:
  /// **'Free Delivery'**
  String get restaurantTagFreeDelivery;

  /// No description provided for @chatStatusClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get chatStatusClosed;

  /// No description provided for @chatStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In Progress'**
  String get chatStatusInProgress;

  /// No description provided for @chatStatusOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get chatStatusOpen;

  /// No description provided for @searchTypeRestaurant.
  ///
  /// In en, this message translates to:
  /// **'Restaurant'**
  String get searchTypeRestaurant;

  /// No description provided for @searchTypeDish.
  ///
  /// In en, this message translates to:
  /// **'Dish'**
  String get searchTypeDish;

  /// No description provided for @searchTypeCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get searchTypeCategory;

  /// No description provided for @searchTypeBrand.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get searchTypeBrand;

  /// No description provided for @searchTypeStore99Meal.
  ///
  /// In en, this message translates to:
  /// **'₹99 Meal'**
  String get searchTypeStore99Meal;

  /// No description provided for @walletCashbackBanner.
  ///
  /// In en, this message translates to:
  /// **'Get {value} cashback up to {maxCashback} on orders above {minOrder}'**
  String walletCashbackBanner(
    String value,
    String maxCashback,
    String minOrder,
  );

  /// No description provided for @referralFriendFallback.
  ///
  /// In en, this message translates to:
  /// **'Friend'**
  String get referralFriendFallback;

  /// No description provided for @menuCategoryRecommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get menuCategoryRecommended;

  /// No description provided for @menuCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get menuCategoryOther;

  /// No description provided for @shareProductFromRestaurant.
  ///
  /// In en, this message translates to:
  /// **'Check out \"{product}\" from {restaurant} on Fudron!'**
  String shareProductFromRestaurant(String product, String restaurant);

  /// No description provided for @shareProduct.
  ///
  /// In en, this message translates to:
  /// **'Check out \"{product}\" on Fudron!'**
  String shareProduct(String product);

  /// No description provided for @shareRestaurant.
  ///
  /// In en, this message translates to:
  /// **'Check out {restaurant} on Fudron!'**
  String shareRestaurant(String restaurant);

  /// No description provided for @shareOrderNowOnFudron.
  ///
  /// In en, this message translates to:
  /// **'Order now on Fudron:'**
  String get shareOrderNowOnFudron;

  /// No description provided for @locationServicesOff.
  ///
  /// In en, this message translates to:
  /// **'Location services (GPS) are turned off. Please turn on location services and try again.'**
  String get locationServicesOff;

  /// No description provided for @locationPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permission was denied.'**
  String get locationPermissionDenied;

  /// No description provided for @locationPermissionPermanentlyDenied.
  ///
  /// In en, this message translates to:
  /// **'Location permission is permanently denied. Please enable it in app settings.'**
  String get locationPermissionPermanentlyDenied;

  /// No description provided for @locationCouldNotObtain.
  ///
  /// In en, this message translates to:
  /// **'Could not obtain current location. Please make sure GPS is active.'**
  String get locationCouldNotObtain;

  /// No description provided for @notifOrderUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Order Update'**
  String get notifOrderUpdateTitle;

  /// No description provided for @notifChannelHighImportanceName.
  ///
  /// In en, this message translates to:
  /// **'High Importance Notifications'**
  String get notifChannelHighImportanceName;

  /// No description provided for @notifChannelHighImportanceDescription.
  ///
  /// In en, this message translates to:
  /// **'This channel is used for order status push notifications.'**
  String get notifChannelHighImportanceDescription;

  /// No description provided for @notifChannelOrderUpdatesName.
  ///
  /// In en, this message translates to:
  /// **'Order updates'**
  String get notifChannelOrderUpdatesName;

  /// No description provided for @notifChannelOrderUpdatesDescription.
  ///
  /// In en, this message translates to:
  /// **'Order confirmed, cancelled and delivery updates.'**
  String get notifChannelOrderUpdatesDescription;

  /// No description provided for @notifDisabledTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications Disabled'**
  String get notifDisabledTitle;

  /// No description provided for @notifDisabledMessage.
  ///
  /// In en, this message translates to:
  /// **'Notifications are required to receive real-time updates about your food orders (Order Accepted, Out for Delivery, Delivered, etc.). Please enable notifications in App Settings.'**
  String get notifDisabledMessage;

  /// No description provided for @notifLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get notifLater;

  /// No description provided for @notifOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get notifOpenSettings;

  /// No description provided for @paymentOnlineUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Online payment is not available right now. Your order was not charged.'**
  String get paymentOnlineUnavailable;

  /// No description provided for @paymentDescriptionOrder.
  ///
  /// In en, this message translates to:
  /// **'Order payment'**
  String get paymentDescriptionOrder;

  /// No description provided for @paymentTopUpUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Wallet top-up is unavailable right now.'**
  String get paymentTopUpUnavailable;

  /// No description provided for @paymentDescriptionWalletTopUp.
  ///
  /// In en, this message translates to:
  /// **'Wallet top-up'**
  String get paymentDescriptionWalletTopUp;

  /// No description provided for @paymentDescriptionPayLaterRepayment.
  ///
  /// In en, this message translates to:
  /// **'Pay Later repayment'**
  String get paymentDescriptionPayLaterRepayment;

  /// No description provided for @paymentCouldNotOpen.
  ///
  /// In en, this message translates to:
  /// **'Could not open the payment screen.'**
  String get paymentCouldNotOpen;

  /// No description provided for @paymentPayLaterDueCleared.
  ///
  /// In en, this message translates to:
  /// **'Pay Later due cleared.'**
  String get paymentPayLaterDueCleared;

  /// No description provided for @paymentWalletToppedUp.
  ///
  /// In en, this message translates to:
  /// **'Wallet topped up successfully.'**
  String get paymentWalletToppedUp;

  /// No description provided for @paymentMissingOrderReference.
  ///
  /// In en, this message translates to:
  /// **'Missing order reference.'**
  String get paymentMissingOrderReference;

  /// No description provided for @paymentSuccessful.
  ///
  /// In en, this message translates to:
  /// **'Payment successful.'**
  String get paymentSuccessful;

  /// No description provided for @paymentConfirming.
  ///
  /// In en, this message translates to:
  /// **'We are confirming your payment. This can take a moment.'**
  String get paymentConfirming;

  /// No description provided for @paymentCancelled.
  ///
  /// In en, this message translates to:
  /// **'Payment cancelled.'**
  String get paymentCancelled;

  /// No description provided for @paymentFailed.
  ///
  /// In en, this message translates to:
  /// **'Payment failed.'**
  String get paymentFailed;

  /// No description provided for @paymentCompletingInWalletApp.
  ///
  /// In en, this message translates to:
  /// **'Completing payment in your wallet app.'**
  String get paymentCompletingInWalletApp;

  /// No description provided for @speechMicPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Microphone permission denied. Please enable it in device Settings.'**
  String get speechMicPermissionDenied;

  /// No description provided for @speechUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Voice recognition unavailable on this device/browser.'**
  String get speechUnavailable;

  /// No description provided for @speechUnableToStart.
  ///
  /// In en, this message translates to:
  /// **'Unable to start speech recognition: {error}'**
  String speechUnableToStart(String error);

  /// No description provided for @aboutUs.
  ///
  /// In en, this message translates to:
  /// **'About Us'**
  String get aboutUs;

  /// No description provided for @aboutWhyChooseFudron.
  ///
  /// In en, this message translates to:
  /// **'Why Choose Fudron?'**
  String get aboutWhyChooseFudron;

  /// No description provided for @aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String aboutVersion(String version);

  /// No description provided for @aboutTagline.
  ///
  /// In en, this message translates to:
  /// **'Fastest Food Delivery'**
  String get aboutTagline;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @aboutFoodAndDrink.
  ///
  /// In en, this message translates to:
  /// **'Food & Drink'**
  String get aboutFoodAndDrink;

  /// No description provided for @aboutHeadlineLine1.
  ///
  /// In en, this message translates to:
  /// **'Good Food. Great Moments.\n'**
  String get aboutHeadlineLine1;

  /// No description provided for @aboutHeadlineLine2.
  ///
  /// In en, this message translates to:
  /// **'Delivered to You.'**
  String get aboutHeadlineLine2;

  /// No description provided for @aboutDescription.
  ///
  /// In en, this message translates to:
  /// **'Fudron is your trusted food delivery platform, connecting you with the best restaurants, cafés and food partners. Fresh meals, quick delivery and delightful experiences – all at your fingertips.'**
  String get aboutDescription;

  /// No description provided for @aboutStatFast.
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get aboutStatFast;

  /// No description provided for @aboutStatDelivery.
  ///
  /// In en, this message translates to:
  /// **'Delivery'**
  String get aboutStatDelivery;

  /// No description provided for @aboutStatSecure.
  ///
  /// In en, this message translates to:
  /// **'Secure'**
  String get aboutStatSecure;

  /// No description provided for @aboutStatPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get aboutStatPayments;

  /// No description provided for @aboutStatBest.
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get aboutStatBest;

  /// No description provided for @aboutStatOffers.
  ///
  /// In en, this message translates to:
  /// **'Offers'**
  String get aboutStatOffers;

  /// No description provided for @aboutOurMission.
  ///
  /// In en, this message translates to:
  /// **'Our Mission'**
  String get aboutOurMission;

  /// No description provided for @aboutMissionText.
  ///
  /// In en, this message translates to:
  /// **'To make food ordering effortless by delivering quality meals quickly, safely and affordably through smart technology and excellent service.'**
  String get aboutMissionText;

  /// No description provided for @aboutOurVision.
  ///
  /// In en, this message translates to:
  /// **'Our Vision'**
  String get aboutOurVision;

  /// No description provided for @aboutVisionText.
  ///
  /// In en, this message translates to:
  /// **'To become the most trusted Food & Drink platform, connecting millions of customers with the best local restaurants and creating memorable food experiences.'**
  String get aboutVisionText;

  /// No description provided for @aboutFeatureVarietyTitle.
  ///
  /// In en, this message translates to:
  /// **'Wide Variety'**
  String get aboutFeatureVarietyTitle;

  /// No description provided for @aboutFeatureVarietyDesc.
  ///
  /// In en, this message translates to:
  /// **'Explore diverse restaurants and cuisines.'**
  String get aboutFeatureVarietyDesc;

  /// No description provided for @aboutFeatureFastTitle.
  ///
  /// In en, this message translates to:
  /// **'Fast Delivery'**
  String get aboutFeatureFastTitle;

  /// No description provided for @aboutFeatureFastDesc.
  ///
  /// In en, this message translates to:
  /// **'Quick and reliable delivery at your doorstep.'**
  String get aboutFeatureFastDesc;

  /// No description provided for @aboutFeatureTrackingTitle.
  ///
  /// In en, this message translates to:
  /// **'Live Tracking'**
  String get aboutFeatureTrackingTitle;

  /// No description provided for @aboutFeatureTrackingDesc.
  ///
  /// In en, this message translates to:
  /// **'Track your order in real-time.'**
  String get aboutFeatureTrackingDesc;

  /// No description provided for @aboutFeaturePaymentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Secure Payments'**
  String get aboutFeaturePaymentsTitle;

  /// No description provided for @aboutFeaturePaymentsDesc.
  ///
  /// In en, this message translates to:
  /// **'Multiple secure payment options.'**
  String get aboutFeaturePaymentsDesc;

  /// No description provided for @aboutFeatureOffersTitle.
  ///
  /// In en, this message translates to:
  /// **'Exciting Offers'**
  String get aboutFeatureOffersTitle;

  /// No description provided for @aboutFeatureOffersDesc.
  ///
  /// In en, this message translates to:
  /// **'Enjoy exclusive deals and discounts.'**
  String get aboutFeatureOffersDesc;

  /// No description provided for @aboutFeatureEasyTitle.
  ///
  /// In en, this message translates to:
  /// **'Easy to Use'**
  String get aboutFeatureEasyTitle;

  /// No description provided for @aboutFeatureEasyDesc.
  ///
  /// In en, this message translates to:
  /// **'Simple, smooth and modern experience.'**
  String get aboutFeatureEasyDesc;

  /// No description provided for @aboutCompanyName.
  ///
  /// In en, this message translates to:
  /// **'Company Name'**
  String get aboutCompanyName;

  /// No description provided for @aboutCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get aboutCategory;

  /// No description provided for @aboutWebsite.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get aboutWebsite;

  /// No description provided for @aboutEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get aboutEmail;

  /// No description provided for @aboutCustomerSupport.
  ///
  /// In en, this message translates to:
  /// **'Customer Support'**
  String get aboutCustomerSupport;

  /// No description provided for @aboutThankYouTitle.
  ///
  /// In en, this message translates to:
  /// **'Thank you for being a part of Fudron!'**
  String get aboutThankYouTitle;

  /// No description provided for @aboutThankYouSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We are grateful for your trust and support.'**
  String get aboutThankYouSubtitle;

  /// No description provided for @addressLocationServicesDisabled.
  ///
  /// In en, this message translates to:
  /// **'Location Services Disabled'**
  String get addressLocationServicesDisabled;

  /// No description provided for @addressTurnOnGps.
  ///
  /// In en, this message translates to:
  /// **'Please turn on GPS location services on your device.'**
  String get addressTurnOnGps;

  /// No description provided for @addressLocationPermissionNeeded.
  ///
  /// In en, this message translates to:
  /// **'Location Permission Needed'**
  String get addressLocationPermissionNeeded;

  /// No description provided for @addressLocationPermanentlyDenied.
  ///
  /// In en, this message translates to:
  /// **'Location access is permanently denied. Please enable location permissions in App Settings.'**
  String get addressLocationPermanentlyDenied;

  /// No description provided for @addressCouldNotDetectLocation.
  ///
  /// In en, this message translates to:
  /// **'Could not detect current location. Please try again.'**
  String get addressCouldNotDetectLocation;

  /// No description provided for @addressLocationDetectedFilled.
  ///
  /// In en, this message translates to:
  /// **'Current location detected and filled successfully!'**
  String get addressLocationDetectedFilled;

  /// No description provided for @commonOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get commonOpenSettings;

  /// No description provided for @addressEnterCity.
  ///
  /// In en, this message translates to:
  /// **'Please enter your city'**
  String get addressEnterCity;

  /// No description provided for @addressEnterState.
  ///
  /// In en, this message translates to:
  /// **'Please enter your state'**
  String get addressEnterState;

  /// No description provided for @addressCouldNotSave.
  ///
  /// In en, this message translates to:
  /// **'Could not save address. Please try again.'**
  String get addressCouldNotSave;

  /// No description provided for @addressReceiverDetails.
  ///
  /// In en, this message translates to:
  /// **'Receiver Details'**
  String get addressReceiverDetails;

  /// No description provided for @addressUseMyAccountDetails.
  ///
  /// In en, this message translates to:
  /// **'Use my account details'**
  String get addressUseMyAccountDetails;

  /// No description provided for @addressLocationDetails.
  ///
  /// In en, this message translates to:
  /// **'Location Details'**
  String get addressLocationDetails;

  /// No description provided for @addressBuildingHint.
  ///
  /// In en, this message translates to:
  /// **'Building / Floor / Flat *'**
  String get addressBuildingHint;

  /// No description provided for @addressStreetHint.
  ///
  /// In en, this message translates to:
  /// **'Street / Landmark'**
  String get addressStreetHint;

  /// No description provided for @addressAreaHint.
  ///
  /// In en, this message translates to:
  /// **'Area / Locality *'**
  String get addressAreaHint;

  /// No description provided for @addressDetecting.
  ///
  /// In en, this message translates to:
  /// **'Detecting'**
  String get addressDetecting;

  /// No description provided for @addressGpsFix.
  ///
  /// In en, this message translates to:
  /// **'GPS Fix'**
  String get addressGpsFix;

  /// No description provided for @addressCityHint.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get addressCityHint;

  /// No description provided for @addressStateHint.
  ///
  /// In en, this message translates to:
  /// **'State'**
  String get addressStateHint;

  /// No description provided for @addressPincodeHint.
  ///
  /// In en, this message translates to:
  /// **'Pincode'**
  String get addressPincodeHint;

  /// No description provided for @addressSaveAsHint.
  ///
  /// In en, this message translates to:
  /// **'Save address as *'**
  String get addressSaveAsHint;

  /// No description provided for @addressDeliveryInstructionsOptional.
  ///
  /// In en, this message translates to:
  /// **'Delivery Instructions (optional)'**
  String get addressDeliveryInstructionsOptional;

  /// No description provided for @addressSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search for area, street or landmark'**
  String get addressSearchHint;

  /// No description provided for @addressFindingAddress.
  ///
  /// In en, this message translates to:
  /// **'Finding address...'**
  String get addressFindingAddress;

  /// No description provided for @addressMoveMapToSetLocation.
  ///
  /// In en, this message translates to:
  /// **'Move map to set location'**
  String get addressMoveMapToSetLocation;

  /// No description provided for @addressUseCurrentLocation.
  ///
  /// In en, this message translates to:
  /// **'Use Current Location'**
  String get addressUseCurrentLocation;

  /// No description provided for @addressDetectingGps.
  ///
  /// In en, this message translates to:
  /// **'Detecting your GPS position & reverse geocoding...'**
  String get addressDetectingGps;

  /// No description provided for @addressGpsCoordinatesDetected.
  ///
  /// In en, this message translates to:
  /// **'GPS coordinates detected: {lat}, {lng}'**
  String addressGpsCoordinatesDetected(String lat, String lng);

  /// No description provided for @addressTapToDetect.
  ///
  /// In en, this message translates to:
  /// **'Tap to automatically detect & fill address via GPS'**
  String get addressTapToDetect;

  /// No description provided for @addressPresetAvoidBell.
  ///
  /// In en, this message translates to:
  /// **'Avoid ringing bell'**
  String get addressPresetAvoidBell;

  /// No description provided for @addressPresetLeaveAtDoor.
  ///
  /// In en, this message translates to:
  /// **'Leave at door'**
  String get addressPresetLeaveAtDoor;

  /// No description provided for @addressPresetCallOnArrival.
  ///
  /// In en, this message translates to:
  /// **'Call upon arrival'**
  String get addressPresetCallOnArrival;

  /// No description provided for @addressPresetBewarePets.
  ///
  /// In en, this message translates to:
  /// **'Beware of pets'**
  String get addressPresetBewarePets;

  /// No description provided for @addressQuickSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Quick Suggestions:'**
  String get addressQuickSuggestions;

  /// No description provided for @addressInstructionsHint.
  ///
  /// In en, this message translates to:
  /// **'Add directions to reach location, landmark, gate code...'**
  String get addressInstructionsHint;

  /// No description provided for @addressSaveAddress.
  ///
  /// In en, this message translates to:
  /// **'Save Address'**
  String get addressSaveAddress;

  /// No description provided for @addressTypeHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get addressTypeHome;

  /// No description provided for @addressTypeOffice.
  ///
  /// In en, this message translates to:
  /// **'Office'**
  String get addressTypeOffice;

  /// No description provided for @addressTypeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get addressTypeOther;

  /// No description provided for @addressCouldNotSwitch.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t switch address. Please try again.'**
  String get addressCouldNotSwitch;

  /// No description provided for @authCouldNotSendOtp.
  ///
  /// In en, this message translates to:
  /// **'Could not send OTP. Please try again.'**
  String get authCouldNotSendOtp;

  /// No description provided for @authTrustSecureTitle.
  ///
  /// In en, this message translates to:
  /// **'100% Secure'**
  String get authTrustSecureTitle;

  /// No description provided for @authTrustSecureSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your data is safe\nwith us'**
  String get authTrustSecureSubtitle;

  /// No description provided for @authTrustQuickTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick & Easy'**
  String get authTrustQuickTitle;

  /// No description provided for @authTrustQuickSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Get started in\njust seconds'**
  String get authTrustQuickSubtitle;

  /// No description provided for @authTrustLovedTitle.
  ///
  /// In en, this message translates to:
  /// **'Loved by Millions'**
  String get authTrustLovedTitle;

  /// No description provided for @authTrustLovedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Trusted by food\nlovers like you'**
  String get authTrustLovedSubtitle;

  /// No description provided for @authEnterMobileHint.
  ///
  /// In en, this message translates to:
  /// **'Enter 10-digit mobile number'**
  String get authEnterMobileHint;

  /// No description provided for @authEnter4DigitCode.
  ///
  /// In en, this message translates to:
  /// **'Please enter the 4-digit code'**
  String get authEnter4DigitCode;

  /// No description provided for @authInvalidOtp.
  ///
  /// In en, this message translates to:
  /// **'Invalid OTP. Please try again.'**
  String get authInvalidOtp;

  /// No description provided for @authCouldNotResendOtp.
  ///
  /// In en, this message translates to:
  /// **'Could not resend OTP.'**
  String get authCouldNotResendOtp;

  /// No description provided for @authNewOtpSent.
  ///
  /// In en, this message translates to:
  /// **'New OTP code sent to +91 {phone}'**
  String authNewOtpSent(String phone);

  /// No description provided for @authVerifyOtpTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify OTP 🔒'**
  String get authVerifyOtpTitle;

  /// No description provided for @authEnterCodeSentTo.
  ///
  /// In en, this message translates to:
  /// **'Enter the 4-digit code sent to +91 {phone}'**
  String authEnterCodeSentTo(String phone);

  /// No description provided for @authVerifyAndContinue.
  ///
  /// In en, this message translates to:
  /// **'Verify & Continue'**
  String get authVerifyAndContinue;

  /// No description provided for @authDidntReceiveOtp.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t receive OTP? '**
  String get authDidntReceiveOtp;

  /// No description provided for @authSending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get authSending;

  /// No description provided for @authResendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend in {seconds}s'**
  String authResendIn(int seconds);

  /// No description provided for @authResendOtp.
  ///
  /// In en, this message translates to:
  /// **'Resend OTP'**
  String get authResendOtp;

  /// No description provided for @authCouldNotSaveDetails.
  ///
  /// In en, this message translates to:
  /// **'Could not save your details.'**
  String get authCouldNotSaveDetails;

  /// No description provided for @authAlmostThere.
  ///
  /// In en, this message translates to:
  /// **'Almost there!'**
  String get authAlmostThere;

  /// No description provided for @authTellUsName.
  ///
  /// In en, this message translates to:
  /// **'Tell us what to call you so we can personalise your orders.'**
  String get authTellUsName;

  /// No description provided for @authFullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get authFullName;

  /// No description provided for @authFullNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Rahul'**
  String get authFullNameHint;

  /// No description provided for @authEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authEmail;

  /// No description provided for @authEmailHint.
  ///
  /// In en, this message translates to:
  /// **'Optional — for order receipts'**
  String get authEmailHint;

  /// No description provided for @chatTyping.
  ///
  /// In en, this message translates to:
  /// **'typing…'**
  String get chatTyping;

  /// No description provided for @chatNewMessages.
  ///
  /// In en, this message translates to:
  /// **'New Messages'**
  String get chatNewMessages;

  /// No description provided for @chatSayHello.
  ///
  /// In en, this message translates to:
  /// **'Say hello 👋'**
  String get chatSayHello;

  /// No description provided for @chatMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Message...'**
  String get chatMessageHint;

  /// No description provided for @chatCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Could not load messages. Pull down to retry.'**
  String get chatCouldNotLoad;

  /// No description provided for @chatCouldNotSend.
  ///
  /// In en, this message translates to:
  /// **'Could not send. Check your connection and try again.'**
  String get chatCouldNotSend;

  /// No description provided for @checkoutItemMissingRestaurant.
  ///
  /// In en, this message translates to:
  /// **'This item is missing its restaurant. Please re-add it to the cart.'**
  String get checkoutItemMissingRestaurant;

  /// No description provided for @checkoutCouldNotCalculateBill.
  ///
  /// In en, this message translates to:
  /// **'Could not calculate your bill.'**
  String get checkoutCouldNotCalculateBill;

  /// No description provided for @checkoutCartEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your cart is empty.'**
  String get checkoutCartEmpty;

  /// No description provided for @checkoutBillNotReady.
  ///
  /// In en, this message translates to:
  /// **'Bill not ready. Please try again.'**
  String get checkoutBillNotReady;

  /// No description provided for @checkoutPricesChanged.
  ///
  /// In en, this message translates to:
  /// **'Item prices changed. Please review before ordering.'**
  String get checkoutPricesChanged;

  /// No description provided for @checkoutCouldNotPlaceOrder.
  ///
  /// In en, this message translates to:
  /// **'Could not place your order. Please try again.'**
  String get checkoutCouldNotPlaceOrder;

  /// No description provided for @checkoutOrderPlacedCod.
  ///
  /// In en, this message translates to:
  /// **'Order placed with Cash on Delivery 🎉'**
  String get checkoutOrderPlacedCod;

  /// No description provided for @checkoutOrderPaidWallet.
  ///
  /// In en, this message translates to:
  /// **'Order paid successfully using Fudron Wallet 🎉'**
  String get checkoutOrderPaidWallet;

  /// No description provided for @commonInvalidWebUrl.
  ///
  /// In en, this message translates to:
  /// **'Invalid web page URL'**
  String get commonInvalidWebUrl;

  /// No description provided for @commonCouldNotLaunchBrowser.
  ///
  /// In en, this message translates to:
  /// **'Could not launch external browser.'**
  String get commonCouldNotLaunchBrowser;

  /// No description provided for @commonReload.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get commonReload;

  /// No description provided for @commonOpenInBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open in Browser'**
  String get commonOpenInBrowser;

  /// No description provided for @commonFailedToLoadPage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load page'**
  String get commonFailedToLoadPage;

  /// No description provided for @commonCheckInternet.
  ///
  /// In en, this message translates to:
  /// **'Please check your internet connection and try again.'**
  String get commonCheckInternet;

  /// No description provided for @commonTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get commonTryAgain;

  /// No description provided for @commonExitFudron.
  ///
  /// In en, this message translates to:
  /// **'Exit Fudron?'**
  String get commonExitFudron;

  /// No description provided for @commonExitConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to exit the app?'**
  String get commonExitConfirm;

  /// No description provided for @commonExit.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get commonExit;

  /// No description provided for @commonReadLess.
  ///
  /// In en, this message translates to:
  /// **'Read less'**
  String get commonReadLess;

  /// No description provided for @commonReadMore.
  ///
  /// In en, this message translates to:
  /// **'Read more'**
  String get commonReadMore;

  /// No description provided for @commonNoInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get commonNoInternet;

  /// No description provided for @commonClosedCaps.
  ///
  /// In en, this message translates to:
  /// **'CLOSED'**
  String get commonClosedCaps;

  /// No description provided for @commonClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get commonClosed;

  /// No description provided for @favoritesRestaurantsTab.
  ///
  /// In en, this message translates to:
  /// **'Restaurants ({count})'**
  String favoritesRestaurantsTab(int count);

  /// No description provided for @favoritesDishesTab.
  ///
  /// In en, this message translates to:
  /// **'Dishes ({count})'**
  String favoritesDishesTab(int count);

  /// No description provided for @favoritesNoRestaurants.
  ///
  /// In en, this message translates to:
  /// **'No favorite restaurants'**
  String get favoritesNoRestaurants;

  /// No description provided for @favoritesNoRestaurantsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on any restaurant to save it here for quick access later.'**
  String get favoritesNoRestaurantsSubtitle;

  /// No description provided for @favoritesNoDishes.
  ///
  /// In en, this message translates to:
  /// **'No favorite dishes'**
  String get favoritesNoDishes;

  /// No description provided for @favoritesNoDishesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on any food item to save it here for fast ordering.'**
  String get favoritesNoDishesSubtitle;

  /// No description provided for @favoritesTitle.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favoritesTitle;

  /// No description provided for @favoritesYourSaved.
  ///
  /// In en, this message translates to:
  /// **'Your saved favorites'**
  String get favoritesYourSaved;

  /// No description provided for @favoritesQuickReorders.
  ///
  /// In en, this message translates to:
  /// **'Quick re-orders made easy'**
  String get favoritesQuickReorders;

  /// No description provided for @favoritesEverythingYouLove.
  ///
  /// In en, this message translates to:
  /// **'Everything you love, all in one place.'**
  String get favoritesEverythingYouLove;

  /// No description provided for @locationAllowAccess.
  ///
  /// In en, this message translates to:
  /// **'Allow location access'**
  String get locationAllowAccess;

  /// No description provided for @locationTapToSeeNearby.
  ///
  /// In en, this message translates to:
  /// **'Tap to see restaurants near you'**
  String get locationTapToSeeNearby;

  /// No description provided for @locationOffForFudron.
  ///
  /// In en, this message translates to:
  /// **'Location is off for Fudron'**
  String get locationOffForFudron;

  /// No description provided for @locationTapToOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Tap to open settings'**
  String get locationTapToOpenSettings;

  /// No description provided for @locationTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on location'**
  String get locationTurnOn;

  /// No description provided for @locationTapToOpenLocationSettings.
  ///
  /// In en, this message translates to:
  /// **'Tap to open location settings'**
  String get locationTapToOpenLocationSettings;

  /// No description provided for @locationCouldNotFindYou.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t find you'**
  String get locationCouldNotFindYou;

  /// No description provided for @locationTapToTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Tap to try again'**
  String get locationTapToTryAgain;

  /// No description provided for @locationLocatingYou.
  ///
  /// In en, this message translates to:
  /// **'Locating you…'**
  String get locationLocatingYou;

  /// No description provided for @locationFetchingCurrent.
  ///
  /// In en, this message translates to:
  /// **'Fetching your current location'**
  String get locationFetchingCurrent;

  /// No description provided for @locationCurrentLocation.
  ///
  /// In en, this message translates to:
  /// **'Current location'**
  String get locationCurrentLocation;

  /// No description provided for @locationYourCurrentLocation.
  ///
  /// In en, this message translates to:
  /// **'Your current location'**
  String get locationYourCurrentLocation;

  /// No description provided for @addressSelectDeliveryAddress.
  ///
  /// In en, this message translates to:
  /// **'Select delivery address'**
  String get addressSelectDeliveryAddress;

  /// No description provided for @addressUseCurrentLocationLower.
  ///
  /// In en, this message translates to:
  /// **'Use current location'**
  String get addressUseCurrentLocationLower;

  /// No description provided for @addressSavedAddressesCaps.
  ///
  /// In en, this message translates to:
  /// **'SAVED ADDRESSES'**
  String get addressSavedAddressesCaps;

  /// No description provided for @addressNoSavedAddresses.
  ///
  /// In en, this message translates to:
  /// **'You have no saved addresses yet.'**
  String get addressNoSavedAddresses;

  /// No description provided for @addressAddNewAddress.
  ///
  /// In en, this message translates to:
  /// **'Add new address'**
  String get addressAddNewAddress;

  /// No description provided for @addressNoLongerAvailable.
  ///
  /// In en, this message translates to:
  /// **'That address is no longer available.'**
  String get addressNoLongerAvailable;

  /// No description provided for @commonSomethingWentWrongTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get commonSomethingWentWrongTryAgain;

  /// No description provided for @navSupport.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get navSupport;

  /// No description provided for @navWebView.
  ///
  /// In en, this message translates to:
  /// **'Web View'**
  String get navWebView;

  /// No description provided for @themeColorFudron.
  ///
  /// In en, this message translates to:
  /// **'Fudron Theme'**
  String get themeColorFudron;

  /// No description provided for @themeColorOrange.
  ///
  /// In en, this message translates to:
  /// **'Orange'**
  String get themeColorOrange;

  /// No description provided for @themeColorCoral.
  ///
  /// In en, this message translates to:
  /// **'Coral'**
  String get themeColorCoral;

  /// No description provided for @themeColorGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get themeColorGreen;

  /// No description provided for @themeColorBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get themeColorBlue;

  /// No description provided for @themeColorPurple.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get themeColorPurple;

  /// No description provided for @cartAddAddressToSeeFee.
  ///
  /// In en, this message translates to:
  /// **'Add a delivery address to see the delivery fee and place your order'**
  String get cartAddAddressToSeeFee;

  /// No description provided for @cartAddCaps.
  ///
  /// In en, this message translates to:
  /// **'+ ADD'**
  String get cartAddCaps;

  /// No description provided for @cartAddNewAddress.
  ///
  /// In en, this message translates to:
  /// **'Add new Address'**
  String get cartAddNewAddress;

  /// No description provided for @cartAddOns.
  ///
  /// In en, this message translates to:
  /// **'Add-ons:'**
  String get cartAddOns;

  /// No description provided for @cartAddressDeleted.
  ///
  /// In en, this message translates to:
  /// **'\"{title}\" deleted'**
  String cartAddressDeleted(String title);

  /// No description provided for @cartApplyCaps.
  ///
  /// In en, this message translates to:
  /// **'APPLY'**
  String get cartApplyCaps;

  /// No description provided for @cartApplyCoupon.
  ///
  /// In en, this message translates to:
  /// **'Apply Coupon'**
  String get cartApplyCoupon;

  /// No description provided for @cartAvailableBalance.
  ///
  /// In en, this message translates to:
  /// **'Available balance: ₹{amount}'**
  String cartAvailableBalance(String amount);

  /// No description provided for @cartCancellationPolicyBody.
  ///
  /// In en, this message translates to:
  /// **'Please double-check your order and address details.'**
  String get cartCancellationPolicyBody;

  /// No description provided for @cartChangeCaps.
  ///
  /// In en, this message translates to:
  /// **'CHANGE'**
  String get cartChangeCaps;

  /// No description provided for @cartChooseDeliveryAddress.
  ///
  /// In en, this message translates to:
  /// **'Choose a delivery address'**
  String get cartChooseDeliveryAddress;

  /// No description provided for @cartCodNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'Cash on delivery is not available for this order'**
  String get cartCodNotAvailable;

  /// No description provided for @cartCodNotAvailableAbove.
  ///
  /// In en, this message translates to:
  /// **'Not available for orders above ₹{limit}'**
  String cartCodNotAvailableAbove(String limit);

  /// No description provided for @cartCompleteYourMeal.
  ///
  /// In en, this message translates to:
  /// **'Complete your meal with'**
  String get cartCompleteYourMeal;

  /// No description provided for @cartCouldNotLoadCoupons.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load coupons.'**
  String get cartCouldNotLoadCoupons;

  /// No description provided for @cartCouldNotUseAddress.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t use that address. Please try again.'**
  String get cartCouldNotUseAddress;

  /// No description provided for @cartCouponAppliedSaved.
  ///
  /// In en, this message translates to:
  /// **'{code} applied · You saved ₹{amount}'**
  String cartCouponAppliedSaved(String code, String amount);

  /// No description provided for @cartCouponAppliedToast.
  ///
  /// In en, this message translates to:
  /// **'Coupon {code} applied! You saved ₹{amount}'**
  String cartCouponAppliedToast(String code, String amount);

  /// No description provided for @cartCouponNotApplicable.
  ///
  /// In en, this message translates to:
  /// **'This coupon is not applicable to your order.'**
  String get cartCouponNotApplicable;

  /// No description provided for @cartCouponRemoved.
  ///
  /// In en, this message translates to:
  /// **'Coupon removed'**
  String get cartCouponRemoved;

  /// No description provided for @cartDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get cartDelete;

  /// No description provided for @cartDeleteAddress.
  ///
  /// In en, this message translates to:
  /// **'Delete Address'**
  String get cartDeleteAddress;

  /// No description provided for @cartDeleteAddressConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{title}\"?'**
  String cartDeleteAddressConfirm(String title);

  /// No description provided for @cartDeleteAddressTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete address'**
  String get cartDeleteAddressTooltip;

  /// No description provided for @cartDeliveryAddress.
  ///
  /// In en, this message translates to:
  /// **'Delivery Address'**
  String get cartDeliveryAddress;

  /// No description provided for @cartEnterCouponCode.
  ///
  /// In en, this message translates to:
  /// **'Enter coupon code'**
  String get cartEnterCouponCode;

  /// No description provided for @cartFudronWalletAmount.
  ///
  /// In en, this message translates to:
  /// **'Fudron Wallet (₹{amount})'**
  String cartFudronWalletAmount(String amount);

  /// No description provided for @cartInstant.
  ///
  /// In en, this message translates to:
  /// **'INSTANT'**
  String get cartInstant;

  /// No description provided for @cartLowBalance.
  ///
  /// In en, this message translates to:
  /// **'LOW BALANCE'**
  String get cartLowBalance;

  /// No description provided for @cartMinOrder.
  ///
  /// In en, this message translates to:
  /// **'Min order ₹{amount}'**
  String cartMinOrder(String amount);

  /// No description provided for @cartNoAddressYet.
  ///
  /// In en, this message translates to:
  /// **'No address added yet'**
  String get cartNoAddressYet;

  /// No description provided for @cartNoEligibleCoupon.
  ///
  /// In en, this message translates to:
  /// **'No eligible coupon found.'**
  String get cartNoEligibleCoupon;

  /// No description provided for @cartNoSavedAddresses.
  ///
  /// In en, this message translates to:
  /// **'No saved addresses yet. Add one to continue.'**
  String get cartNoSavedAddresses;

  /// No description provided for @cartOnlinePaymentShort.
  ///
  /// In en, this message translates to:
  /// **'Online Payment (UPI/Cards)'**
  String get cartOnlinePaymentShort;

  /// No description provided for @cartOrderingPaused.
  ///
  /// In en, this message translates to:
  /// **'{closedLabel}. Ordering is paused until it reopens.'**
  String cartOrderingPaused(String closedLabel);

  /// No description provided for @cartPayWithWallet.
  ///
  /// In en, this message translates to:
  /// **'PAY WITH WALLET (₹{amount})'**
  String cartPayWithWallet(String amount);

  /// No description provided for @cartPaymentOffersMore.
  ///
  /// In en, this message translates to:
  /// **'Payment offers & more'**
  String get cartPaymentOffersMore;

  /// No description provided for @cartPlaceCodOrder.
  ///
  /// In en, this message translates to:
  /// **'PLACE COD ORDER (₹{amount})'**
  String cartPlaceCodOrder(String amount);

  /// No description provided for @cartProceedToPaymentAmount.
  ///
  /// In en, this message translates to:
  /// **'PROCEED TO PAYMENT (₹{amount})'**
  String cartProceedToPaymentAmount(String amount);

  /// No description provided for @cartRemoveCaps.
  ///
  /// In en, this message translates to:
  /// **'REMOVE'**
  String get cartRemoveCaps;

  /// No description provided for @cartReplaceCartButton.
  ///
  /// In en, this message translates to:
  /// **'Replace Cart'**
  String get cartReplaceCartButton;

  /// No description provided for @cartReplaceCartMessage.
  ///
  /// In en, this message translates to:
  /// **'Your cart contains items from another restaurant.\n\nWould you like to clear your current cart and add items from this restaurant instead?'**
  String get cartReplaceCartMessage;

  /// No description provided for @cartSelectDeliveryAddress.
  ///
  /// In en, this message translates to:
  /// **'Select a delivery address'**
  String get cartSelectDeliveryAddress;

  /// No description provided for @cartSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get cartSelected;

  /// No description provided for @cartToPay.
  ///
  /// In en, this message translates to:
  /// **'To Pay  ₹{amount}'**
  String cartToPay(String amount);

  /// No description provided for @cartTryAgainCaps.
  ///
  /// In en, this message translates to:
  /// **'TRY AGAIN'**
  String get cartTryAgainCaps;

  /// No description provided for @cartVariant.
  ///
  /// In en, this message translates to:
  /// **'Variant: {variant}'**
  String cartVariant(String variant);

  /// No description provided for @homeAdBadge.
  ///
  /// In en, this message translates to:
  /// **'AD'**
  String get homeAdBadge;

  /// No description provided for @homeAdOpenSemantics.
  ///
  /// In en, this message translates to:
  /// **'Ad: open {name}'**
  String homeAdOpenSemantics(String name);

  /// No description provided for @homeAdRestaurantFallback.
  ///
  /// In en, this message translates to:
  /// **'restaurant'**
  String get homeAdRestaurantFallback;

  /// No description provided for @homeAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get homeAdd;

  /// No description provided for @homeAllCuisines.
  ///
  /// In en, this message translates to:
  /// **'All Cuisines'**
  String get homeAllCuisines;

  /// No description provided for @homeChangeAddress.
  ///
  /// In en, this message translates to:
  /// **'Change Address'**
  String get homeChangeAddress;

  /// No description provided for @homeCheckConnectionLocation.
  ///
  /// In en, this message translates to:
  /// **'Please check your connection and location settings and try again.'**
  String get homeCheckConnectionLocation;

  /// No description provided for @homeClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get homeClosed;

  /// No description provided for @homeClosedNow.
  ///
  /// In en, this message translates to:
  /// **'Closed now'**
  String get homeClosedNow;

  /// No description provided for @homeCouldNotLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Could not load more.'**
  String get homeCouldNotLoadMore;

  /// No description provided for @homeCouldNotLoadNearby.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load nearby restaurants'**
  String get homeCouldNotLoadNearby;

  /// No description provided for @homeCouldNotLoadRestaurants.
  ///
  /// In en, this message translates to:
  /// **'Could not load restaurants.'**
  String get homeCouldNotLoadRestaurants;

  /// No description provided for @homeDeliveryFeeLower.
  ///
  /// In en, this message translates to:
  /// **'₹{amount} delivery'**
  String homeDeliveryFeeLower(String amount);

  /// No description provided for @homeFindRestaurantsOnMap.
  ///
  /// In en, this message translates to:
  /// **'Find Restaurants on Map'**
  String get homeFindRestaurantsOnMap;

  /// No description provided for @homeFreeDelivery.
  ///
  /// In en, this message translates to:
  /// **'Free Delivery'**
  String get homeFreeDelivery;

  /// No description provided for @homeMapCardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Explore nearby restaurants, check distance & order'**
  String get homeMapCardSubtitle;

  /// No description provided for @homeMealsAt99.
  ///
  /// In en, this message translates to:
  /// **'Meals at ₹99'**
  String get homeMealsAt99;

  /// No description provided for @homeMustTry.
  ///
  /// In en, this message translates to:
  /// **'Must Try • '**
  String get homeMustTry;

  /// No description provided for @homeNearbyRestaurantsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} nearby\nrestaurant} other{{count} nearby\nrestaurants}}'**
  String homeNearbyRestaurantsCount(int count);

  /// No description provided for @homeNewBadge.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get homeNewBadge;

  /// No description provided for @homeNoCuisineRestaurantsNearby.
  ///
  /// In en, this message translates to:
  /// **'No {cuisine} restaurants nearby right now'**
  String homeNoCuisineRestaurantsNearby(String cuisine);

  /// No description provided for @homeNoRestaurantLocations.
  ///
  /// In en, this message translates to:
  /// **'No restaurant locations available right now'**
  String get homeNoRestaurantLocations;

  /// No description provided for @homeNoRestaurantsNearby.
  ///
  /// In en, this message translates to:
  /// **'No restaurants nearby'**
  String get homeNoRestaurantsNearby;

  /// No description provided for @homeNoRestaurantsNearbyBody.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find any restaurants delivering to your current location. Try changing your delivery address or check back later.'**
  String get homeNoRestaurantsNearbyBody;

  /// No description provided for @homeNoRestaurantsNearbyNow.
  ///
  /// In en, this message translates to:
  /// **'No restaurants nearby right now'**
  String get homeNoRestaurantsNearbyNow;

  /// No description provided for @homeOpenMapView.
  ///
  /// In en, this message translates to:
  /// **'Open Map View'**
  String get homeOpenMapView;

  /// No description provided for @homePopularCuisines.
  ///
  /// In en, this message translates to:
  /// **'Popular Cuisines'**
  String get homePopularCuisines;

  /// No description provided for @homePriceForOne.
  ///
  /// In en, this message translates to:
  /// **'₹{amount} for one'**
  String homePriceForOne(String amount);

  /// No description provided for @homeQuickDeliveryCaps.
  ///
  /// In en, this message translates to:
  /// **'QUICK DELIVERY'**
  String get homeQuickDeliveryCaps;

  /// No description provided for @homeRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get homeRefresh;

  /// No description provided for @homeRestaurantsNearYouTitle.
  ///
  /// In en, this message translates to:
  /// **'Restaurants near you'**
  String get homeRestaurantsNearYouTitle;

  /// No description provided for @homeTopRestaurants.
  ///
  /// In en, this message translates to:
  /// **'Top Restaurants'**
  String get homeTopRestaurants;

  /// No description provided for @homeTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get homeTryAgain;

  /// No description provided for @homeUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get homeUnavailable;

  /// No description provided for @navAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get navAccount;

  /// No description provided for @navOffers.
  ///
  /// In en, this message translates to:
  /// **'Offers'**
  String get navOffers;

  /// No description provided for @notificationsAllCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'You\'re all caught up! 🎉'**
  String get notificationsAllCaughtUp;

  /// No description provided for @notificationsClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear All'**
  String get notificationsClearAll;

  /// No description provided for @notificationsCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Could not load notifications'**
  String get notificationsCouldNotLoad;

  /// No description provided for @notificationsCouldNotLoadDot.
  ///
  /// In en, this message translates to:
  /// **'Could not load notifications.'**
  String get notificationsCouldNotLoadDot;

  /// No description provided for @notificationsCouldNotLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Could not load more.'**
  String get notificationsCouldNotLoadMore;

  /// No description provided for @notificationsEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'No notifications at this time. Check back later for updates.'**
  String get notificationsEmptySubtitle;

  /// No description provided for @notificationsHeaderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Stay updated with your orders & offers'**
  String get notificationsHeaderSubtitle;

  /// No description provided for @notificationsLoginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Please log in to receive updates on your orders and exclusive offers.'**
  String get notificationsLoginSubtitle;

  /// No description provided for @notificationsLoginTitle.
  ///
  /// In en, this message translates to:
  /// **'Login to View Notifications'**
  String get notificationsLoginTitle;

  /// No description provided for @notificationsLoginToContinue.
  ///
  /// In en, this message translates to:
  /// **'LOG IN TO CONTINUE'**
  String get notificationsLoginToContinue;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @offersCheckBackSoon.
  ///
  /// In en, this message translates to:
  /// **'Check back soon for new deals and coupons.'**
  String get offersCheckBackSoon;

  /// No description provided for @offersCheckConnection.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get offersCheckConnection;

  /// No description provided for @offersCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code {code} copied'**
  String offersCodeCopied(String code);

  /// No description provided for @offersCopy.
  ///
  /// In en, this message translates to:
  /// **'COPY'**
  String get offersCopy;

  /// No description provided for @offersCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load offers'**
  String get offersCouldNotLoad;

  /// No description provided for @offersFirstOrderOnly.
  ///
  /// In en, this message translates to:
  /// **'First order only'**
  String get offersFirstOrderOnly;

  /// No description provided for @offersMinOrder.
  ///
  /// In en, this message translates to:
  /// **'Min order {amount}'**
  String offersMinOrder(String amount);

  /// No description provided for @offersNoneNow.
  ///
  /// In en, this message translates to:
  /// **'There are no offers right now'**
  String get offersNoneNow;

  /// No description provided for @offersOff.
  ///
  /// In en, this message translates to:
  /// **'OFF'**
  String get offersOff;

  /// No description provided for @offersTitle.
  ///
  /// In en, this message translates to:
  /// **'Offers'**
  String get offersTitle;

  /// No description provided for @offersTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get offersTryAgain;

  /// No description provided for @offersUpToOff.
  ///
  /// In en, this message translates to:
  /// **'Up to {amount} off'**
  String offersUpToOff(String amount);

  /// No description provided for @offersValidTill.
  ///
  /// In en, this message translates to:
  /// **'Valid till {date}'**
  String offersValidTill(String date);

  /// No description provided for @searchAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get searchAdd;

  /// No description provided for @searchAddedToCart.
  ///
  /// In en, this message translates to:
  /// **'Added \"{name}\" to cart!'**
  String searchAddedToCart(String name);

  /// No description provided for @searchBadgeDish.
  ///
  /// In en, this message translates to:
  /// **'Dish'**
  String get searchBadgeDish;

  /// No description provided for @searchBadgeRestaurant.
  ///
  /// In en, this message translates to:
  /// **'Restaurant'**
  String get searchBadgeRestaurant;

  /// No description provided for @searchClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear All'**
  String get searchClearAll;

  /// No description provided for @searchDeliveryFee.
  ///
  /// In en, this message translates to:
  /// **'₹{amount} Delivery'**
  String searchDeliveryFee(String amount);

  /// No description provided for @searchFailed.
  ///
  /// In en, this message translates to:
  /// **'Search failed.'**
  String get searchFailed;

  /// No description provided for @searchFreeDelivery.
  ///
  /// In en, this message translates to:
  /// **'Free Delivery'**
  String get searchFreeDelivery;

  /// No description provided for @searchHintHome.
  ///
  /// In en, this message translates to:
  /// **'Search \"Burger\", \"Pizza\", \"Fudron\"...'**
  String get searchHintHome;

  /// No description provided for @searchHintQuickDelivery.
  ///
  /// In en, this message translates to:
  /// **'Search Quick Delivery deals, dishes...'**
  String get searchHintQuickDelivery;

  /// No description provided for @searchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No results found'**
  String get searchNoResults;

  /// No description provided for @searchNoResultsBody.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find any matches for \"{query}\". Try searching for another food item or restaurant.'**
  String searchNoResultsBody(String query);

  /// No description provided for @searchPopularKeywords.
  ///
  /// In en, this message translates to:
  /// **'Popular Keywords'**
  String get searchPopularKeywords;

  /// No description provided for @searchRecentSearches.
  ///
  /// In en, this message translates to:
  /// **'Recent Searches'**
  String get searchRecentSearches;

  /// No description provided for @searchResults.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get searchResults;

  /// No description provided for @searchShowingResults.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Showing 1 result for } other{Showing {count} results for }}'**
  String searchShowingResults(int count);

  /// No description provided for @searchTabDishes.
  ///
  /// In en, this message translates to:
  /// **'Dishes'**
  String get searchTabDishes;

  /// No description provided for @searchTabQuickDelivery.
  ///
  /// In en, this message translates to:
  /// **'Quick Delivery'**
  String get searchTabQuickDelivery;

  /// No description provided for @searchTabRestaurants.
  ///
  /// In en, this message translates to:
  /// **'Restaurants'**
  String get searchTabRestaurants;

  /// No description provided for @searchVeg.
  ///
  /// In en, this message translates to:
  /// **'Veg'**
  String get searchVeg;

  /// No description provided for @voiceListening.
  ///
  /// In en, this message translates to:
  /// **'Listening...'**
  String get voiceListening;

  /// No description provided for @voiceOrTapQuickQuery.
  ///
  /// In en, this message translates to:
  /// **'Or tap a quick search query:'**
  String get voiceOrTapQuickQuery;

  /// No description provided for @voiceProcessing.
  ///
  /// In en, this message translates to:
  /// **'Processing...'**
  String get voiceProcessing;

  /// No description provided for @voiceRecognized.
  ///
  /// In en, this message translates to:
  /// **'Recognized!'**
  String get voiceRecognized;

  /// No description provided for @voiceSaySomething.
  ///
  /// In en, this message translates to:
  /// **'Say something like \"Burger\", \"Pizza\", or \"KFC\"'**
  String get voiceSaySomething;

  /// No description provided for @voiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Voice Search Unavailable'**
  String get voiceUnavailable;

  /// No description provided for @orderAddOns.
  ///
  /// In en, this message translates to:
  /// **'Add-ons'**
  String get orderAddOns;

  /// No description provided for @orderAllConversationThreads.
  ///
  /// In en, this message translates to:
  /// **'ALL CONVERSATION THREADS'**
  String get orderAllConversationThreads;

  /// No description provided for @orderBillDetailsCaps.
  ///
  /// In en, this message translates to:
  /// **'BILL DETAILS'**
  String get orderBillDetailsCaps;

  /// No description provided for @orderBillTotal.
  ///
  /// In en, this message translates to:
  /// **'Bill Total'**
  String get orderBillTotal;

  /// No description provided for @orderByPartner.
  ///
  /// In en, this message translates to:
  /// **'by {name}'**
  String orderByPartner(String name);

  /// No description provided for @orderCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get orderCall;

  /// No description provided for @orderCancelledAutomatically.
  ///
  /// In en, this message translates to:
  /// **'This order was cancelled automatically'**
  String get orderCancelledAutomatically;

  /// No description provided for @orderCancelledByRestaurantFull.
  ///
  /// In en, this message translates to:
  /// **'The restaurant cancelled this order'**
  String get orderCancelledByRestaurantFull;

  /// No description provided for @orderCancelledBySupportFull.
  ///
  /// In en, this message translates to:
  /// **'Fudron support cancelled this order'**
  String get orderCancelledBySupportFull;

  /// No description provided for @orderCancelledByYouFull.
  ///
  /// In en, this message translates to:
  /// **'You cancelled this order'**
  String get orderCancelledByYouFull;

  /// No description provided for @orderCancelledTitle.
  ///
  /// In en, this message translates to:
  /// **'Order cancelled'**
  String get orderCancelledTitle;

  /// No description provided for @orderCardStatusAccepted.
  ///
  /// In en, this message translates to:
  /// **'Order Accepted'**
  String get orderCardStatusAccepted;

  /// No description provided for @orderCardStatusOnTheWay.
  ///
  /// In en, this message translates to:
  /// **'On The Way'**
  String get orderCardStatusOnTheWay;

  /// No description provided for @orderCardStatusPlaced.
  ///
  /// In en, this message translates to:
  /// **'Order Placed'**
  String get orderCardStatusPlaced;

  /// No description provided for @orderCardStatusPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing'**
  String get orderCardStatusPreparing;

  /// No description provided for @orderCardStatusReadyForPickup.
  ///
  /// In en, this message translates to:
  /// **'Ready for Pickup'**
  String get orderCardStatusReadyForPickup;

  /// No description provided for @orderCardStatusRiderAtRestaurant.
  ///
  /// In en, this message translates to:
  /// **'Rider at Restaurant'**
  String get orderCardStatusRiderAtRestaurant;

  /// No description provided for @orderChatWithDeliveryPartner.
  ///
  /// In en, this message translates to:
  /// **'Chat with delivery partner'**
  String get orderChatWithDeliveryPartner;

  /// No description provided for @orderCouldNotCancel.
  ///
  /// In en, this message translates to:
  /// **'Could not cancel this order.'**
  String get orderCouldNotCancel;

  /// No description provided for @orderCouldNotLoadMoreOrders.
  ///
  /// In en, this message translates to:
  /// **'Could not load more orders.'**
  String get orderCouldNotLoadMoreOrders;

  /// No description provided for @orderCouldNotLoadOrders.
  ///
  /// In en, this message translates to:
  /// **'Could not load your orders.'**
  String get orderCouldNotLoadOrders;

  /// No description provided for @orderCouldNotSubmitRating.
  ///
  /// In en, this message translates to:
  /// **'Could not submit your rating.'**
  String get orderCouldNotSubmitRating;

  /// No description provided for @orderDeliveredLabel.
  ///
  /// In en, this message translates to:
  /// **'Order delivered'**
  String get orderDeliveredLabel;

  /// No description provided for @orderDeliveryAddressTitle.
  ///
  /// In en, this message translates to:
  /// **'Delivery Address'**
  String get orderDeliveryAddressTitle;

  /// No description provided for @orderDeliveryDetails.
  ///
  /// In en, this message translates to:
  /// **'Delivery Details'**
  String get orderDeliveryDetails;

  /// No description provided for @orderDiscountApplied.
  ///
  /// In en, this message translates to:
  /// **'Discount Applied'**
  String get orderDiscountApplied;

  /// No description provided for @orderFoodBeingPrepared.
  ///
  /// In en, this message translates to:
  /// **'Your food is being prepared'**
  String get orderFoodBeingPrepared;

  /// No description provided for @orderFoodOrder.
  ///
  /// In en, this message translates to:
  /// **'Food Order'**
  String get orderFoodOrder;

  /// No description provided for @orderHelpCaps.
  ///
  /// In en, this message translates to:
  /// **'HELP'**
  String get orderHelpCaps;

  /// No description provided for @orderIdTitle.
  ///
  /// In en, this message translates to:
  /// **'Order ID'**
  String get orderIdTitle;

  /// No description provided for @orderItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 Item} other{{count} Items}}'**
  String orderItemsCount(int count);

  /// No description provided for @orderItemsOrdered.
  ///
  /// In en, this message translates to:
  /// **'Items Ordered'**
  String get orderItemsOrdered;

  /// No description provided for @orderLandmark.
  ///
  /// In en, this message translates to:
  /// **'Landmark: {landmark}'**
  String orderLandmark(String landmark);

  /// No description provided for @orderNumberCaps.
  ///
  /// In en, this message translates to:
  /// **'ORDER #{number}'**
  String orderNumberCaps(String number);

  /// No description provided for @orderNumberTitle.
  ///
  /// In en, this message translates to:
  /// **'Order #{number}'**
  String orderNumberTitle(String number);

  /// No description provided for @orderPaidViaMethod.
  ///
  /// In en, this message translates to:
  /// **'Paid Via {method}'**
  String orderPaidViaMethod(String method);

  /// No description provided for @orderPaidViaOnline.
  ///
  /// In en, this message translates to:
  /// **'Paid Via Online'**
  String get orderPaidViaOnline;

  /// No description provided for @orderPayCashOnDelivery.
  ///
  /// In en, this message translates to:
  /// **'Cash on Delivery'**
  String get orderPayCashOnDelivery;

  /// No description provided for @orderPayOnDeliveryQr.
  ///
  /// In en, this message translates to:
  /// **'Pay on delivery (QR)'**
  String get orderPayOnDeliveryQr;

  /// No description provided for @orderPayUpiCard.
  ///
  /// In en, this message translates to:
  /// **'UPI / Card'**
  String get orderPayUpiCard;

  /// No description provided for @orderPaymentDetails.
  ///
  /// In en, this message translates to:
  /// **'Payment Details'**
  String get orderPaymentDetails;

  /// No description provided for @orderPaymentLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get orderPaymentLabel;

  /// No description provided for @orderPaymentMethod.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get orderPaymentMethod;

  /// No description provided for @orderPaymentStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get orderPaymentStatus;

  /// No description provided for @orderPaymentTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get orderPaymentTime;

  /// No description provided for @orderPlacedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Your order was placed successfully.'**
  String get orderPlacedSuccessfully;

  /// No description provided for @orderPlatformFeeWithGst.
  ///
  /// In en, this message translates to:
  /// **'Platform fee with GST'**
  String get orderPlatformFeeWithGst;

  /// No description provided for @orderQty.
  ///
  /// In en, this message translates to:
  /// **'Qty: {quantity}'**
  String orderQty(int quantity);

  /// No description provided for @orderRatingNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get orderRatingNew;

  /// No description provided for @orderReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get orderReasonLabel;

  /// No description provided for @orderReasonNotGiven.
  ///
  /// In en, this message translates to:
  /// **'No reason was given.'**
  String get orderReasonNotGiven;

  /// No description provided for @orderReasonRestaurantNoResponse.
  ///
  /// In en, this message translates to:
  /// **'The restaurant did not respond in time, so the order was cancelled.'**
  String get orderReasonRestaurantNoResponse;

  /// No description provided for @orderReasonRestaurantUnable.
  ///
  /// In en, this message translates to:
  /// **'The restaurant was unable to accept this order.'**
  String get orderReasonRestaurantUnable;

  /// No description provided for @orderRefundAmount.
  ///
  /// In en, this message translates to:
  /// **'Refund Amount'**
  String get orderRefundAmount;

  /// No description provided for @orderRefundLineFailed.
  ///
  /// In en, this message translates to:
  /// **'Refund of {amount} failed. Please contact support from Need help.'**
  String orderRefundLineFailed(String amount);

  /// No description provided for @orderRefundLinePending.
  ///
  /// In en, this message translates to:
  /// **'Refund of {amount} is in progress.'**
  String orderRefundLinePending(String amount);

  /// No description provided for @orderRefundLineProcessed.
  ///
  /// In en, this message translates to:
  /// **'{amount} has been refunded to your original payment method.'**
  String orderRefundLineProcessed(String amount);

  /// No description provided for @orderRefundLineWillStart.
  ///
  /// In en, this message translates to:
  /// **'Refund of {amount} will be started to your original payment method.'**
  String orderRefundLineWillStart(String amount);

  /// No description provided for @orderRefundStatus.
  ///
  /// In en, this message translates to:
  /// **'Refund Status'**
  String get orderRefundStatus;

  /// No description provided for @orderRestaurantClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get orderRestaurantClosed;

  /// No description provided for @orderRestaurantLabel.
  ///
  /// In en, this message translates to:
  /// **'Restaurant'**
  String get orderRestaurantLabel;

  /// No description provided for @orderRestaurantOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get orderRestaurantOpen;

  /// No description provided for @orderRestaurantPackaging.
  ///
  /// In en, this message translates to:
  /// **'Restaurant Packaging'**
  String get orderRestaurantPackaging;

  /// No description provided for @orderSomethingElse.
  ///
  /// In en, this message translates to:
  /// **'Order something else'**
  String get orderSomethingElse;

  /// No description provided for @orderStatusWithValue.
  ///
  /// In en, this message translates to:
  /// **'Order status: {status}'**
  String orderStatusWithValue(String status);

  /// No description provided for @orderSubAwaitingRestaurant.
  ///
  /// In en, this message translates to:
  /// **'Waiting for restaurant to confirm.'**
  String get orderSubAwaitingRestaurant;

  /// No description provided for @orderSubCancelled.
  ///
  /// In en, this message translates to:
  /// **'Your order has been cancelled.'**
  String get orderSubCancelled;

  /// No description provided for @orderSubDelivered.
  ///
  /// In en, this message translates to:
  /// **'Your order was delivered successfully.'**
  String get orderSubDelivered;

  /// No description provided for @orderSubPreparing.
  ///
  /// In en, this message translates to:
  /// **'The restaurant is preparing your food.'**
  String get orderSubPreparing;

  /// No description provided for @orderSubProcessing.
  ///
  /// In en, this message translates to:
  /// **'We are processing your order.'**
  String get orderSubProcessing;

  /// No description provided for @orderSubRefundInitiated.
  ///
  /// In en, this message translates to:
  /// **'Refund has been initiated.'**
  String get orderSubRefundInitiated;

  /// No description provided for @orderSubRefundProcessed.
  ///
  /// In en, this message translates to:
  /// **'Refund has been processed.'**
  String get orderSubRefundProcessed;

  /// No description provided for @orderSubRiderOnTheWay.
  ///
  /// In en, this message translates to:
  /// **'Rider is on the way to your location.'**
  String get orderSubRiderOnTheWay;

  /// No description provided for @orderSupport.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get orderSupport;

  /// No description provided for @orderSupportConversation.
  ///
  /// In en, this message translates to:
  /// **'Support conversation'**
  String get orderSupportConversation;

  /// No description provided for @orderTotalLabel.
  ///
  /// In en, this message translates to:
  /// **'Order total'**
  String get orderTotalLabel;

  /// No description provided for @orderTransactionId.
  ///
  /// In en, this message translates to:
  /// **'Transaction ID'**
  String get orderTransactionId;

  /// No description provided for @orderViewMenu.
  ///
  /// In en, this message translates to:
  /// **'View menu'**
  String get orderViewMenu;

  /// No description provided for @orderViewOrderDetails.
  ///
  /// In en, this message translates to:
  /// **'View order details'**
  String get orderViewOrderDetails;

  /// No description provided for @orderWaitingForRestaurantConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Waiting for restaurant confirmation...'**
  String get orderWaitingForRestaurantConfirmation;

  /// No description provided for @orderWasCancelled.
  ///
  /// In en, this message translates to:
  /// **'This order was cancelled'**
  String get orderWasCancelled;

  /// No description provided for @orderYourOrderCaps.
  ///
  /// In en, this message translates to:
  /// **'YOUR ORDER'**
  String get orderYourOrderCaps;

  /// No description provided for @paymentStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get paymentStatusFailed;

  /// No description provided for @paymentStatusPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paymentStatusPaid;

  /// No description provided for @paymentStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get paymentStatusPending;

  /// No description provided for @paymentStatusRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get paymentStatusRefunded;

  /// No description provided for @trackingAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get trackingAddress;

  /// No description provided for @trackingCallRestaurant.
  ///
  /// In en, this message translates to:
  /// **'Call restaurant'**
  String get trackingCallRestaurant;

  /// No description provided for @trackingCallDeliveryPartner.
  ///
  /// In en, this message translates to:
  /// **'Call delivery partner'**
  String get trackingCallDeliveryPartner;

  /// No description provided for @trackingCancelOrder.
  ///
  /// In en, this message translates to:
  /// **'Cancel order'**
  String get trackingCancelOrder;

  /// No description provided for @trackingCancelOrderQuestion.
  ///
  /// In en, this message translates to:
  /// **'Cancel order?'**
  String get trackingCancelOrderQuestion;

  /// No description provided for @trackingContact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get trackingContact;

  /// No description provided for @trackingCouldNotLoadDetails.
  ///
  /// In en, this message translates to:
  /// **'Could not load tracking details.'**
  String get trackingCouldNotLoadDetails;

  /// No description provided for @trackingCouldNotLoadOrder.
  ///
  /// In en, this message translates to:
  /// **'Could not load your order.'**
  String get trackingCouldNotLoadOrder;

  /// No description provided for @trackingCouldNotOpenDialer.
  ///
  /// In en, this message translates to:
  /// **'Could not open the dialer.'**
  String get trackingCouldNotOpenDialer;

  /// No description provided for @trackingCouponCode.
  ///
  /// In en, this message translates to:
  /// **'Code {code}'**
  String trackingCouponCode(String code);

  /// No description provided for @trackingDeliveryDetails.
  ///
  /// In en, this message translates to:
  /// **'Delivery details'**
  String get trackingDeliveryDetails;

  /// No description provided for @trackingDeliveryOtp.
  ///
  /// In en, this message translates to:
  /// **'DELIVERY OTP'**
  String get trackingDeliveryOtp;

  /// No description provided for @trackingDeliveryPartnerFallback.
  ///
  /// In en, this message translates to:
  /// **'Delivery partner'**
  String get trackingDeliveryPartnerFallback;

  /// No description provided for @trackingDeliveryPartnerTitle.
  ///
  /// In en, this message translates to:
  /// **'Delivery Partner'**
  String get trackingDeliveryPartnerTitle;

  /// No description provided for @trackingExpandMap.
  ///
  /// In en, this message translates to:
  /// **'Expand Map'**
  String get trackingExpandMap;

  /// No description provided for @trackingKeepOrder.
  ///
  /// In en, this message translates to:
  /// **'Keep order'**
  String get trackingKeepOrder;

  /// No description provided for @trackingLiveTrackingActive.
  ///
  /// In en, this message translates to:
  /// **'Live tracking active'**
  String get trackingLiveTrackingActive;

  /// No description provided for @trackingLocatingRider.
  ///
  /// In en, this message translates to:
  /// **'Locating your rider'**
  String get trackingLocatingRider;

  /// No description provided for @trackingOnTheWayToAddress.
  ///
  /// In en, this message translates to:
  /// **'On the way to your delivery address'**
  String get trackingOnTheWayToAddress;

  /// No description provided for @trackingOrderCancelled.
  ///
  /// In en, this message translates to:
  /// **'Order cancelled.'**
  String get trackingOrderCancelled;

  /// No description provided for @trackingOrderDeliveredEnjoy.
  ///
  /// In en, this message translates to:
  /// **'🎉 Order Delivered! Enjoy your meal.'**
  String get trackingOrderDeliveredEnjoy;

  /// No description provided for @trackingOrderStatus.
  ///
  /// In en, this message translates to:
  /// **'Order status'**
  String get trackingOrderStatus;

  /// No description provided for @trackingOrderSummary.
  ///
  /// In en, this message translates to:
  /// **'Order summary'**
  String get trackingOrderSummary;

  /// No description provided for @trackingPaidVia.
  ///
  /// In en, this message translates to:
  /// **'Paid via {method}'**
  String trackingPaidVia(String method);

  /// No description provided for @trackingRatingsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} ratings'**
  String trackingRatingsCount(int count);

  /// No description provided for @trackingReasonOptional.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get trackingReasonOptional;

  /// No description provided for @trackingRecenterOnRoute.
  ///
  /// In en, this message translates to:
  /// **'Recenter on route'**
  String get trackingRecenterOnRoute;

  /// No description provided for @trackingSafetyNote.
  ///
  /// In en, this message translates to:
  /// **'Your order is protected with Fudron delivery safety.'**
  String get trackingSafetyNote;

  /// No description provided for @trackingShareMyOrder.
  ///
  /// In en, this message translates to:
  /// **'My Fudron order'**
  String get trackingShareMyOrder;

  /// No description provided for @trackingShareMyOrderFrom.
  ///
  /// In en, this message translates to:
  /// **'My Fudron order from {restaurant}'**
  String trackingShareMyOrderFrom(String restaurant);

  /// No description provided for @trackingShareOrderId.
  ///
  /// In en, this message translates to:
  /// **'Order {id}'**
  String trackingShareOrderId(String id);

  /// No description provided for @trackingShareOtpWithPartner.
  ///
  /// In en, this message translates to:
  /// **'Share this code with your delivery partner'**
  String get trackingShareOtpWithPartner;

  /// No description provided for @trackingShareStatus.
  ///
  /// In en, this message translates to:
  /// **'Status: {status}'**
  String trackingShareStatus(String status);

  /// No description provided for @trackingTotalPaid.
  ///
  /// In en, this message translates to:
  /// **'Total paid'**
  String get trackingTotalPaid;

  /// No description provided for @trackingTrackingDeliveryPartner.
  ///
  /// In en, this message translates to:
  /// **'Tracking Delivery Partner'**
  String get trackingTrackingDeliveryPartner;

  /// No description provided for @trackingWaitingForDeliveryPartner.
  ///
  /// In en, this message translates to:
  /// **'Waiting for delivery partner'**
  String get trackingWaitingForDeliveryPartner;

  /// No description provided for @trackingYourAddress.
  ///
  /// In en, this message translates to:
  /// **'Your address'**
  String get trackingYourAddress;

  /// No description provided for @trackingYourOrder.
  ///
  /// In en, this message translates to:
  /// **'Your order'**
  String get trackingYourOrder;

  /// No description provided for @trackingZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get trackingZoomIn;

  /// No description provided for @trackingZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get trackingZoomOut;

  /// No description provided for @foodInvalidLink.
  ///
  /// In en, this message translates to:
  /// **'Invalid product link.'**
  String get foodInvalidLink;

  /// No description provided for @foodUnableToLoad.
  ///
  /// In en, this message translates to:
  /// **'Unable to load product. Link may be expired.'**
  String get foodUnableToLoad;

  /// No description provided for @foodDishUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This dish is currently unavailable.'**
  String get foodDishUnavailable;

  /// No description provided for @foodProductNotFound.
  ///
  /// In en, this message translates to:
  /// **'Product Not Found'**
  String get foodProductNotFound;

  /// No description provided for @restaurantGoToHome.
  ///
  /// In en, this message translates to:
  /// **'GO TO HOME'**
  String get restaurantGoToHome;

  /// No description provided for @restaurantInvalidLink.
  ///
  /// In en, this message translates to:
  /// **'Invalid restaurant link.'**
  String get restaurantInvalidLink;

  /// No description provided for @restaurantUnableToLoad.
  ///
  /// In en, this message translates to:
  /// **'Unable to load restaurant. Link may be expired.'**
  String get restaurantUnableToLoad;

  /// No description provided for @restaurantUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This restaurant is currently unavailable.'**
  String get restaurantUnavailable;

  /// No description provided for @restaurantNotFound.
  ///
  /// In en, this message translates to:
  /// **'Restaurant Not Found'**
  String get restaurantNotFound;

  /// No description provided for @foodKcal.
  ///
  /// In en, this message translates to:
  /// **'{count} Kcal'**
  String foodKcal(int count);

  /// No description provided for @foodServingSize.
  ///
  /// In en, this message translates to:
  /// **'Serving Size'**
  String get foodServingSize;

  /// No description provided for @foodCustomizeYourOrder.
  ///
  /// In en, this message translates to:
  /// **'Customize your order'**
  String get foodCustomizeYourOrder;

  /// No description provided for @foodBestseller.
  ///
  /// In en, this message translates to:
  /// **'Bestseller'**
  String get foodBestseller;

  /// No description provided for @foodSpicy.
  ///
  /// In en, this message translates to:
  /// **'Spicy'**
  String get foodSpicy;

  /// No description provided for @foodPercentDiscount.
  ///
  /// In en, this message translates to:
  /// **'{percent}% Discount'**
  String foodPercentDiscount(int percent);

  /// No description provided for @foodPercentOff.
  ///
  /// In en, this message translates to:
  /// **'{percent}% OFF'**
  String foodPercentOff(int percent);

  /// No description provided for @foodQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get foodQuantity;

  /// No description provided for @foodPriceEach.
  ///
  /// In en, this message translates to:
  /// **'{price} each'**
  String foodPriceEach(String price);

  /// No description provided for @foodCookingInstructions.
  ///
  /// In en, this message translates to:
  /// **'Cooking instructions'**
  String get foodCookingInstructions;

  /// No description provided for @foodCookingInstructionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Allergies or preferences for the restaurant'**
  String get foodCookingInstructionsSubtitle;

  /// No description provided for @foodCookingInstructionsHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Less spicy, no onions'**
  String get foodCookingInstructionsHint;

  /// No description provided for @foodChooseASize.
  ///
  /// In en, this message translates to:
  /// **'Choose a size'**
  String get foodChooseASize;

  /// No description provided for @foodAddExtrasLower.
  ///
  /// In en, this message translates to:
  /// **'Add extras'**
  String get foodAddExtrasLower;

  /// No description provided for @foodAddItemAmount.
  ///
  /// In en, this message translates to:
  /// **'Add item • {amount}'**
  String foodAddItemAmount(String amount);

  /// No description provided for @foodRequiredLabel.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get foodRequiredLabel;

  /// No description provided for @store99PopularCuisines.
  ///
  /// In en, this message translates to:
  /// **'Popular Cuisines'**
  String get store99PopularCuisines;

  /// No description provided for @store99QuickDelivery.
  ///
  /// In en, this message translates to:
  /// **'Quick Delivery'**
  String get store99QuickDelivery;

  /// No description provided for @store99TrendingDishesNearYou.
  ///
  /// In en, this message translates to:
  /// **'Trending dishes near you'**
  String get store99TrendingDishesNearYou;

  /// No description provided for @store99BigSavingsTopBrands.
  ///
  /// In en, this message translates to:
  /// **'Big Savings with Top Brands'**
  String get store99BigSavingsTopBrands;

  /// No description provided for @store99ExploreMeals.
  ///
  /// In en, this message translates to:
  /// **'Explore ₹99 Meals'**
  String get store99ExploreMeals;

  /// No description provided for @store99QuickDeliveryCaps.
  ///
  /// In en, this message translates to:
  /// **'QUICK DELIVERY'**
  String get store99QuickDeliveryCaps;

  /// No description provided for @store99MealsAt99.
  ///
  /// In en, this message translates to:
  /// **'Meals at ₹99'**
  String get store99MealsAt99;

  /// No description provided for @store99HeroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Delicious picks, delivered fast'**
  String get store99HeroSubtitle;

  /// No description provided for @store99SearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search for \'quick delivery\' meals...'**
  String get store99SearchHint;

  /// No description provided for @store99AllCuisines.
  ///
  /// In en, this message translates to:
  /// **'All Cuisines'**
  String get store99AllCuisines;

  /// No description provided for @store99AllBrands.
  ///
  /// In en, this message translates to:
  /// **'All Brands'**
  String get store99AllBrands;

  /// No description provided for @store99NoDeals.
  ///
  /// In en, this message translates to:
  /// **'No Quick Delivery deals available right now.'**
  String get store99NoDeals;

  /// No description provided for @store99CheckBackSoon.
  ///
  /// In en, this message translates to:
  /// **'Check back soon for delicious meals at ₹99 or less.'**
  String get store99CheckBackSoon;

  /// No description provided for @store99RestaurantFallback.
  ///
  /// In en, this message translates to:
  /// **'Restaurant'**
  String get store99RestaurantFallback;

  /// No description provided for @restaurantFailedToLoadMenu.
  ///
  /// In en, this message translates to:
  /// **'Failed to load menu'**
  String get restaurantFailedToLoadMenu;

  /// No description provided for @restaurantFailedToLoadRestaurantMenu.
  ///
  /// In en, this message translates to:
  /// **'Failed to load restaurant menu.'**
  String get restaurantFailedToLoadRestaurantMenu;

  /// No description provided for @store99FailedToLoad.
  ///
  /// In en, this message translates to:
  /// **'Failed to load 99 Store products. Please try again.'**
  String get store99FailedToLoad;

  /// No description provided for @store99FailedToFilter.
  ///
  /// In en, this message translates to:
  /// **'Failed to filter by cuisine.'**
  String get store99FailedToFilter;

  /// No description provided for @payLaterCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Could not load Pay Later details.'**
  String get payLaterCouldNotLoad;

  /// No description provided for @walletFailedToLoad.
  ///
  /// In en, this message translates to:
  /// **'Failed to load wallet information. Please check your connection.'**
  String get walletFailedToLoad;

  /// No description provided for @walletEnterAmountBetween.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount between ₹10 and ₹50,000.'**
  String get walletEnterAmountBetween;

  /// No description provided for @payLaterDueCleared.
  ///
  /// In en, this message translates to:
  /// **'Pay Later due cleared from your wallet.'**
  String get payLaterDueCleared;

  /// No description provided for @payLaterCouldNotStartRepayment.
  ///
  /// In en, this message translates to:
  /// **'Could not start repayment.'**
  String get payLaterCouldNotStartRepayment;

  /// No description provided for @payLaterNotEligibleYet.
  ///
  /// In en, this message translates to:
  /// **'Not eligible yet'**
  String get payLaterNotEligibleYet;

  /// No description provided for @payLaterNotEligibleBody.
  ///
  /// In en, this message translates to:
  /// **'Pay Later unlocks automatically once you have 3 delivered orders with a clean payment history.'**
  String get payLaterNotEligibleBody;

  /// No description provided for @payLaterAmountDue.
  ///
  /// In en, this message translates to:
  /// **'Amount due'**
  String get payLaterAmountDue;

  /// No description provided for @payLaterCreditLimit.
  ///
  /// In en, this message translates to:
  /// **'Credit limit'**
  String get payLaterCreditLimit;

  /// No description provided for @payLaterAvailableLabel.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get payLaterAvailableLabel;

  /// No description provided for @payLaterDueMustBeCleared.
  ///
  /// In en, this message translates to:
  /// **'Your due must be cleared before placing any new order.'**
  String get payLaterDueMustBeCleared;

  /// No description provided for @payLaterPayFromWallet.
  ///
  /// In en, this message translates to:
  /// **'Pay from Fudron Wallet'**
  String get payLaterPayFromWallet;

  /// No description provided for @payLaterPayOnline.
  ///
  /// In en, this message translates to:
  /// **'Pay Online (UPI / Card)'**
  String get payLaterPayOnline;

  /// No description provided for @payLaterNoOutstandingDue.
  ///
  /// In en, this message translates to:
  /// **'You have no outstanding due. Choose Pay Later at checkout to order on credit, up to your limit.'**
  String get payLaterNoOutstandingDue;

  /// No description provided for @walletRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh Wallet'**
  String get walletRefresh;

  /// No description provided for @walletTransactionHistory.
  ///
  /// In en, this message translates to:
  /// **'Transaction History'**
  String get walletTransactionHistory;

  /// No description provided for @walletItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Items'**
  String walletItemsCount(int count);

  /// No description provided for @walletTotalCashbackEarned.
  ///
  /// In en, this message translates to:
  /// **'Total cashback earned'**
  String get walletTotalCashbackEarned;

  /// No description provided for @walletTotalRefunded.
  ///
  /// In en, this message translates to:
  /// **'Total refunded'**
  String get walletTotalRefunded;

  /// No description provided for @walletAvailableBalance.
  ///
  /// In en, this message translates to:
  /// **'Available Balance'**
  String get walletAvailableBalance;

  /// No description provided for @walletIncludesCashback.
  ///
  /// In en, this message translates to:
  /// **'Includes {amount} referral earnings'**
  String walletIncludesCashback(String amount);

  /// No description provided for @walletAddMoneyToWalletCaps.
  ///
  /// In en, this message translates to:
  /// **'ADD MONEY TO WALLET'**
  String get walletAddMoneyToWalletCaps;

  /// No description provided for @walletBenefitInstantRefunds.
  ///
  /// In en, this message translates to:
  /// **'Instant Refunds'**
  String get walletBenefitInstantRefunds;

  /// No description provided for @walletBenefitInstantRefundsDesc.
  ///
  /// In en, this message translates to:
  /// **'Direct to wallet'**
  String get walletBenefitInstantRefundsDesc;

  /// No description provided for @walletBenefitOneClickPay.
  ///
  /// In en, this message translates to:
  /// **'1-Click Pay'**
  String get walletBenefitOneClickPay;

  /// No description provided for @walletBenefitOneClickPayDesc.
  ///
  /// In en, this message translates to:
  /// **'Zero payment failures'**
  String get walletBenefitOneClickPayDesc;

  /// No description provided for @walletBenefitSafe.
  ///
  /// In en, this message translates to:
  /// **'100% Safe'**
  String get walletBenefitSafe;

  /// No description provided for @walletBenefitSafeDesc.
  ///
  /// In en, this message translates to:
  /// **'Razorpay protected'**
  String get walletBenefitSafeDesc;

  /// No description provided for @walletBenefitNoExpiry.
  ///
  /// In en, this message translates to:
  /// **'No Expiry'**
  String get walletBenefitNoExpiry;

  /// No description provided for @walletBenefitNoExpiryDesc.
  ///
  /// In en, this message translates to:
  /// **'Cashback rewards'**
  String get walletBenefitNoExpiryDesc;

  /// No description provided for @walletWhyUse.
  ///
  /// In en, this message translates to:
  /// **'Why use Fudron Wallet?'**
  String get walletWhyUse;

  /// No description provided for @walletFilterAllHistory.
  ///
  /// In en, this message translates to:
  /// **'All History'**
  String get walletFilterAllHistory;

  /// No description provided for @walletFilterCreditsCashback.
  ///
  /// In en, this message translates to:
  /// **'Credits & Cashback'**
  String get walletFilterCreditsCashback;

  /// No description provided for @walletFilterRefundHistory.
  ///
  /// In en, this message translates to:
  /// **'Refund History'**
  String get walletFilterRefundHistory;

  /// No description provided for @walletRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get walletRecent;

  /// No description provided for @walletNoTransactions.
  ///
  /// In en, this message translates to:
  /// **'No transactions found'**
  String get walletNoTransactions;

  /// No description provided for @walletNoCredits.
  ///
  /// In en, this message translates to:
  /// **'No credits or cashback transactions yet'**
  String get walletNoCredits;

  /// No description provided for @walletNoRefunds.
  ///
  /// In en, this message translates to:
  /// **'No refund history found'**
  String get walletNoRefunds;

  /// No description provided for @walletEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your future transactions, cashback rewards & order refunds will appear here.'**
  String get walletEmptySubtitle;

  /// No description provided for @walletUnableToLoad.
  ///
  /// In en, this message translates to:
  /// **'Unable to Load Wallet'**
  String get walletUnableToLoad;

  /// No description provided for @walletRetryCaps.
  ///
  /// In en, this message translates to:
  /// **'RETRY'**
  String get walletRetryCaps;

  /// No description provided for @walletAddMoneyTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Money to Fudron Wallet'**
  String get walletAddMoneyTitle;

  /// No description provided for @walletTopUpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Top up instantly using UPI, Cards, or NetBanking'**
  String get walletTopUpSubtitle;

  /// No description provided for @walletEnterAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter Amount'**
  String get walletEnterAmount;

  /// No description provided for @walletAmountRange.
  ///
  /// In en, this message translates to:
  /// **'Between {min} and {max}'**
  String walletAmountRange(String min, String max);

  /// No description provided for @walletRecommendedAmounts.
  ///
  /// In en, this message translates to:
  /// **'Recommended Amounts'**
  String get walletRecommendedAmounts;

  /// No description provided for @walletProceedToPay.
  ///
  /// In en, this message translates to:
  /// **'PROCEED TO PAY {amount}'**
  String walletProceedToPay(String amount);

  /// No description provided for @walletStatusCompleted.
  ///
  /// In en, this message translates to:
  /// **'COMPLETED'**
  String get walletStatusCompleted;

  /// No description provided for @walletStatusSuccess.
  ///
  /// In en, this message translates to:
  /// **'SUCCESS'**
  String get walletStatusSuccess;

  /// No description provided for @walletStatusPending.
  ///
  /// In en, this message translates to:
  /// **'PENDING'**
  String get walletStatusPending;

  /// No description provided for @walletStatusProcessing.
  ///
  /// In en, this message translates to:
  /// **'PROCESSING'**
  String get walletStatusProcessing;

  /// No description provided for @walletStatusProcessed.
  ///
  /// In en, this message translates to:
  /// **'PROCESSED'**
  String get walletStatusProcessed;

  /// No description provided for @walletStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'FAILED'**
  String get walletStatusFailed;

  /// No description provided for @walletStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'CANCELLED'**
  String get walletStatusCancelled;

  /// No description provided for @walletStatusRefunded.
  ///
  /// In en, this message translates to:
  /// **'REFUNDED'**
  String get walletStatusRefunded;

  /// No description provided for @referralEarnedAmount.
  ///
  /// In en, this message translates to:
  /// **'Earned {amount}'**
  String referralEarnedAmount(String amount);

  /// No description provided for @referralStatusCredited.
  ///
  /// In en, this message translates to:
  /// **'Credited'**
  String get referralStatusCredited;

  /// No description provided for @referralStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get referralStatusRejected;

  /// No description provided for @referralStatusWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for order'**
  String get referralStatusWaiting;

  /// No description provided for @referralTitle.
  ///
  /// In en, this message translates to:
  /// **'Refer & earn'**
  String get referralTitle;

  /// No description provided for @referralInviteHeadline.
  ///
  /// In en, this message translates to:
  /// **'Invite a friend, earn {amount}'**
  String referralInviteHeadline(String amount);

  /// No description provided for @referralEarnWhenFriendOrders.
  ///
  /// In en, this message translates to:
  /// **'Earn {amount} when your friend completes their first order!'**
  String referralEarnWhenFriendOrders(String amount);

  /// No description provided for @referralTotalEarned.
  ///
  /// In en, this message translates to:
  /// **'Earned: {amount}'**
  String referralTotalEarned(String amount);

  /// No description provided for @referralCount.
  ///
  /// In en, this message translates to:
  /// **'{count} referrals'**
  String referralCount(int count);

  /// No description provided for @referralPrinterLabel.
  ///
  /// In en, this message translates to:
  /// **'fudron\nrewards'**
  String get referralPrinterLabel;

  /// No description provided for @referralTapToCreate.
  ///
  /// In en, this message translates to:
  /// **'TAP TO CREATE'**
  String get referralTapToCreate;

  /// No description provided for @referralInvitedFriends.
  ///
  /// In en, this message translates to:
  /// **'Invited Friends'**
  String get referralInvitedFriends;

  /// No description provided for @referralError.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String referralError(String error);

  /// No description provided for @referralShareWithLink.
  ///
  /// In en, this message translates to:
  /// **'Join me on Fudron and get {reward} off on your first order! {link}'**
  String referralShareWithLink(String reward, String link);

  /// No description provided for @referralShareWithCode.
  ///
  /// In en, this message translates to:
  /// **'Join Fudron as a user. Use my referral code: {code}'**
  String referralShareWithCode(String code);

  /// No description provided for @referralEarnOnEvery.
  ///
  /// In en, this message translates to:
  /// **'Earn {amount} on every referral'**
  String referralEarnOnEvery(String amount);

  /// No description provided for @referralEarnCreditsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Earn credits when your friend completes their first order!'**
  String get referralEarnCreditsSubtitle;

  /// No description provided for @referralCodeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code {code} copied!'**
  String referralCodeCopied(String code);

  /// No description provided for @referralCopyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy code: {code}'**
  String referralCopyCode(String code);

  /// No description provided for @referralYouAndFriendEarn.
  ///
  /// In en, this message translates to:
  /// **'You earn {amount} & your friend gets\n{friendAmount} on successful referral'**
  String referralYouAndFriendEarn(String amount, String friendAmount);

  /// No description provided for @referralTicketLabel.
  ///
  /// In en, this message translates to:
  /// **'TICKET'**
  String get referralTicketLabel;

  /// No description provided for @referralYouAndFriendGet.
  ///
  /// In en, this message translates to:
  /// **'YOU & YOUR FRIEND GET'**
  String get referralYouAndFriendGet;

  /// No description provided for @referralOnFirstOrder.
  ///
  /// In en, this message translates to:
  /// **'On 1st successful order'**
  String get referralOnFirstOrder;

  /// No description provided for @referralCodeLabel.
  ///
  /// In en, this message translates to:
  /// **'REFERRAL CODE'**
  String get referralCodeLabel;

  /// No description provided for @referralShareYourTicket.
  ///
  /// In en, this message translates to:
  /// **'SHARE YOUR TICKET'**
  String get referralShareYourTicket;

  /// No description provided for @supportCalling.
  ///
  /// In en, this message translates to:
  /// **'Calling {phone}...'**
  String supportCalling(String phone);

  /// No description provided for @supportOpeningMail.
  ///
  /// In en, this message translates to:
  /// **'Opening mail to {email}...'**
  String supportOpeningMail(String email);

  /// No description provided for @supportClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get supportClose;

  /// No description provided for @supportPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get supportPhone;

  /// No description provided for @supportEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get supportEmail;

  /// No description provided for @supportThankYou.
  ///
  /// In en, this message translates to:
  /// **'Thank you for choosing Fudron!'**
  String get supportThankYou;

  /// No description provided for @editProfilePhotoSelected.
  ///
  /// In en, this message translates to:
  /// **'Profile photo selected! Tap \"Save Changes\" to apply.'**
  String get editProfilePhotoSelected;

  /// No description provided for @editProfileCameraError.
  ///
  /// In en, this message translates to:
  /// **'Could not access camera/gallery: {error}'**
  String editProfileCameraError(String error);

  /// No description provided for @editProfileChangePhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Change Profile Photo 📷'**
  String get editProfileChangePhotoTitle;

  /// No description provided for @editProfileTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a Photo'**
  String get editProfileTakePhoto;

  /// No description provided for @editProfileTakePhotoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use camera to capture photo'**
  String get editProfileTakePhotoSubtitle;

  /// No description provided for @editProfileChooseGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from Gallery'**
  String get editProfileChooseGallery;

  /// No description provided for @editProfileChooseGallerySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select photo from your gallery'**
  String get editProfileChooseGallerySubtitle;

  /// No description provided for @editProfileEditNameTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Full Name ✏️'**
  String get editProfileEditNameTitle;

  /// No description provided for @editProfileFullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get editProfileFullName;

  /// No description provided for @editProfileNameHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your full name'**
  String get editProfileNameHint;

  /// No description provided for @editProfileUpdateName.
  ///
  /// In en, this message translates to:
  /// **'Update Name'**
  String get editProfileUpdateName;

  /// No description provided for @editProfileEditEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Email Address ✉️'**
  String get editProfileEditEmailTitle;

  /// No description provided for @editProfileEmailAddress.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get editProfileEmailAddress;

  /// No description provided for @editProfileUpdateEmail.
  ///
  /// In en, this message translates to:
  /// **'Update Email'**
  String get editProfileUpdateEmail;

  /// No description provided for @editProfileEditPhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Phone Number 📞'**
  String get editProfileEditPhoneTitle;

  /// No description provided for @editProfileMobileNumber.
  ///
  /// In en, this message translates to:
  /// **'Mobile Number'**
  String get editProfileMobileNumber;

  /// No description provided for @editProfilePhoneHint.
  ///
  /// In en, this message translates to:
  /// **'10-digit mobile number'**
  String get editProfilePhoneHint;

  /// No description provided for @editProfileUpdatePhone.
  ///
  /// In en, this message translates to:
  /// **'Update Phone'**
  String get editProfileUpdatePhone;

  /// No description provided for @editProfileUploadPhotoError.
  ///
  /// In en, this message translates to:
  /// **'Could not upload your photo: {error}'**
  String editProfileUploadPhotoError(String error);

  /// No description provided for @editProfileSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save your profile. Please try again.'**
  String get editProfileSaveError;

  /// No description provided for @editProfileSaveSuccess.
  ///
  /// In en, this message translates to:
  /// **'Profile information updated successfully! 🎉'**
  String get editProfileSaveSuccess;

  /// No description provided for @editProfileNotAdded.
  ///
  /// In en, this message translates to:
  /// **'Not added'**
  String get editProfileNotAdded;

  /// No description provided for @editProfileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Update your profile information'**
  String get editProfileSubtitle;

  /// No description provided for @editProfileChangePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change Profile Photo'**
  String get editProfileChangePhoto;

  /// No description provided for @editProfilePhotoFormats.
  ///
  /// In en, this message translates to:
  /// **'JPG, PNG or WEBP. Max size 2MB'**
  String get editProfilePhotoFormats;

  /// No description provided for @editProfilePersonalInfo.
  ///
  /// In en, this message translates to:
  /// **'Personal Information'**
  String get editProfilePersonalInfo;

  /// No description provided for @editProfileDateOfBirth.
  ///
  /// In en, this message translates to:
  /// **'Date of Birth'**
  String get editProfileDateOfBirth;

  /// No description provided for @editProfileAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get editProfileAddress;

  /// No description provided for @editProfileHomeAddress.
  ///
  /// In en, this message translates to:
  /// **'Home Address'**
  String get editProfileHomeAddress;

  /// No description provided for @editProfileAddWorkAddress.
  ///
  /// In en, this message translates to:
  /// **'Add Work Address (Optional)'**
  String get editProfileAddWorkAddress;

  /// No description provided for @editProfileAddWorkAddressSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add your work address for better delivery'**
  String get editProfileAddWorkAddressSubtitle;

  /// No description provided for @editProfileSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get editProfileSaveChanges;

  /// No description provided for @editProfileVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get editProfileVerified;

  /// No description provided for @helpDialerError.
  ///
  /// In en, this message translates to:
  /// **'Could not launch dialer for {phone}'**
  String helpDialerError(String phone);

  /// No description provided for @helpEmailClientError.
  ///
  /// In en, this message translates to:
  /// **'Could not open email client for {email}'**
  String helpEmailClientError(String email);

  /// No description provided for @helpGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got It'**
  String get helpGotIt;

  /// No description provided for @helpQuickHelp.
  ///
  /// In en, this message translates to:
  /// **'Quick Help'**
  String get helpQuickHelp;

  /// No description provided for @helpContactUs.
  ///
  /// In en, this message translates to:
  /// **'Contact Us'**
  String get helpContactUs;

  /// No description provided for @helpAlwaysHere.
  ///
  /// In en, this message translates to:
  /// **'We\'re always here to help you.'**
  String get helpAlwaysHere;

  /// No description provided for @helpHeroLine1.
  ///
  /// In en, this message translates to:
  /// **'We\'re here to'**
  String get helpHeroLine1;

  /// No description provided for @helpHeroLine2.
  ///
  /// In en, this message translates to:
  /// **'help you!'**
  String get helpHeroLine2;

  /// No description provided for @helpHeroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Facing an issue? Our support team is ready to assist you.'**
  String get helpHeroSubtitle;

  /// No description provided for @helpFaqsTitle.
  ///
  /// In en, this message translates to:
  /// **'FAQs'**
  String get helpFaqsTitle;

  /// No description provided for @helpFaqsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find answers to common questions'**
  String get helpFaqsSubtitle;

  /// No description provided for @helpOrderIssuesTitle.
  ///
  /// In en, this message translates to:
  /// **'Order Issues'**
  String get helpOrderIssuesTitle;

  /// No description provided for @helpOrderIssuesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Help with your orders and tracking'**
  String get helpOrderIssuesSubtitle;

  /// No description provided for @helpRefundTitle.
  ///
  /// In en, this message translates to:
  /// **'Refund & Payments'**
  String get helpRefundTitle;

  /// No description provided for @helpRefundSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Queries about refunds and payments'**
  String get helpRefundSubtitle;

  /// No description provided for @helpReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Report a Problem'**
  String get helpReportTitle;

  /// No description provided for @helpReportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Let us know if something went wrong'**
  String get helpReportSubtitle;

  /// No description provided for @helpCallUs.
  ///
  /// In en, this message translates to:
  /// **'Call Us'**
  String get helpCallUs;

  /// No description provided for @helpCallUsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Speak with our support team'**
  String get helpCallUsSubtitle;

  /// No description provided for @helpEmailUs.
  ///
  /// In en, this message translates to:
  /// **'Email Us'**
  String get helpEmailUs;

  /// No description provided for @helpEmailUsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We reply as soon as possible'**
  String get helpEmailUsSubtitle;

  /// No description provided for @helpLiveChat.
  ///
  /// In en, this message translates to:
  /// **'Live Chat'**
  String get helpLiveChat;

  /// No description provided for @helpLiveChatSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Chat with our support team'**
  String get helpLiveChatSubtitle;

  /// No description provided for @helpLiveChatHours.
  ///
  /// In en, this message translates to:
  /// **'Available 9AM - 9PM'**
  String get helpLiveChatHours;

  /// No description provided for @privacyCopyright.
  ///
  /// In en, this message translates to:
  /// **'© {year} Fudron. All rights reserved.'**
  String privacyCopyright(String year);

  /// No description provided for @privacyFooter.
  ///
  /// In en, this message translates to:
  /// **'Your privacy is our priority.'**
  String get privacyFooter;

  /// No description provided for @privacyHeroLine1.
  ///
  /// In en, this message translates to:
  /// **'Your Privacy\n'**
  String get privacyHeroLine1;

  /// No description provided for @privacyHeroLine2.
  ///
  /// In en, this message translates to:
  /// **'Matters'**
  String get privacyHeroLine2;

  /// No description provided for @privacyHeroSubtitle.
  ///
  /// In en, this message translates to:
  /// **'At Fudron, we are committed to protecting your personal information and ensuring a safe and secure experience.'**
  String get privacyHeroSubtitle;

  /// No description provided for @termsTitle.
  ///
  /// In en, this message translates to:
  /// **'Terms and Conditions'**
  String get termsTitle;

  /// No description provided for @termsFooterAgree.
  ///
  /// In en, this message translates to:
  /// **'By using Fudron, you agree to these Terms and Conditions.'**
  String get termsFooterAgree;

  /// No description provided for @termsHeroLine1.
  ///
  /// In en, this message translates to:
  /// **'Terms &\n'**
  String get termsHeroLine1;

  /// No description provided for @termsHeroLine2.
  ///
  /// In en, this message translates to:
  /// **'Conditions'**
  String get termsHeroLine2;

  /// No description provided for @termsHeroIntroPrefix.
  ///
  /// In en, this message translates to:
  /// **'Please read these terms carefully before using the '**
  String get termsHeroIntroPrefix;

  /// No description provided for @termsHeroIntroSuffix.
  ///
  /// In en, this message translates to:
  /// **' app.'**
  String get termsHeroIntroSuffix;

  /// No description provided for @termsNeedHelp.
  ///
  /// In en, this message translates to:
  /// **'Need Help?'**
  String get termsNeedHelp;

  /// No description provided for @termsNeedHelpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'If you have any questions, feel free to contact us.'**
  String get termsNeedHelpSubtitle;

  /// No description provided for @orderDeliveredByPrefix.
  ///
  /// In en, this message translates to:
  /// **'Delivered by '**
  String get orderDeliveredByPrefix;

  /// No description provided for @orderDeliveredContactPartner.
  ///
  /// In en, this message translates to:
  /// **'Contact Delivery Partner'**
  String get orderDeliveredContactPartner;

  /// No description provided for @orderDeliveredEarnRewards.
  ///
  /// In en, this message translates to:
  /// **'Earn Rewards'**
  String get orderDeliveredEarnRewards;

  /// No description provided for @orderDeliveredEarnUpTo.
  ///
  /// In en, this message translates to:
  /// **'Earn Up to {amount}'**
  String orderDeliveredEarnUpTo(String amount);

  /// No description provided for @orderDeliveredFudronSafety.
  ///
  /// In en, this message translates to:
  /// **'Fudron delivery safety.'**
  String get orderDeliveredFudronSafety;

  /// No description provided for @orderDeliveredHowWasDelivery.
  ///
  /// In en, this message translates to:
  /// **'How was your delivery experience?'**
  String get orderDeliveredHowWasDelivery;

  /// No description provided for @orderDeliveredHowWasFood.
  ///
  /// In en, this message translates to:
  /// **'How was the food?'**
  String get orderDeliveredHowWasFood;

  /// No description provided for @orderDeliveredItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 Item} other{{count} Items}}'**
  String orderDeliveredItemsCount(int count);

  /// No description provided for @orderDeliveredNotDelivered.
  ///
  /// In en, this message translates to:
  /// **'Order not delivered?'**
  String get orderDeliveredNotDelivered;

  /// No description provided for @orderDeliveredOrderSummary.
  ///
  /// In en, this message translates to:
  /// **'ORDER SUMMARY'**
  String get orderDeliveredOrderSummary;

  /// No description provided for @orderDeliveredProtectedWith.
  ///
  /// In en, this message translates to:
  /// **'Your order is protected with\n'**
  String get orderDeliveredProtectedWith;

  /// No description provided for @orderDeliveredRateBoth.
  ///
  /// In en, this message translates to:
  /// **'Please rate both the food and the delivery.'**
  String get orderDeliveredRateBoth;

  /// No description provided for @orderDeliveredRateFood.
  ///
  /// In en, this message translates to:
  /// **'Please rate your food.'**
  String get orderDeliveredRateFood;

  /// No description provided for @orderDeliveredReferFriends.
  ///
  /// In en, this message translates to:
  /// **'Refer Friends &'**
  String get orderDeliveredReferFriends;

  /// No description provided for @orderDeliveredReferNow.
  ///
  /// In en, this message translates to:
  /// **'Refer Now'**
  String get orderDeliveredReferNow;

  /// No description provided for @orderDeliveredSubmitRating.
  ///
  /// In en, this message translates to:
  /// **'Submit rating'**
  String get orderDeliveredSubmitRating;

  /// No description provided for @orderDeliveredThanksForRating.
  ///
  /// In en, this message translates to:
  /// **'Thank you for your rating!'**
  String get orderDeliveredThanksForRating;

  /// No description provided for @orderDeliveredTo.
  ///
  /// In en, this message translates to:
  /// **'Delivered to {name}'**
  String orderDeliveredTo(String name);

  /// No description provided for @orderDetailsCancelCaps.
  ///
  /// In en, this message translates to:
  /// **'CANCEL'**
  String get orderDetailsCancelCaps;

  /// No description provided for @orderDetailsCancelConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to cancel this order?'**
  String get orderDetailsCancelConfirm;

  /// No description provided for @orderDetailsCancelOrderCaps.
  ///
  /// In en, this message translates to:
  /// **'CANCEL ORDER'**
  String get orderDetailsCancelOrderCaps;

  /// No description provided for @orderDetailsCancelReasonLabel.
  ///
  /// In en, this message translates to:
  /// **'Reason for cancellation (optional)'**
  String get orderDetailsCancelReasonLabel;

  /// No description provided for @orderDetailsCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel Order'**
  String get orderDetailsCancelTitle;

  /// No description provided for @orderDetailsCancelledSuccess.
  ///
  /// In en, this message translates to:
  /// **'Order cancelled successfully.'**
  String get orderDetailsCancelledSuccess;

  /// No description provided for @orderDetailsCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Could not load order details.'**
  String get orderDetailsCouldNotLoad;

  /// No description provided for @orderDetailsKeepOrder.
  ///
  /// In en, this message translates to:
  /// **'NO, KEEP ORDER'**
  String get orderDetailsKeepOrder;

  /// No description provided for @orderDetailsTrackLive.
  ///
  /// In en, this message translates to:
  /// **'TRACK LIVE'**
  String get orderDetailsTrackLive;

  /// No description provided for @ordersListContactSupport.
  ///
  /// In en, this message translates to:
  /// **'Contact Support'**
  String get ordersListContactSupport;

  /// No description provided for @ordersListFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter Orders 🔍'**
  String get ordersListFilterTitle;

  /// No description provided for @ordersListNeedHelpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'For any issue with your order, contact our support team.'**
  String get ordersListNeedHelpSubtitle;

  /// No description provided for @ordersListNoActive.
  ///
  /// In en, this message translates to:
  /// **'No Active Orders'**
  String get ordersListNoActive;

  /// No description provided for @ordersListNoActiveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your active food orders will appear here.'**
  String get ordersListNoActiveSubtitle;

  /// No description provided for @ordersListNoPast.
  ///
  /// In en, this message translates to:
  /// **'No Past Orders'**
  String get ordersListNoPast;

  /// No description provided for @ordersListNoPastSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You have no past completed or cancelled orders.'**
  String get ordersListNoPastSubtitle;

  /// No description provided for @ordersListRateCta.
  ///
  /// In en, this message translates to:
  /// **'Rate your food & delivery experience'**
  String get ordersListRateCta;

  /// No description provided for @ordersListThanksForRating.
  ///
  /// In en, this message translates to:
  /// **'Thanks for rating your order!'**
  String get ordersListThanksForRating;

  /// No description provided for @rateOrderDeliveryCommentHint.
  ///
  /// In en, this message translates to:
  /// **'Add a comment about the delivery (optional)'**
  String get rateOrderDeliveryCommentHint;

  /// No description provided for @rateOrderFoodCommentHint.
  ///
  /// In en, this message translates to:
  /// **'Add a comment about the food (optional)'**
  String get rateOrderFoodCommentHint;

  /// No description provided for @rateOrderFoodRating.
  ///
  /// In en, this message translates to:
  /// **'Food Rating'**
  String get rateOrderFoodRating;

  /// No description provided for @rateOrderItemCommentHint.
  ///
  /// In en, this message translates to:
  /// **'Comment on this item (optional)'**
  String get rateOrderItemCommentHint;

  /// No description provided for @rateOrderPartnerRating.
  ///
  /// In en, this message translates to:
  /// **'Delivery Partner Rating'**
  String get rateOrderPartnerRating;

  /// No description provided for @rateOrderRateBoth.
  ///
  /// In en, this message translates to:
  /// **'Please rate both the food and the delivery partner.'**
  String get rateOrderRateBoth;

  /// No description provided for @rateOrderRateItems.
  ///
  /// In en, this message translates to:
  /// **'Rate Items'**
  String get rateOrderRateItems;

  /// No description provided for @rateOrderSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit Rating'**
  String get rateOrderSubmit;

  /// No description provided for @rateOrderTitle.
  ///
  /// In en, this message translates to:
  /// **'Rate Your Order'**
  String get rateOrderTitle;

  /// No description provided for @reviewsTitle.
  ///
  /// In en, this message translates to:
  /// **'Ratings & Reviews'**
  String get reviewsTitle;

  /// No description provided for @reviewsNoRatingsYet.
  ///
  /// In en, this message translates to:
  /// **'No ratings yet'**
  String get reviewsNoRatingsYet;

  /// No description provided for @reviewsRatingsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} rating} other{{count} ratings}}'**
  String reviewsRatingsCount(int count);

  /// No description provided for @reviewsYourReviews.
  ///
  /// In en, this message translates to:
  /// **'Your reviews'**
  String get reviewsYourReviews;

  /// No description provided for @reviewsNoneYet.
  ///
  /// In en, this message translates to:
  /// **'You have not reviewed this restaurant yet. Rate it after your next order.'**
  String get reviewsNoneYet;

  /// No description provided for @restaurantMenuUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Restaurant unavailable'**
  String get restaurantMenuUnavailable;

  /// No description provided for @restaurantMenuLocation.
  ///
  /// In en, this message translates to:
  /// **'Restaurant location'**
  String get restaurantMenuLocation;

  /// No description provided for @restaurantMenuNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get restaurantMenuNew;

  /// No description provided for @restaurantMenuFeatured.
  ///
  /// In en, this message translates to:
  /// **'Featured'**
  String get restaurantMenuFeatured;

  /// No description provided for @restaurantMenuClosedBrowseNote.
  ///
  /// In en, this message translates to:
  /// **'You can browse the menu; ordering opens when it reopens.'**
  String get restaurantMenuClosedBrowseNote;

  /// No description provided for @restaurantMenuSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search for dishes in {name}'**
  String restaurantMenuSearchHint(String name);

  /// No description provided for @restaurantMenuVeg.
  ///
  /// In en, this message translates to:
  /// **'Veg'**
  String get restaurantMenuVeg;

  /// No description provided for @restaurantMenuNonVeg.
  ///
  /// In en, this message translates to:
  /// **'Non-Veg'**
  String get restaurantMenuNonVeg;

  /// No description provided for @restaurantMenuNoDishesMatch.
  ///
  /// In en, this message translates to:
  /// **'No dishes match your filters.'**
  String get restaurantMenuNoDishesMatch;

  /// No description provided for @restaurantMenuItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} items} other{{count} items}}'**
  String restaurantMenuItemsCount(int count);

  /// No description provided for @restaurantMenuButton.
  ///
  /// In en, this message translates to:
  /// **'MENU'**
  String get restaurantMenuButton;

  /// No description provided for @restaurantMenuCategories.
  ///
  /// In en, this message translates to:
  /// **'Menu Categories'**
  String get restaurantMenuCategories;

  /// No description provided for @profileScreenThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get profileScreenThemeLight;

  /// No description provided for @profileScreenThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get profileScreenThemeDark;

  /// No description provided for @profileScreenThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get profileScreenThemeSystem;

  /// No description provided for @profileScreenUserFallback.
  ///
  /// In en, this message translates to:
  /// **'User'**
  String get profileScreenUserFallback;

  /// No description provided for @profileScreenShareInviteText.
  ///
  /// In en, this message translates to:
  /// **'Check out {appName} app for delicious food delivery: {url}'**
  String profileScreenShareInviteText(String appName, String url);

  /// No description provided for @profileScreenInviteCopied.
  ///
  /// In en, this message translates to:
  /// **'App invite link copied to clipboard! 🚀'**
  String get profileScreenInviteCopied;

  /// No description provided for @profileScreenDeleteAccountFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete account. Please try again.'**
  String get profileScreenDeleteAccountFailed;

  /// No description provided for @profileScreenSavedAddressesTitle.
  ///
  /// In en, this message translates to:
  /// **'Saved Addresses 📍'**
  String get profileScreenSavedAddressesTitle;

  /// No description provided for @profileScreenNoSavedAddresses.
  ///
  /// In en, this message translates to:
  /// **'No saved addresses yet'**
  String get profileScreenNoSavedAddresses;

  /// No description provided for @profileScreenDefaultBadge.
  ///
  /// In en, this message translates to:
  /// **'DEFAULT'**
  String get profileScreenDefaultBadge;

  /// No description provided for @profileScreenAddNewAddress.
  ///
  /// In en, this message translates to:
  /// **'Add New Address'**
  String get profileScreenAddNewAddress;

  /// No description provided for @profileScreenDeleteAddressFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete this address. Please try again.'**
  String get profileScreenDeleteAddressFailed;

  /// No description provided for @profileScreenAvailableCoupons.
  ///
  /// In en, this message translates to:
  /// **'Available Coupons 🏷️'**
  String get profileScreenAvailableCoupons;

  /// No description provided for @profileScreenCouponCopied.
  ///
  /// In en, this message translates to:
  /// **'Coupon code {code} copied!'**
  String profileScreenCouponCopied(String code);

  /// No description provided for @profileScreenSelectThemeAppearance.
  ///
  /// In en, this message translates to:
  /// **'Select Theme Appearance 🎨'**
  String get profileScreenSelectThemeAppearance;

  /// No description provided for @profileScreenLightMode.
  ///
  /// In en, this message translates to:
  /// **'Light Mode'**
  String get profileScreenLightMode;

  /// No description provided for @profileScreenDarkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark Mode'**
  String get profileScreenDarkMode;

  /// No description provided for @profileScreenSystemDefault.
  ///
  /// In en, this message translates to:
  /// **'System Default'**
  String get profileScreenSystemDefault;

  /// No description provided for @profileScreenAppThemeTitle.
  ///
  /// In en, this message translates to:
  /// **'App Theme 🎨'**
  String get profileScreenAppThemeTitle;

  /// No description provided for @reviewsLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more reviews'**
  String get reviewsLoadMore;

  /// No description provided for @reviewsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No reviews yet'**
  String get reviewsEmpty;

  /// No description provided for @reviewsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Reviews from customers who ordered here will show up here.'**
  String get reviewsEmptyHint;

  /// No description provided for @reviewsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load reviews'**
  String get reviewsLoadError;

  /// No description provided for @reviewsLoadErrorHint.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get reviewsLoadErrorHint;

  /// No description provided for @chatOrderTitle.
  ///
  /// In en, this message translates to:
  /// **'Order chat'**
  String get chatOrderTitle;

  /// No description provided for @chatWithRestaurant.
  ///
  /// In en, this message translates to:
  /// **'Chat with restaurant'**
  String get chatWithRestaurant;

  /// No description provided for @chatWithName.
  ///
  /// In en, this message translates to:
  /// **'Chat with {name}'**
  String chatWithName(String name);

  /// No description provided for @chatEmptyBodyRestaurant.
  ///
  /// In en, this message translates to:
  /// **'Messages you send here go only to the restaurant for this order.'**
  String get chatEmptyBodyRestaurant;

  /// No description provided for @chatEmptyBodyPartner.
  ///
  /// In en, this message translates to:
  /// **'Messages you send here go only to your delivery partner for this order.'**
  String get chatEmptyBodyPartner;

  /// No description provided for @chatOrderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Order #{number} · Restaurant & delivery partner'**
  String chatOrderSubtitle(String number);

  /// No description provided for @chatOrderSubtitleRestaurant.
  ///
  /// In en, this message translates to:
  /// **'Order #{number} · Restaurant'**
  String chatOrderSubtitleRestaurant(String number);

  /// No description provided for @chatOrderSubtitlePartner.
  ///
  /// In en, this message translates to:
  /// **'Order #{number} · Delivery partner'**
  String chatOrderSubtitlePartner(String number);

  /// No description provided for @chatConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get chatConnecting;

  /// No description provided for @chatOnline.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get chatOnline;

  /// No description provided for @chatReconnecting.
  ///
  /// In en, this message translates to:
  /// **'Offline · reconnecting…'**
  String get chatReconnecting;

  /// No description provided for @chatEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Say hi 👋'**
  String get chatEmptyTitle;

  /// No description provided for @chatEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Messages you send here reach the restaurant and your delivery partner for this order.'**
  String get chatEmptyBody;

  /// No description provided for @chatClosedNote.
  ///
  /// In en, this message translates to:
  /// **'Chat closed · this order is no longer active'**
  String get chatClosedNote;

  /// No description provided for @chatNotSentRetry.
  ///
  /// In en, this message translates to:
  /// **'Not sent · Tap to retry'**
  String get chatNotSentRetry;

  /// No description provided for @chatSending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get chatSending;

  /// No description provided for @chatSenderRestaurant.
  ///
  /// In en, this message translates to:
  /// **'Restaurant'**
  String get chatSenderRestaurant;

  /// No description provided for @chatSenderDriver.
  ///
  /// In en, this message translates to:
  /// **'Delivery partner'**
  String get chatSenderDriver;

  /// No description provided for @chatNoAccess.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have access to this chat.'**
  String get chatNoAccess;

  /// No description provided for @chatLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load messages'**
  String get chatLoadFailed;

  /// No description provided for @chatToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get chatToday;

  /// No description provided for @chatYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get chatYesterday;

  /// No description provided for @chatSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatSend;

  /// No description provided for @chatOpen.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chatOpen;

  /// No description provided for @chatUnreadBadge.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 unread message} other{{count} unread messages}}'**
  String chatUnreadBadge(int count);

  /// No description provided for @chatMessagesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 message} other{{count} messages}}'**
  String chatMessagesCount(int count);

  /// No description provided for @chatHistoryHint.
  ///
  /// In en, this message translates to:
  /// **'Messages are kept for 7 days'**
  String get chatHistoryHint;

  /// No description provided for @chatTypeMessage.
  ///
  /// In en, this message translates to:
  /// **'Type a message'**
  String get chatTypeMessage;

  /// No description provided for @chatCompletedReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Order completed — messages are read-only'**
  String get chatCompletedReadOnly;

  /// No description provided for @cmsNoContent.
  ///
  /// In en, this message translates to:
  /// **'No content available at the moment.'**
  String get cmsNoContent;

  /// No description provided for @referralCodeShort.
  ///
  /// In en, this message translates to:
  /// **'Code: {code}'**
  String referralCodeShort(String code);

  /// No description provided for @referralShareEarnAmount.
  ///
  /// In en, this message translates to:
  /// **'Share & earn {amount}'**
  String referralShareEarnAmount(String amount);

  /// No description provided for @referralShareEarn.
  ///
  /// In en, this message translates to:
  /// **'Share & earn rewards'**
  String get referralShareEarn;

  /// No description provided for @referralInviteHeadlineNoAmount.
  ///
  /// In en, this message translates to:
  /// **'Invite a friend, earn rewards'**
  String get referralInviteHeadlineNoAmount;

  /// No description provided for @referralYouGet.
  ///
  /// In en, this message translates to:
  /// **'YOU GET'**
  String get referralYouGet;

  /// No description provided for @referralFriendGets.
  ///
  /// In en, this message translates to:
  /// **'Your friend gets {amount} on 1st order'**
  String referralFriendGets(String amount);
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
      <String>['en', 'hi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
