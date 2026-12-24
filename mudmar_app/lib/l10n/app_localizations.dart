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
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @privacyPolicyLink.
  ///
  /// In ar, this message translates to:
  /// **'سياسة الخصوصية'**
  String get privacyPolicyLink;

  /// No description provided for @deleteAccountLink.
  ///
  /// In ar, this message translates to:
  /// **'طلب حذف الحساب'**
  String get deleteAccountLink;

  /// No description provided for @nextReservation.
  ///
  /// In ar, this message translates to:
  /// **'حجزك القادم'**
  String get nextReservation;

  /// No description provided for @bookAgainAction.
  ///
  /// In ar, this message translates to:
  /// **'إعادة الحجز'**
  String get bookAgainAction;

  /// No description provided for @renewMembershipAction.
  ///
  /// In ar, this message translates to:
  /// **'تجديد الاشتراك'**
  String get renewMembershipAction;

  /// No description provided for @pendingFilter.
  ///
  /// In ar, this message translates to:
  /// **'قيد الانتظار'**
  String get pendingFilter;

  /// No description provided for @bookingModeTitle.
  ///
  /// In ar, this message translates to:
  /// **'كيف تود الحجز؟'**
  String get bookingModeTitle;

  /// No description provided for @choosePackage.
  ///
  /// In ar, this message translates to:
  /// **'اختر باقة'**
  String get choosePackage;

  /// No description provided for @bookTime.
  ///
  /// In ar, this message translates to:
  /// **'احجز موعدًا'**
  String get bookTime;

  /// No description provided for @paymentMethod.
  ///
  /// In ar, this message translates to:
  /// **'طريقة الدفع'**
  String get paymentMethod;

  /// No description provided for @payOnline.
  ///
  /// In ar, this message translates to:
  /// **'الدفع عبر البطاقة'**
  String get payOnline;

  /// No description provided for @onlineConfirmation.
  ///
  /// In ar, this message translates to:
  /// **'يُؤكّد حجزك تلقائيًا بعد الدفع.'**
  String get onlineConfirmation;

  /// No description provided for @checkingPayment.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ التحقق من الدفع'**
  String get checkingPayment;

  /// No description provided for @paymentFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر الدفع'**
  String get paymentFailed;

  /// No description provided for @paymentPending.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار الدفع'**
  String get paymentPending;

  /// No description provided for @paymentReview.
  ///
  /// In ar, this message translates to:
  /// **'الدفع يحتاج إلى مراجعة. يرجى التواصل مع الدعم بخصوص هذا الحجز.'**
  String get paymentReview;

  /// No description provided for @paymentReceived.
  ///
  /// In ar, this message translates to:
  /// **'تم الدفع'**
  String get paymentReceived;

  /// No description provided for @checkAgain.
  ///
  /// In ar, this message translates to:
  /// **'تحقق مرة أخرى'**
  String get checkAgain;

  /// No description provided for @payToConfirm.
  ///
  /// In ar, this message translates to:
  /// **'ادفع إلكترونيًا لتأكيد الحجز'**
  String get payToConfirm;

  /// No description provided for @switchToOnlineMessage.
  ///
  /// In ar, this message translates to:
  /// **'يتوقف تأكيد المكان مؤقتًا أثناء الدفع. إذا أغلقت الصفحة دون دفع أو فشلت العملية، يمكن للمكان تأكيد الحجز بعد التحقق من حالة الدفع.'**
  String get switchToOnlineMessage;

  /// No description provided for @resumePayment.
  ///
  /// In ar, this message translates to:
  /// **'متابعة الدفع'**
  String get resumePayment;

  /// No description provided for @paymentUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر فتح صفحة الدفع. حاول مرة أخرى.'**
  String get paymentUnavailable;

  /// No description provided for @enableLocationServicesOnYourDeviceThen.
  ///
  /// In ar, this message translates to:
  /// **'فعّل خدمة الموقع في جهازك ثم أعد المحاولة'**
  String get enableLocationServicesOnYourDeviceThen;

  /// No description provided for @allowLocationAccessToSeeNearbyPlaces.
  ///
  /// In ar, this message translates to:
  /// **'اسمح بالوصول إلى الموقع لعرض الأماكن القريبة'**
  String get allowLocationAccessToSeeNearbyPlaces;

  /// No description provided for @enableLocationPermissionForMudmarInApp.
  ///
  /// In ar, this message translates to:
  /// **'فعّل إذن الموقع لمضمار من إعدادات التطبيق'**
  String get enableLocationPermissionForMudmarInApp;

  /// No description provided for @unableToFindYourLocationTryAgain.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحديد موقعك. حاول في مكان مفتوح ثم أعد المحاولة'**
  String get unableToFindYourLocationTryAgain;

  /// No description provided for @formattedValue.
  ///
  /// In ar, this message translates to:
  /// **'، '**
  String get formattedValue;

  /// No description provided for @mudmar.
  ///
  /// In ar, this message translates to:
  /// **'مضمار'**
  String get mudmar;

  /// No description provided for @unableToVerifyYourAccountPleaseTry.
  ///
  /// In ar, this message translates to:
  /// **'تعذر التحقق من الحساب. حاول مرة أخرى.'**
  String get unableToVerifyYourAccountPleaseTry;

  /// No description provided for @tooManyRequestsWaitAMomentAnd.
  ///
  /// In ar, this message translates to:
  /// **'طلبات كثيرة. انتظر قليلًا وحاول مجددًا.'**
  String get tooManyRequestsWaitAMomentAnd;

  /// No description provided for @unableToCompleteTheRequest.
  ///
  /// In ar, this message translates to:
  /// **'تعذر إكمال الطلب.'**
  String get unableToCompleteTheRequest;

  /// No description provided for @unableToConnectCheckYourConnectionAnd.
  ///
  /// In ar, this message translates to:
  /// **'تعذر الاتصال. تحقق من اتصالك وحاول مجددًا.'**
  String get unableToConnectCheckYourConnectionAnd;

  /// No description provided for @unableToSignOutPleaseTryAgain.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تسجيل الخروج. حاول مرة أخرى.'**
  String get unableToSignOutPleaseTryAgain;

  /// No description provided for @editEmailAddress.
  ///
  /// In ar, this message translates to:
  /// **'تعديل البريد الإلكتروني'**
  String get editEmailAddress;

  /// No description provided for @cancel.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancel;

  /// No description provided for @sendCode.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الرمز'**
  String get sendCode;

  /// No description provided for @reEnterYourPassword.
  ///
  /// In ar, this message translates to:
  /// **'أعد إدخال كلمة المرور'**
  String get reEnterYourPassword;

  /// No description provided for @atLeastCharacters.
  ///
  /// In ar, this message translates to:
  /// **'٨ حرفًا على الأقل'**
  String get atLeastCharacters;

  /// No description provided for @firstName.
  ///
  /// In ar, this message translates to:
  /// **'الاسم الأول'**
  String get firstName;

  /// No description provided for @ahmed.
  ///
  /// In ar, this message translates to:
  /// **'أحمد'**
  String get ahmed;

  /// No description provided for @alotaibi.
  ///
  /// In ar, this message translates to:
  /// **'العتيبي'**
  String get alotaibi;

  /// No description provided for @thisFieldIsRequired.
  ///
  /// In ar, this message translates to:
  /// **'هذا الحقل مطلوب'**
  String get thisFieldIsRequired;

  /// No description provided for @enterAValidEmailAddress.
  ///
  /// In ar, this message translates to:
  /// **'أدخل بريدًا إلكترونيًا صحيحًا'**
  String get enterAValidEmailAddress;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In ar, this message translates to:
  /// **'كلمتا المرور غير متطابقتين'**
  String get passwordsDoNotMatch;

  /// No description provided for @charactersWithUppercaseAndLowercaseLettersAnd.
  ///
  /// In ar, this message translates to:
  /// **'٨ حرفًا تشمل أحرفًا كبيرة وصغيرة وأرقامًا'**
  String get charactersWithUppercaseAndLowercaseLettersAnd;

  /// No description provided for @yourNextPlaceStartsHere.
  ///
  /// In ar, this message translates to:
  /// **'اختيار مكانك يبدأ من هنا'**
  String get yourNextPlaceStartsHere;

  /// No description provided for @weSentAVerificationCodeTo.
  ///
  /// In ar, this message translates to:
  /// **'أرسلنا رمز التحقق إلى'**
  String get weSentAVerificationCodeTo;

  /// No description provided for @digitVerificationCode.
  ///
  /// In ar, this message translates to:
  /// **'رمز التحقق المكوّن من ٦ أرقام'**
  String get digitVerificationCode;

  /// No description provided for @enterTheDigitCode.
  ///
  /// In ar, this message translates to:
  /// **'أدخل الرمز المكوّن من ٦ أرقام'**
  String get enterTheDigitCode;

  /// No description provided for @keepYourFavouritesWithYou.
  ///
  /// In ar, this message translates to:
  /// **'خلّ اختياراتك معك'**
  String get keepYourFavouritesWithYou;

  /// No description provided for @signInForMoreFeatures.
  ///
  /// In ar, this message translates to:
  /// **'سجّل دخولك لمزيد من المزايا'**
  String get signInForMoreFeatures;

  /// No description provided for @welcomeBack.
  ///
  /// In ar, this message translates to:
  /// **'أهلًا بعودتك'**
  String get welcomeBack;

  /// No description provided for @phoneCodeInstructions.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رقم جوالك لنرسل لك رمز التحقق'**
  String get phoneCodeInstructions;

  /// No description provided for @signInAndContinueYourJourney.
  ///
  /// In ar, this message translates to:
  /// **'ادخل لحسابك وكمّل رحلتك'**
  String get signInAndContinueYourJourney;

  /// No description provided for @joinMudmar.
  ///
  /// In ar, this message translates to:
  /// **'انضم إلى مضمار'**
  String get joinMudmar;

  /// No description provided for @oneAccountForYourPlacesAndExperiences.
  ///
  /// In ar, this message translates to:
  /// **'حساب واحد لاختياراتك وتجاربك'**
  String get oneAccountForYourPlacesAndExperiences;

  /// No description provided for @checkYourEmail.
  ///
  /// In ar, this message translates to:
  /// **'تحقّق من بريدك'**
  String get checkYourEmail;

  /// No description provided for @justOneMoreStep.
  ///
  /// In ar, this message translates to:
  /// **'باقي خطوة واحدة'**
  String get justOneMoreStep;

  /// No description provided for @back.
  ///
  /// In ar, this message translates to:
  /// **'رجوع'**
  String get back;

  /// No description provided for @yourFavouritesAndExperiencesTogether.
  ///
  /// In ar, this message translates to:
  /// **'مفضلتك وتجاربك، في مكان واحد'**
  String get yourFavouritesAndExperiencesTogether;

  /// No description provided for @savePlacesWriteReviewsAndManageYour.
  ///
  /// In ar, this message translates to:
  /// **'حسابك يتيح لك حفظ الأماكن، كتابة التقييمات، ومتابعة الاشتراكات.'**
  String get savePlacesWriteReviewsAndManageYour;

  /// No description provided for @signIn.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول'**
  String get signIn;

  /// No description provided for @createAnAccount.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء حساب جديد'**
  String get createAnAccount;

  /// No description provided for @saveFavouritesShareYourExperienceAndTrack.
  ///
  /// In ar, this message translates to:
  /// **'احفظ المفضلة، شارك تجربتك، وتابع اشتراكاتك.'**
  String get saveFavouritesShareYourExperienceAndTrack;

  /// No description provided for @lastName.
  ///
  /// In ar, this message translates to:
  /// **'اسم العائلة'**
  String get lastName;

  /// No description provided for @emailAddress.
  ///
  /// In ar, this message translates to:
  /// **'البريد الإلكتروني'**
  String get emailAddress;

  /// No description provided for @password.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور'**
  String get password;

  /// No description provided for @confirmPassword.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد كلمة المرور'**
  String get confirmPassword;

  /// No description provided for @createAccount.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء الحساب'**
  String get createAccount;

  /// No description provided for @verifyEmail.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد البريد الإلكتروني'**
  String get verifyEmail;

  /// No description provided for @newToMudmarCreateAnAccount.
  ///
  /// In ar, this message translates to:
  /// **'جديد في مضمار؟ إنشاء حساب'**
  String get newToMudmarCreateAnAccount;

  /// No description provided for @alreadyHaveAnAccountSignIn.
  ///
  /// In ar, this message translates to:
  /// **'عندك حساب؟ تسجيل الدخول'**
  String get alreadyHaveAnAccountSignIn;

  /// No description provided for @didnTReceiveACodeResendIn.
  ///
  /// In ar, this message translates to:
  /// **'لم يصلك الرمز؟ أعد الإرسال بعد ٠:{arg0}'**
  String didnTReceiveACodeResendIn(String arg0);

  /// No description provided for @didnTReceiveACodeResend.
  ///
  /// In ar, this message translates to:
  /// **'لم يصلك الرمز؟ أعد الإرسال'**
  String get didnTReceiveACodeResend;

  /// No description provided for @continueAsAGuest.
  ///
  /// In ar, this message translates to:
  /// **'أكمل التصفح كضيف'**
  String get continueAsAGuest;

  /// No description provided for @unableToLoadFavouritesPleaseTryAgain.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل المفضلة. حاول مرة أخرى.'**
  String get unableToLoadFavouritesPleaseTryAgain;

  /// No description provided for @signInToSaveFavourites.
  ///
  /// In ar, this message translates to:
  /// **'سجل الدخول لحفظ المفضلة.'**
  String get signInToSaveFavourites;

  /// No description provided for @unableToSaveFavouritesPleaseTryAgain.
  ///
  /// In ar, this message translates to:
  /// **'تعذر حفظ المفضلة. حاول مرة أخرى.'**
  String get unableToSaveFavouritesPleaseTryAgain;

  /// No description provided for @month.
  ///
  /// In ar, this message translates to:
  /// **'شهر'**
  String get month;

  /// No description provided for @year.
  ///
  /// In ar, this message translates to:
  /// **'سنة'**
  String get year;

  /// No description provided for @days.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{{arg0} يوم} two{يومان} few{{arg0} أيام} many{{arg0} يومًا} other{{arg0} يومًا}}'**
  String days(String arg0, num count);

  /// No description provided for @package.
  ///
  /// In ar, this message translates to:
  /// **'باقة'**
  String get package;

  /// No description provided for @openHours.
  ///
  /// In ar, this message translates to:
  /// **'مفتوح ٢٤ ساعة'**
  String get openHours;

  /// No description provided for @sunday.
  ///
  /// In ar, this message translates to:
  /// **'الأحد'**
  String get sunday;

  /// No description provided for @monday.
  ///
  /// In ar, this message translates to:
  /// **'الاثنين'**
  String get monday;

  /// No description provided for @tuesday.
  ///
  /// In ar, this message translates to:
  /// **'الثلاثاء'**
  String get tuesday;

  /// No description provided for @wednesday.
  ///
  /// In ar, this message translates to:
  /// **'الأربعاء'**
  String get wednesday;

  /// No description provided for @thursday.
  ///
  /// In ar, this message translates to:
  /// **'الخميس'**
  String get thursday;

  /// No description provided for @friday.
  ///
  /// In ar, this message translates to:
  /// **'الجمعة'**
  String get friday;

  /// No description provided for @saturday.
  ///
  /// In ar, this message translates to:
  /// **'السبت'**
  String get saturday;

  /// No description provided for @openingHoursUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'ساعات العمل غير متاحة'**
  String get openingHoursUnavailable;

  /// No description provided for @closed.
  ///
  /// In ar, this message translates to:
  /// **'مغلق'**
  String get closed;

  /// No description provided for @openNowClosesAt.
  ///
  /// In ar, this message translates to:
  /// **'مفتوح الآن · يغلق {arg0}'**
  String openNowClosesAt(String arg0);

  /// No description provided for @closedNow.
  ///
  /// In ar, this message translates to:
  /// **'مغلق الآن'**
  String get closedNow;

  /// No description provided for @closedNowOpensAt.
  ///
  /// In ar, this message translates to:
  /// **'مغلق الآن · يفتح {arg0}'**
  String closedNowOpensAt(String arg0);

  /// No description provided for @noReviewsYet.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد تقييمات بعد'**
  String get noReviewsYet;

  /// No description provided for @meters.
  ///
  /// In ar, this message translates to:
  /// **'{arg0} متر'**
  String meters(String arg0);

  /// No description provided for @priceUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'السعر غير متاح'**
  String get priceUnavailable;

  /// No description provided for @sar.
  ///
  /// In ar, this message translates to:
  /// **'{arg0} ر.س{arg1}'**
  String sar(String arg0, String arg1);

  /// No description provided for @nearestToYou.
  ///
  /// In ar, this message translates to:
  /// **'الأقرب إليك'**
  String get nearestToYou;

  /// No description provided for @startWithPlacesClosestToYourLocation.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ بالأماكن الأقرب إلى موقعك'**
  String get startWithPlacesClosestToYourLocation;

  /// No description provided for @highestRated.
  ///
  /// In ar, this message translates to:
  /// **'الأعلى تقييمًا'**
  String get highestRated;

  /// No description provided for @startWithTheHighestRatedPlaces.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ بالأماكن ذات التقييم الأعلى'**
  String get startWithTheHighestRatedPlaces;

  /// No description provided for @lowestPrice.
  ///
  /// In ar, this message translates to:
  /// **'الأقل سعرًا'**
  String get lowestPrice;

  /// No description provided for @startWithTheLowestPrices.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ بالأسعار الأقل'**
  String get startWithTheLowestPrices;

  /// No description provided for @sar2.
  ///
  /// In ar, this message translates to:
  /// **'{arg0} ر.س'**
  String sar2(String arg0);

  /// No description provided for @aboutSarMonth.
  ///
  /// In ar, this message translates to:
  /// **'حوالي {arg0} ر.س / شهر'**
  String aboutSarMonth(String arg0);

  /// No description provided for @findingYourLocation.
  ///
  /// In ar, this message translates to:
  /// **'جاري تحديد موقعك…'**
  String get findingYourLocation;

  /// No description provided for @setYourCurrentLocation.
  ///
  /// In ar, this message translates to:
  /// **'حدد موقعك الحالي'**
  String get setYourCurrentLocation;

  /// No description provided for @areaNameUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'اسم المنطقة غير متاح'**
  String get areaNameUnavailable;

  /// No description provided for @chooseHowYouTrain.
  ///
  /// In ar, this message translates to:
  /// **'اختر طريقتك للتمرين'**
  String get chooseHowYouTrain;

  /// No description provided for @browseByCategory.
  ///
  /// In ar, this message translates to:
  /// **'تصفح حسب الفئة'**
  String get browseByCategory;

  /// No description provided for @browsePlaces.
  ///
  /// In ar, this message translates to:
  /// **'استعرض الأماكن'**
  String get browsePlaces;

  /// No description provided for @sportsVenuesAroundYourLocation.
  ///
  /// In ar, this message translates to:
  /// **'أماكن رياضية حول موقعك'**
  String get sportsVenuesAroundYourLocation;

  /// No description provided for @nearMe.
  ///
  /// In ar, this message translates to:
  /// **'بالقرب مني'**
  String get nearMe;

  /// No description provided for @km2.
  ///
  /// In ar, this message translates to:
  /// **'{arg0} كم'**
  String km2(String arg0);

  /// No description provided for @openNow.
  ///
  /// In ar, this message translates to:
  /// **'مفتوح الآن'**
  String get openNow;

  /// No description provided for @setYourLocationToSeeNearbyPlaces.
  ///
  /// In ar, this message translates to:
  /// **'حدد موقعك لعرض الأماكن القريبة'**
  String get setYourLocationToSeeNearbyPlaces;

  /// No description provided for @sortResults.
  ///
  /// In ar, this message translates to:
  /// **'ترتيب النتائج'**
  String get sortResults;

  /// No description provided for @chooseHowPlacesAreOrdered.
  ///
  /// In ar, this message translates to:
  /// **'اختر كيف تحب أن تظهر الأماكن'**
  String get chooseHowPlacesAreOrdered;

  /// No description provided for @setYourLocationToSortByDistance.
  ///
  /// In ar, this message translates to:
  /// **'حدد موقعك لترتيب الأماكن حسب القرب'**
  String get setYourLocationToSortByDistance;

  /// No description provided for @applySorting.
  ///
  /// In ar, this message translates to:
  /// **'تطبيق الترتيب'**
  String get applySorting;

  /// No description provided for @priceRange.
  ///
  /// In ar, this message translates to:
  /// **'نطاق السعر'**
  String get priceRange;

  /// No description provided for @fromSar.
  ///
  /// In ar, this message translates to:
  /// **'من · ر.س'**
  String get fromSar;

  /// No description provided for @enterAValidPrice.
  ///
  /// In ar, this message translates to:
  /// **'أدخل سعرًا صحيحًا'**
  String get enterAValidPrice;

  /// No description provided for @toNoLimit.
  ///
  /// In ar, this message translates to:
  /// **'إلى · بلا حد'**
  String get toNoLimit;

  /// No description provided for @enterAValidMaximumPrice.
  ///
  /// In ar, this message translates to:
  /// **'أدخل حدًا أعلى صحيحًا'**
  String get enterAValidMaximumPrice;

  /// No description provided for @confirm.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد'**
  String get confirm;

  /// No description provided for @filters.
  ///
  /// In ar, this message translates to:
  /// **'التصفية'**
  String get filters;

  /// No description provided for @membershipDuration.
  ///
  /// In ar, this message translates to:
  /// **'مدة الاشتراك'**
  String get membershipDuration;

  /// No description provided for @months.
  ///
  /// In ar, this message translates to:
  /// **'٣ أشهر'**
  String get months;

  /// No description provided for @week.
  ///
  /// In ar, this message translates to:
  /// **'أسبوع'**
  String get week;

  /// No description provided for @day.
  ///
  /// In ar, this message translates to:
  /// **'يوم'**
  String get day;

  /// No description provided for @monthlyPrice.
  ///
  /// In ar, this message translates to:
  /// **'السعر الشهري'**
  String get monthlyPrice;

  /// No description provided for @sar3.
  ///
  /// In ar, this message translates to:
  /// **'{arg0} — {arg1} ر.س'**
  String sar3(String arg0, String arg1);

  /// No description provided for @minimumMaximum.
  ///
  /// In ar, this message translates to:
  /// **'الحد الأدنى — الحد الأعلى'**
  String get minimumMaximum;

  /// No description provided for @section.
  ///
  /// In ar, this message translates to:
  /// **'القسم'**
  String get section;

  /// No description provided for @all.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get all;

  /// No description provided for @menOnly.
  ///
  /// In ar, this message translates to:
  /// **'للرجال فقط'**
  String get menOnly;

  /// No description provided for @womenOnly.
  ///
  /// In ar, this message translates to:
  /// **'للنساء فقط'**
  String get womenOnly;

  /// No description provided for @menAndWomen.
  ///
  /// In ar, this message translates to:
  /// **'للرجال والنساء'**
  String get menAndWomen;

  /// No description provided for @rating.
  ///
  /// In ar, this message translates to:
  /// **'التقييم'**
  String get rating;

  /// No description provided for @andAbove.
  ///
  /// In ar, this message translates to:
  /// **'{arg0} وأكثر'**
  String andAbove(String arg0);

  /// No description provided for @searchRadiusKm.
  ///
  /// In ar, this message translates to:
  /// **'نطاق البحث · ٧ كم'**
  String get searchRadiusKm;

  /// No description provided for @searchRadius.
  ///
  /// In ar, this message translates to:
  /// **'نطاق البحث'**
  String get searchRadius;

  /// No description provided for @kmFromYourSelectedLocation.
  ///
  /// In ar, this message translates to:
  /// **'{arg0} كم من موقعك المحدد'**
  String kmFromYourSelectedLocation(String arg0);

  /// No description provided for @refineYourSearch.
  ///
  /// In ar, this message translates to:
  /// **'خصّص بحثك'**
  String get refineYourSearch;

  /// No description provided for @filter.
  ///
  /// In ar, this message translates to:
  /// **'تصفية'**
  String get filter;

  /// No description provided for @clearAll.
  ///
  /// In ar, this message translates to:
  /// **'مسح الكل'**
  String get clearAll;

  /// No description provided for @showFiltersInFullScreen.
  ///
  /// In ar, this message translates to:
  /// **'عرض التصفية بصفحة كاملة'**
  String get showFiltersInFullScreen;

  /// No description provided for @closeFilters.
  ///
  /// In ar, this message translates to:
  /// **'إغلاق التصفية'**
  String get closeFilters;

  /// No description provided for @amenitiesAndServices.
  ///
  /// In ar, this message translates to:
  /// **'الميزات والخدمات'**
  String get amenitiesAndServices;

  /// No description provided for @unableToLoadAmenitiesAndServices.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل الميزات والخدمات'**
  String get unableToLoadAmenitiesAndServices;

  /// No description provided for @tryAgain.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get tryAgain;

  /// No description provided for @noAmenitiesOrServicesAvailable.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد ميزات وخدمات متاحة حاليًا'**
  String get noAmenitiesOrServicesAvailable;

  /// No description provided for @allSections.
  ///
  /// In ar, this message translates to:
  /// **'جميع الأقسام'**
  String get allSections;

  /// No description provided for @noLimit.
  ///
  /// In ar, this message translates to:
  /// **'بلا حد'**
  String get noLimit;

  /// No description provided for @fromSar2.
  ///
  /// In ar, this message translates to:
  /// **'من · {arg0} ر.س'**
  String fromSar2(String arg0);

  /// No description provided for @to.
  ///
  /// In ar, this message translates to:
  /// **'إلى · {arg0}'**
  String to(String arg0);

  /// No description provided for @km3.
  ///
  /// In ar, this message translates to:
  /// **'٧ كم'**
  String get km3;

  /// No description provided for @showResults.
  ///
  /// In ar, this message translates to:
  /// **'عرض النتائج'**
  String get showResults;

  /// No description provided for @loadingAmenitiesAndServices.
  ///
  /// In ar, this message translates to:
  /// **'جاري تحميل الميزات والخدمات'**
  String get loadingAmenitiesAndServices;

  /// No description provided for @unableToLoadBookingOptions.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل خيارات الحجز'**
  String get unableToLoadBookingOptions;

  /// No description provided for @noResourcesAvailableToBook.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد موارد متاحة للحجز'**
  String get noResourcesAvailableToBook;

  /// No description provided for @courtOrSpace.
  ///
  /// In ar, this message translates to:
  /// **'الملعب أو المساحة'**
  String get courtOrSpace;

  /// No description provided for @showMoreSpaces.
  ///
  /// In ar, this message translates to:
  /// **'عرض المزيد من المساحات'**
  String get showMoreSpaces;

  /// No description provided for @minutes.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{{arg0} دقيقة} two{دقيقتان} few{{arg0} دقائق} many{{arg0} دقيقة} other{{arg0} دقيقة}}'**
  String minutes(String arg0, num count);

  /// No description provided for @selectDate.
  ///
  /// In ar, this message translates to:
  /// **'اختيار التاريخ'**
  String get selectDate;

  /// No description provided for @change.
  ///
  /// In ar, this message translates to:
  /// **'تغيير'**
  String get change;

  /// No description provided for @availableTimes.
  ///
  /// In ar, this message translates to:
  /// **'الفترات المتاحة'**
  String get availableTimes;

  /// No description provided for @noBookingDurationsAvailableForThisSpace.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مدد حجز متاحة لهذه المساحة'**
  String get noBookingDurationsAvailableForThisSpace;

  /// No description provided for @booked.
  ///
  /// In ar, this message translates to:
  /// **'محجوز'**
  String get booked;

  /// No description provided for @unableToLoadAvailableTimes.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل الفترات'**
  String get unableToLoadAvailableTimes;

  /// No description provided for @noTimesAvailableOnThisDayChoose.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد فترات متاحة لهذا اليوم. اختر يومًا آخر.'**
  String get noTimesAvailableOnThisDayChoose;

  /// No description provided for @showMoreTimes.
  ///
  /// In ar, this message translates to:
  /// **'عرض المزيد من الفترات'**
  String get showMoreTimes;

  /// No description provided for @chooseDateAndTime.
  ///
  /// In ar, this message translates to:
  /// **'اختر التاريخ والوقت'**
  String get chooseDateAndTime;

  /// No description provided for @continueBooking.
  ///
  /// In ar, this message translates to:
  /// **'متابعة الحجز'**
  String get continueBooking;

  /// No description provided for @weCouldnTFindThisPlaceIn.
  ///
  /// In ar, this message translates to:
  /// **'لم نجد هذا المكان في السعودية. جرّب اسمًا آخر.'**
  String get weCouldnTFindThisPlaceIn;

  /// No description provided for @unableToSearchForPlacesPleaseTry.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر البحث عن الأماكن. أعد المحاولة.'**
  String get unableToSearchForPlacesPleaseTry;

  /// No description provided for @unableToLocateThisPlaceChooseA.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحديد المكان. اختر مكانًا داخل السعودية.'**
  String get unableToLocateThisPlaceChooseA;

  /// No description provided for @unableToLoadTheMap.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل الخريطة'**
  String get unableToLoadTheMap;

  /// No description provided for @googleMapsIsCurrentlyUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'خريطة Google غير متاحة حاليًا'**
  String get googleMapsIsCurrentlyUnavailable;

  /// No description provided for @searchForALocation.
  ///
  /// In ar, this message translates to:
  /// **'ابحث عن موقع'**
  String get searchForALocation;

  /// No description provided for @clearSearch.
  ///
  /// In ar, this message translates to:
  /// **'مسح البحث'**
  String get clearSearch;

  /// No description provided for @myCurrentLocation.
  ///
  /// In ar, this message translates to:
  /// **'موقعي الحالي'**
  String get myCurrentLocation;

  /// No description provided for @allowLocationAccessOrSearchForA.
  ///
  /// In ar, this message translates to:
  /// **'اسمح باستخدام الموقع أو ابحث عن مكان في السعودية'**
  String get allowLocationAccessOrSearchForA;

  /// No description provided for @findMyLocationAgain.
  ///
  /// In ar, this message translates to:
  /// **'إعادة تحديد موقعي'**
  String get findMyLocationAgain;

  /// No description provided for @unableToLoadPlaces.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل الأماكن'**
  String get unableToLoadPlaces;

  /// No description provided for @unableToLoadSomePlaces.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل بعض الأماكن'**
  String get unableToLoadSomePlaces;

  /// No description provided for @noPlacesMatchYourSearchWithinKm.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أماكن تطابق بحثك ضمن {radius} كم'**
  String noPlacesMatchYourSearchWithinKm(String radius);

  /// No description provided for @adjustFilters.
  ///
  /// In ar, this message translates to:
  /// **'تعديل التصفية'**
  String get adjustFilters;

  /// No description provided for @openSettings.
  ///
  /// In ar, this message translates to:
  /// **'فتح الإعدادات'**
  String get openSettings;

  /// No description provided for @unrated.
  ///
  /// In ar, this message translates to:
  /// **'بلا تقييم'**
  String get unrated;

  /// No description provided for @noDataAvailable.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد بيانات متاحة حاليًا'**
  String get noDataAvailable;

  /// No description provided for @unableToLoadData.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل البيانات'**
  String get unableToLoadData;

  /// No description provided for @showMore.
  ///
  /// In ar, this message translates to:
  /// **'عرض المزيد'**
  String get showMore;

  /// No description provided for @chooseYourPackage.
  ///
  /// In ar, this message translates to:
  /// **'اختر باقتك'**
  String get chooseYourPackage;

  /// No description provided for @chooseTheRightPackageForYou.
  ///
  /// In ar, this message translates to:
  /// **'اختر الباقة المناسبة لك'**
  String get chooseTheRightPackageForYou;

  /// No description provided for @packageIncludes.
  ///
  /// In ar, this message translates to:
  /// **'تشمل الباقة'**
  String get packageIncludes;

  /// No description provided for @pricesMayChangeTheVenueConfirmsThe.
  ///
  /// In ar, this message translates to:
  /// **'الأسعار قابلة للتحديث. يؤكد المكان السعر النهائي وتفاصيل الباقة قبل التفعيل.'**
  String get pricesMayChangeTheVenueConfirmsThe;

  /// No description provided for @chooseAPackageToContinue.
  ///
  /// In ar, this message translates to:
  /// **'اختر باقة للمتابعة'**
  String get chooseAPackageToContinue;

  /// No description provided for @totalFor.
  ///
  /// In ar, this message translates to:
  /// **'الإجمالي لـ {arg0}'**
  String totalFor(String arg0);

  /// No description provided for @continue2.
  ///
  /// In ar, this message translates to:
  /// **'متابعة · {arg0}'**
  String continue2(String arg0);

  /// No description provided for @venuePhotos.
  ///
  /// In ar, this message translates to:
  /// **'صور المكان'**
  String get venuePhotos;

  /// No description provided for @unableToLoadPhotos.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل الصور'**
  String get unableToLoadPhotos;

  /// No description provided for @thisVenueHasnTAddedPhotosYet.
  ///
  /// In ar, this message translates to:
  /// **'لم يضف المكان صورًا بعد'**
  String get thisVenueHasnTAddedPhotosYet;

  /// No description provided for @photo.
  ///
  /// In ar, this message translates to:
  /// **'صورة {arg0}'**
  String photo(String arg0);

  /// No description provided for @swipeToBrowsePhotos.
  ///
  /// In ar, this message translates to:
  /// **'مرّر لاستعراض الصور'**
  String get swipeToBrowsePhotos;

  /// No description provided for @unableToLoadMorePhotos.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل المزيد من الصور'**
  String get unableToLoadMorePhotos;

  /// No description provided for @showMorePhotos.
  ///
  /// In ar, this message translates to:
  /// **'عرض المزيد من الصور'**
  String get showMorePhotos;

  /// No description provided for @venueBranches.
  ///
  /// In ar, this message translates to:
  /// **'فروع المكان'**
  String get venueBranches;

  /// No description provided for @branches.
  ///
  /// In ar, this message translates to:
  /// **'{arg0} فروع{arg1}'**
  String branches(String arg0, String arg1);

  /// No description provided for @viewBranchesOnTheMap.
  ///
  /// In ar, this message translates to:
  /// **'شاهد الفروع على الخريطة'**
  String get viewBranchesOnTheMap;

  /// No description provided for @directions.
  ///
  /// In ar, this message translates to:
  /// **'الاتجاهات'**
  String get directions;

  /// No description provided for @trainingAndWellness.
  ///
  /// In ar, this message translates to:
  /// **'التدريب والعافية'**
  String get trainingAndWellness;

  /// No description provided for @trainer.
  ///
  /// In ar, this message translates to:
  /// **'مدرب'**
  String get trainer;

  /// No description provided for @relaxation.
  ///
  /// In ar, this message translates to:
  /// **'الاسترخاء'**
  String get relaxation;

  /// No description provided for @pool.
  ///
  /// In ar, this message translates to:
  /// **'مسبح'**
  String get pool;

  /// No description provided for @sauna.
  ///
  /// In ar, this message translates to:
  /// **'ساونا'**
  String get sauna;

  /// No description provided for @comfortAtTheVenue.
  ///
  /// In ar, this message translates to:
  /// **'راحتك في المكان'**
  String get comfortAtTheVenue;

  /// No description provided for @services.
  ///
  /// In ar, this message translates to:
  /// **'الخدمات'**
  String get services;

  /// No description provided for @spacesForEveryone.
  ///
  /// In ar, this message translates to:
  /// **'مساحات للجميع'**
  String get spacesForEveryone;

  /// No description provided for @accessibility.
  ///
  /// In ar, this message translates to:
  /// **'إمكانية الوصول'**
  String get accessibility;

  /// No description provided for @otherFacilities.
  ///
  /// In ar, this message translates to:
  /// **'مرافق أخرى'**
  String get otherFacilities;

  /// No description provided for @facilitiesForYourWorkout.
  ///
  /// In ar, this message translates to:
  /// **'مرافق تدعم تمرينك'**
  String get facilitiesForYourWorkout;

  /// No description provided for @thisVenueHasnTAddedFacilitiesYet.
  ///
  /// In ar, this message translates to:
  /// **'لم يضف المكان مرافق بعد'**
  String get thisVenueHasnTAddedFacilitiesYet;

  /// No description provided for @onlyFacilitiesAvailableAtThisVenueAre.
  ///
  /// In ar, this message translates to:
  /// **'تُعرض المرافق المتوفرة في هذا المكان فقط.'**
  String get onlyFacilitiesAvailableAtThisVenueAre;

  /// No description provided for @searchResults.
  ///
  /// In ar, this message translates to:
  /// **'نتائج البحث'**
  String get searchResults;

  /// No description provided for @findingTheBestOptionsForYou.
  ///
  /// In ar, this message translates to:
  /// **'نبحث لك عن أفضل الخيارات'**
  String get findingTheBestOptionsForYou;

  /// No description provided for @letSFindOptionsThatSuitYou.
  ///
  /// In ar, this message translates to:
  /// **'لنبحث عن خيارات تناسبك'**
  String get letSFindOptionsThatSuitYou;

  /// No description provided for @availablePlaces.
  ///
  /// In ar, this message translates to:
  /// **'الأماكن المتاحة'**
  String get availablePlaces;

  /// No description provided for @withinKm.
  ///
  /// In ar, this message translates to:
  /// **'{arg0} · ضمن {arg1} كم'**
  String withinKm(String arg0, String arg1);

  /// No description provided for @placesForYou.
  ///
  /// In ar, this message translates to:
  /// **'{quantity, select, one {مكان واحد يناسبك} two {مكانين يناسبك} few {{arg0} أماكن تناسبك} other {{arg0} مكاناً يناسبك}}'**
  String placesForYou(String arg0, String quantity);

  /// No description provided for @searchingForPlaces.
  ///
  /// In ar, this message translates to:
  /// **'نبحث عن الأماكن…'**
  String get searchingForPlaces;

  /// No description provided for @sortBy.
  ///
  /// In ar, this message translates to:
  /// **'ترتيب حسب'**
  String get sortBy;

  /// No description provided for @mostVisited.
  ///
  /// In ar, this message translates to:
  /// **'الأكثر زيارة'**
  String get mostVisited;

  /// No description provided for @loadingPlaces.
  ///
  /// In ar, this message translates to:
  /// **'جاري تحميل الأماكن'**
  String get loadingPlaces;

  /// No description provided for @loadingOptionsNearYou.
  ///
  /// In ar, this message translates to:
  /// **'نحمّل الخيارات الأقرب إليك…'**
  String get loadingOptionsNearYou;

  /// No description provided for @widenYourSearch.
  ///
  /// In ar, this message translates to:
  /// **'نوسّع الدائرة؟'**
  String get widenYourSearch;

  /// No description provided for @checkYourInternetConnectionNthenTryAgain.
  ///
  /// In ar, this message translates to:
  /// **'تأكد من اتصالك بالإنترنت،\nثم حاول مرة أخرى.'**
  String get checkYourInternetConnectionNthenTryAgain;

  /// No description provided for @noSportsVenuesMatchYourChoicesNtry.
  ///
  /// In ar, this message translates to:
  /// **'لم نجد أماكن رياضية تطابق خياراتك.\nجرّب تخفيف التصفية أو تغيير الموقع.'**
  String get noSportsVenuesMatchYourChoicesNtry;

  /// No description provided for @backToDiscover.
  ///
  /// In ar, this message translates to:
  /// **'العودة للاكتشاف'**
  String get backToDiscover;

  /// No description provided for @changeLocation.
  ///
  /// In ar, this message translates to:
  /// **'تغيير الموقع'**
  String get changeLocation;

  /// No description provided for @browsePlacesFromTheHomeScreen.
  ///
  /// In ar, this message translates to:
  /// **'تصفح الأماكن من الصفحة الرئيسية'**
  String get browsePlacesFromTheHomeScreen;

  /// No description provided for @searchAnotherNeighbourhoodOrCity.
  ///
  /// In ar, this message translates to:
  /// **'ابحث في حي أو مدينة أخرى'**
  String get searchAnotherNeighbourhoodOrCity;

  /// No description provided for @unableToOpenTheLinkPleaseTry.
  ///
  /// In ar, this message translates to:
  /// **'تعذر فتح الرابط. حاول مرة أخرى.'**
  String get unableToOpenTheLinkPleaseTry;

  /// No description provided for @venueDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل المكان'**
  String get venueDetails;

  /// No description provided for @distanceAway.
  ///
  /// In ar, this message translates to:
  /// **'يبعد {arg0}'**
  String distanceAway(String arg0);

  /// No description provided for @removeFromFavourites.
  ///
  /// In ar, this message translates to:
  /// **'إزالة من المفضلة'**
  String get removeFromFavourites;

  /// No description provided for @addToFavourites.
  ///
  /// In ar, this message translates to:
  /// **'إضافة للمفضلة'**
  String get addToFavourites;

  /// No description provided for @photos.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{{arg0} صورة} two{صورتان} few{{arg0} صور} many{{arg0} صورة} other{{arg0} صورة}}'**
  String photos(String arg0, num count);

  /// No description provided for @branches2.
  ///
  /// In ar, this message translates to:
  /// **'الفروع'**
  String get branches2;

  /// No description provided for @forMen.
  ///
  /// In ar, this message translates to:
  /// **'للرجال'**
  String get forMen;

  /// No description provided for @forWomen.
  ///
  /// In ar, this message translates to:
  /// **'للنساء'**
  String get forWomen;

  /// No description provided for @forEveryone.
  ///
  /// In ar, this message translates to:
  /// **'للجميع'**
  String get forEveryone;

  /// No description provided for @viewComparison.
  ///
  /// In ar, this message translates to:
  /// **'عرض المقارنة'**
  String get viewComparison;

  /// No description provided for @continueComparison.
  ///
  /// In ar, this message translates to:
  /// **'متابعة المقارنة'**
  String get continueComparison;

  /// No description provided for @addToComparison.
  ///
  /// In ar, this message translates to:
  /// **'إضافة للمقارنة'**
  String get addToComparison;

  /// No description provided for @contactTheVenue.
  ///
  /// In ar, this message translates to:
  /// **'تواصل مع المكان'**
  String get contactTheVenue;

  /// No description provided for @yourSpaceForYourFavouriteActivity.
  ///
  /// In ar, this message translates to:
  /// **'مساحتك لنشاطك المفضّل'**
  String get yourSpaceForYourFavouriteActivity;

  /// No description provided for @thisVenueHasnTAddedADescription.
  ///
  /// In ar, this message translates to:
  /// **'لم يضف المكان وصفًا بعد.'**
  String get thisVenueHasnTAddedADescription;

  /// No description provided for @chooseYourPreferredDayAndTime.
  ///
  /// In ar, this message translates to:
  /// **'اختر اليوم والفترة المناسبة لك'**
  String get chooseYourPreferredDayAndTime;

  /// No description provided for @packagesAndPrices.
  ///
  /// In ar, this message translates to:
  /// **'الباقات والأسعار'**
  String get packagesAndPrices;

  /// No description provided for @allPackages.
  ///
  /// In ar, this message translates to:
  /// **'كل الباقات'**
  String get allPackages;

  /// No description provided for @noPackagesAvailable.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد باقات متاحة حاليًا'**
  String get noPackagesAvailable;

  /// No description provided for @popularChoice.
  ///
  /// In ar, this message translates to:
  /// **'الأكثر اختيارًا'**
  String get popularChoice;

  /// No description provided for @chooseThisPackage.
  ///
  /// In ar, this message translates to:
  /// **'اختيار هذه الباقة'**
  String get chooseThisPackage;

  /// No description provided for @everythingYouNeed.
  ///
  /// In ar, this message translates to:
  /// **'كل ما تحتاجه'**
  String get everythingYouNeed;

  /// No description provided for @allFacilities.
  ///
  /// In ar, this message translates to:
  /// **'كل المرافق'**
  String get allFacilities;

  /// No description provided for @noFacilitiesAddedYet.
  ///
  /// In ar, this message translates to:
  /// **'لم تُضف مرافق بعد'**
  String get noFacilitiesAddedYet;

  /// No description provided for @locationAndBranches.
  ///
  /// In ar, this message translates to:
  /// **'الموقع والفروع'**
  String get locationAndBranches;

  /// No description provided for @viewMap.
  ///
  /// In ar, this message translates to:
  /// **'عرض الخريطة'**
  String get viewMap;

  /// No description provided for @distanceFromYou.
  ///
  /// In ar, this message translates to:
  /// **'{arg0} من موقعك'**
  String distanceFromYou(String arg0);

  /// No description provided for @directionsToTheVenue.
  ///
  /// In ar, this message translates to:
  /// **'الاتجاهات إلى المكان'**
  String get directionsToTheVenue;

  /// No description provided for @visitorReviews.
  ///
  /// In ar, this message translates to:
  /// **'تقييمات الزوار'**
  String get visitorReviews;

  /// No description provided for @viewAll.
  ///
  /// In ar, this message translates to:
  /// **'عرض الكل'**
  String get viewAll;

  /// No description provided for @experiencesThatMakeADifference.
  ///
  /// In ar, this message translates to:
  /// **'تجارب تصنع الفرق'**
  String get experiencesThatMakeADifference;

  /// No description provided for @basedOnReviews.
  ///
  /// In ar, this message translates to:
  /// **'بناءً على {arg0} تقييمًا'**
  String basedOnReviews(String arg0);

  /// No description provided for @beTheFirstToShareYourExperience.
  ///
  /// In ar, this message translates to:
  /// **'كن أول من يشارك تجربته'**
  String get beTheFirstToShareYourExperience;

  /// No description provided for @viewAllReviews.
  ///
  /// In ar, this message translates to:
  /// **'عرض كل التقييمات'**
  String get viewAllReviews;

  /// No description provided for @writeAReview.
  ///
  /// In ar, this message translates to:
  /// **'اكتب تجربتك'**
  String get writeAReview;

  /// No description provided for @whatsapp.
  ///
  /// In ar, this message translates to:
  /// **'واتساب'**
  String get whatsapp;

  /// No description provided for @callTheVenue.
  ///
  /// In ar, this message translates to:
  /// **'اتصل بالمكان'**
  String get callTheVenue;

  /// No description provided for @from.
  ///
  /// In ar, this message translates to:
  /// **'يبدأ من'**
  String get from;

  /// No description provided for @chooseYourTime.
  ///
  /// In ar, this message translates to:
  /// **'اختر وقتك'**
  String get chooseYourTime;

  /// No description provided for @yourCurrentLocation.
  ///
  /// In ar, this message translates to:
  /// **'موقعك الحالي'**
  String get yourCurrentLocation;

  /// No description provided for @chooseYourCategory.
  ///
  /// In ar, this message translates to:
  /// **'اختر فئتك'**
  String get chooseYourCategory;

  /// No description provided for @reloadCategories.
  ///
  /// In ar, this message translates to:
  /// **'إعادة تحميل الفئات'**
  String get reloadCategories;

  /// No description provided for @placesWorthTrying.
  ///
  /// In ar, this message translates to:
  /// **'أماكن تستحق التجربة'**
  String get placesWorthTrying;

  /// No description provided for @browseAllCategories.
  ///
  /// In ar, this message translates to:
  /// **'تصفح جميع الفئات'**
  String get browseAllCategories;

  /// No description provided for @reloadMostVisitedPlaces.
  ///
  /// In ar, this message translates to:
  /// **'إعادة تحميل الأماكن الأكثر زيارة'**
  String get reloadMostVisitedPlaces;

  /// No description provided for @mostVisitedOnMudmar.
  ///
  /// In ar, this message translates to:
  /// **'الأكثر زيارة في مضمار'**
  String get mostVisitedOnMudmar;

  /// No description provided for @yourNextPlaceIsCloserThanYou.
  ///
  /// In ar, this message translates to:
  /// **'مكانك أقرب مما تتخيّل'**
  String get yourNextPlaceIsCloserThanYou;

  /// No description provided for @discoverPlacesAroundYouAndChooseNthe.
  ///
  /// In ar, this message translates to:
  /// **'اكتشف الأماكن حولك، واختر\nالمكان اللي يناسب يومك.'**
  String get discoverPlacesAroundYouAndChooseNthe;

  /// No description provided for @openMap.
  ///
  /// In ar, this message translates to:
  /// **'افتح الخريطة'**
  String get openMap;

  /// No description provided for @discoverPlacesNearYou.
  ///
  /// In ar, this message translates to:
  /// **'اكتشف الأماكن القريبة منك'**
  String get discoverPlacesNearYou;

  /// No description provided for @tapToSetYourCurrentLocation.
  ///
  /// In ar, this message translates to:
  /// **'اضغط لتحديد موقعك الحالي'**
  String get tapToSetYourCurrentLocation;

  /// No description provided for @reloadNearbyPlaces.
  ///
  /// In ar, this message translates to:
  /// **'إعادة تحميل الأماكن القريبة'**
  String get reloadNearbyPlaces;

  /// No description provided for @tryAnotherArea.
  ///
  /// In ar, this message translates to:
  /// **'نجرّب موقعًا آخر؟'**
  String get tryAnotherArea;

  /// No description provided for @noNearbyOpenNow.
  ///
  /// In ar, this message translates to:
  /// **'جرّب وقتًا آخر'**
  String get noNearbyOpenNow;

  /// No description provided for @noNearbyOpenWithinKm.
  ///
  /// In ar, this message translates to:
  /// **'لم نجد أماكن رياضية مفتوحة الآن ضمن {radius} كم.'**
  String noNearbyOpenWithinKm(String radius);

  /// No description provided for @showAllHours.
  ///
  /// In ar, this message translates to:
  /// **'عرض كل الأماكن'**
  String get showAllHours;

  /// No description provided for @expandNearbyTitle.
  ///
  /// In ar, this message translates to:
  /// **'نوسّع نطاق البحث؟'**
  String get expandNearbyTitle;

  /// No description provided for @noNearbyVenuesWithinKm.
  ///
  /// In ar, this message translates to:
  /// **'لم نجد أماكن رياضية ضمن {radius} كم من موقعك.'**
  String noNearbyVenuesWithinKm(String radius);

  /// No description provided for @expandNearbyToKm.
  ///
  /// In ar, this message translates to:
  /// **'توسيع البحث إلى {radius} كم'**
  String expandNearbyToKm(String radius);

  /// No description provided for @placesNearYou.
  ///
  /// In ar, this message translates to:
  /// **'أماكن قريبة منك'**
  String get placesNearYou;

  /// No description provided for @kilometres.
  ///
  /// In ar, this message translates to:
  /// **'{arg0} كيلومتر'**
  String kilometres(String arg0);

  /// No description provided for @km4.
  ///
  /// In ar, this message translates to:
  /// **'١ كم'**
  String get km4;

  /// No description provided for @km5.
  ///
  /// In ar, this message translates to:
  /// **'٣٠ كم'**
  String get km5;

  /// No description provided for @applyRadius.
  ///
  /// In ar, this message translates to:
  /// **'تطبيق النطاق'**
  String get applyRadius;

  /// No description provided for @viewWeeklyOpeningHours.
  ///
  /// In ar, this message translates to:
  /// **'عرض ساعات العمل الأسبوعية'**
  String get viewWeeklyOpeningHours;

  /// No description provided for @todaySHours.
  ///
  /// In ar, this message translates to:
  /// **'ساعات العمل لليوم · {arg0}'**
  String todaySHours(String arg0);

  /// No description provided for @openingHours.
  ///
  /// In ar, this message translates to:
  /// **'ساعات العمل'**
  String get openingHours;

  /// No description provided for @close.
  ///
  /// In ar, this message translates to:
  /// **'إغلاق'**
  String get close;

  /// No description provided for @today.
  ///
  /// In ar, this message translates to:
  /// **'اليوم، {arg0}'**
  String today(String arg0);

  /// No description provided for @today2.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get today2;

  /// No description provided for @allTimesAreInRiyadhTime.
  ///
  /// In ar, this message translates to:
  /// **'جميع الأوقات بتوقيت الرياض'**
  String get allTimesAreInRiyadhTime;

  /// No description provided for @refreshPlaces.
  ///
  /// In ar, this message translates to:
  /// **'تحديث الأماكن'**
  String get refreshPlaces;

  /// No description provided for @searchForAPlaceOrSport.
  ///
  /// In ar, this message translates to:
  /// **'ابحث عن مكان أو رياضة'**
  String get searchForAPlaceOrSport;

  /// No description provided for @filterSearch.
  ///
  /// In ar, this message translates to:
  /// **'تصفية البحث'**
  String get filterSearch;

  /// No description provided for @formattedValue8.
  ///
  /// In ar, this message translates to:
  /// **'{arg0}، {arg1}، {arg2}'**
  String formattedValue8(String arg0, String arg1, String arg2);

  /// No description provided for @outOfReviews.
  ///
  /// In ar, this message translates to:
  /// **'{arg0} من ٥ · {arg1} تقييم'**
  String outOfReviews(String arg0, String arg1);

  /// No description provided for @from2.
  ///
  /// In ar, this message translates to:
  /// **'يبدأ من {arg0}'**
  String from2(String arg0);

  /// No description provided for @addToFavourites2.
  ///
  /// In ar, this message translates to:
  /// **'إضافة إلى المفضلة'**
  String get addToFavourites2;

  /// No description provided for @unableToLoadMoreTryAgain.
  ///
  /// In ar, this message translates to:
  /// **'تعذّر تحميل المزيد · إعادة المحاولة'**
  String get unableToLoadMoreTryAgain;

  /// No description provided for @loadingMorePlaces.
  ///
  /// In ar, this message translates to:
  /// **'جاري تحميل المزيد من الأماكن'**
  String get loadingMorePlaces;

  /// No description provided for @discover.
  ///
  /// In ar, this message translates to:
  /// **'اكتشف'**
  String get discover;

  /// No description provided for @compare.
  ///
  /// In ar, this message translates to:
  /// **'المقارنة'**
  String get compare;

  /// No description provided for @map.
  ///
  /// In ar, this message translates to:
  /// **'الخريطة'**
  String get map;

  /// No description provided for @myBookings.
  ///
  /// In ar, this message translates to:
  /// **'حجوزاتي'**
  String get myBookings;

  /// No description provided for @myAccount.
  ///
  /// In ar, this message translates to:
  /// **'حسابي'**
  String get myAccount;

  /// No description provided for @placesNearYou2.
  ///
  /// In ar, this message translates to:
  /// **'الأماكن القريبة منك'**
  String get placesNearYou2;

  /// No description provided for @findSportsVenuesAroundYou.
  ///
  /// In ar, this message translates to:
  /// **'اعثر على أماكن رياضية حولك'**
  String get findSportsVenuesAroundYou;

  /// No description provided for @allowLocationAccessWhileSearchingNorChoose.
  ///
  /// In ar, this message translates to:
  /// **'اسمح باستخدام موقعك أثناء البحث،\nأو اختر المدينة والحي يدويًا.'**
  String get allowLocationAccessWhileSearchingNorChoose;

  /// No description provided for @allowLocationAccess.
  ///
  /// In ar, this message translates to:
  /// **'السماح باستخدام الموقع'**
  String get allowLocationAccess;

  /// No description provided for @searchOnTheMap.
  ///
  /// In ar, this message translates to:
  /// **'البحث على الخريطة'**
  String get searchOnTheMap;

  /// No description provided for @searchByCityOrNeighbourhood.
  ///
  /// In ar, this message translates to:
  /// **'ابحث بالمدينة أو الحي'**
  String get searchByCityOrNeighbourhood;

  /// No description provided for @favourites.
  ///
  /// In ar, this message translates to:
  /// **'المفضلة'**
  String get favourites;

  /// No description provided for @yourSavedPlaces.
  ///
  /// In ar, this message translates to:
  /// **'أماكنك المحفوظة'**
  String get yourSavedPlaces;

  /// No description provided for @unableToLoadFavouritesTryAgain.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل المفضلة · إعادة المحاولة'**
  String get unableToLoadFavouritesTryAgain;

  /// No description provided for @noSavedPlacesYet.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أماكن محفوظة بعد'**
  String get noSavedPlacesYet;

  /// No description provided for @signInToContinue.
  ///
  /// In ar, this message translates to:
  /// **'سجّل الدخول للمتابعة.'**
  String get signInToContinue;

  /// No description provided for @yourAccountSessionHasChangedPleaseTry.
  ///
  /// In ar, this message translates to:
  /// **'تغيّرت جلسة الحساب. حاول مجددًا.'**
  String get yourAccountSessionHasChangedPleaseTry;

  /// No description provided for @yourSessionHasExpiredPleaseSignIn.
  ///
  /// In ar, this message translates to:
  /// **'انتهت الجلسة. سجّل الدخول مجددًا.'**
  String get yourSessionHasExpiredPleaseSignIn;

  /// No description provided for @unableToSaveChanges.
  ///
  /// In ar, this message translates to:
  /// **'تعذر حفظ التغييرات.'**
  String get unableToSaveChanges;

  /// No description provided for @unableToConnectPleaseTryAgain.
  ///
  /// In ar, this message translates to:
  /// **'تعذر الاتصال. حاول مرة أخرى.'**
  String get unableToConnectPleaseTryAgain;

  /// No description provided for @signInToAccessYourAccount.
  ///
  /// In ar, this message translates to:
  /// **'سجّل الدخول للوصول إلى حسابك'**
  String get signInToAccessYourAccount;

  /// No description provided for @everythingForYourSportingJourney.
  ///
  /// In ar, this message translates to:
  /// **'كل ما يخص رحلتك الرياضية'**
  String get everythingForYourSportingJourney;

  /// No description provided for @edit.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get edit;

  /// No description provided for @editProfile.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الملف الشخصي'**
  String get editProfile;

  /// No description provided for @savedPlaces.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{{arg0} مكان محفوظ} two{مكانان محفوظان} few{{arg0} أماكن محفوظة} many{{arg0} مكانًا محفوظًا} other{{arg0} مكانًا محفوظًا}}'**
  String savedPlaces(String arg0, num count);

  /// No description provided for @bookings.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{{arg0} حجز} two{حجزان} few{{arg0} حجوزات} many{{arg0} حجزًا} other{{arg0} حجزًا}}'**
  String bookings(String arg0, num count);

  /// No description provided for @settings.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get settings;

  /// No description provided for @notifications.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get notifications;

  /// No description provided for @emailAndInApp.
  ///
  /// In ar, this message translates to:
  /// **'البريد الإلكتروني وداخل التطبيق'**
  String get emailAndInApp;

  /// No description provided for @language.
  ///
  /// In ar, this message translates to:
  /// **'اللغة'**
  String get language;

  /// No description provided for @security.
  ///
  /// In ar, this message translates to:
  /// **'الأمان'**
  String get security;

  /// No description provided for @changePassword.
  ///
  /// In ar, this message translates to:
  /// **'تغيير كلمة المرور'**
  String get changePassword;

  /// No description provided for @signingOut.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ تسجيل الخروج…'**
  String get signingOut;

  /// No description provided for @signOut.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج'**
  String get signOut;

  /// No description provided for @signOutConfirmation.
  ///
  /// In ar, this message translates to:
  /// **'هل أنت متأكد من رغبتك في تسجيل الخروج؟'**
  String get signOutConfirmation;

  /// No description provided for @signOutOfYourAccountOnThis.
  ///
  /// In ar, this message translates to:
  /// **'الخروج من حسابك على هذا الجهاز'**
  String get signOutOfYourAccountOnThis;

  /// No description provided for @unableToSignOutPleaseTryAgain2.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تسجيل الخروج. حاول مجددًا.'**
  String get unableToSignOutPleaseTryAgain2;

  /// No description provided for @personalInformation.
  ///
  /// In ar, this message translates to:
  /// **'معلوماتك الشخصية'**
  String get personalInformation;

  /// No description provided for @keepYourDetailsUpToDate.
  ///
  /// In ar, this message translates to:
  /// **'خلّ بياناتك دائمًا محدّثة'**
  String get keepYourDetailsUpToDate;

  /// No description provided for @enterYourFirstName.
  ///
  /// In ar, this message translates to:
  /// **'أدخل الاسم الأول'**
  String get enterYourFirstName;

  /// No description provided for @mobileNumber.
  ///
  /// In ar, this message translates to:
  /// **'رقم الجوال'**
  String get mobileNumber;

  /// No description provided for @enterANumberInTheFormatXxxxxxxx.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رقمًا بصيغة +9665XXXXXXXX'**
  String get enterANumberInTheFormatXxxxxxxx;

  /// No description provided for @saving.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ الحفظ…'**
  String get saving;

  /// No description provided for @saveChanges.
  ///
  /// In ar, this message translates to:
  /// **'حفظ التغييرات'**
  String get saveChanges;

  /// No description provided for @aNewPasswordForYourAccount.
  ///
  /// In ar, this message translates to:
  /// **'كلمة مرور جديدة لحسابك'**
  String get aNewPasswordForYourAccount;

  /// No description provided for @chooseAStrongPassword.
  ///
  /// In ar, this message translates to:
  /// **'اختر كلمة مرور قوية'**
  String get chooseAStrongPassword;

  /// No description provided for @afterChangingYourPasswordSignInAgain.
  ///
  /// In ar, this message translates to:
  /// **'بعد التغيير، سجّل دخولك مجددًا بكلمة المرور الجديدة.'**
  String get afterChangingYourPasswordSignInAgain;

  /// No description provided for @currentPassword.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور الحالية'**
  String get currentPassword;

  /// No description provided for @enterYourCurrentPassword.
  ///
  /// In ar, this message translates to:
  /// **'أدخل كلمة المرور الحالية'**
  String get enterYourCurrentPassword;

  /// No description provided for @newPassword.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور الجديدة'**
  String get newPassword;

  /// No description provided for @useCharactersWithUppercaseAndLowercaseLetters.
  ///
  /// In ar, this message translates to:
  /// **'استخدم ٨ حرفًا تشمل أحرفًا كبيرة وصغيرة وأرقامًا'**
  String get useCharactersWithUppercaseAndLowercaseLetters;

  /// No description provided for @reEnterTheNewPassword.
  ///
  /// In ar, this message translates to:
  /// **'أعد إدخال كلمة المرور الجديدة'**
  String get reEnterTheNewPassword;

  /// No description provided for @passwordChangedPleaseSignInAgain.
  ///
  /// In ar, this message translates to:
  /// **'تم تغيير كلمة المرور. سجّل الدخول مجددًا.'**
  String get passwordChangedPleaseSignInAgain;

  /// No description provided for @savePassword.
  ///
  /// In ar, this message translates to:
  /// **'حفظ كلمة المرور'**
  String get savePassword;

  /// No description provided for @chooseHowYouReceiveUpdates.
  ///
  /// In ar, this message translates to:
  /// **'اختر كيف تصلك تحديثاتك'**
  String get chooseHowYouReceiveUpdates;

  /// No description provided for @ordersAndMemberships.
  ///
  /// In ar, this message translates to:
  /// **'الحجوزات والتذكيرات والعروض على بريدك المسجّل'**
  String get ordersAndMemberships;

  /// No description provided for @inApp.
  ///
  /// In ar, this message translates to:
  /// **'داخل التطبيق'**
  String get inApp;

  /// No description provided for @updatesAboutYourAccount.
  ///
  /// In ar, this message translates to:
  /// **'إشعارات الحجوزات والتذكيرات والعروض'**
  String get updatesAboutYourAccount;

  /// No description provided for @youReInControl.
  ///
  /// In ar, this message translates to:
  /// **'أنت المتحكّم'**
  String get youReInControl;

  /// No description provided for @youCanChangeThesePreferencesAtAny.
  ///
  /// In ar, this message translates to:
  /// **'يمكنك تعديل هذه الخيارات في أي وقت.'**
  String get youCanChangeThesePreferencesAtAny;

  /// No description provided for @savePreferences.
  ///
  /// In ar, this message translates to:
  /// **'حفظ التفضيلات'**
  String get savePreferences;

  /// No description provided for @appLanguage.
  ///
  /// In ar, this message translates to:
  /// **'لغة التطبيق'**
  String get appLanguage;

  /// No description provided for @chooseYourPreferredLanguage.
  ///
  /// In ar, this message translates to:
  /// **'اختر اللغة اللي تناسبك'**
  String get chooseYourPreferredLanguage;

  /// No description provided for @currentLanguage.
  ///
  /// In ar, this message translates to:
  /// **'اللغة الحالية'**
  String get currentLanguage;

  /// No description provided for @saveLanguage.
  ///
  /// In ar, this message translates to:
  /// **'حفظ اللغة'**
  String get saveLanguage;

  /// No description provided for @changesSaved.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ التغييرات'**
  String get changesSaved;

  /// No description provided for @setYourLocationUsingChangeLocationSo.
  ///
  /// In ar, this message translates to:
  /// **'حدد موقعك من «أبغى أغيّر الموقع» عشان أبحث حولك، أو اكتب المدينة والحي.'**
  String get setYourLocationUsingChangeLocationSo;

  /// No description provided for @unableToLoadPlaces2.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل الأماكن'**
  String get unableToLoadPlaces2;

  /// No description provided for @unableToFindYourLocationEnterA.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحديد موقعك. اكتب المدينة أو الحي.'**
  String get unableToFindYourLocationEnterA;

  /// No description provided for @changeTheLocationToMyCurrentLocation.
  ///
  /// In ar, this message translates to:
  /// **'غيّر الموقع إلى موقعي الحالي، وامسح اسم الحي السابق'**
  String get changeTheLocationToMyCurrentLocation;

  /// No description provided for @changeTheSearchLocationTo.
  ///
  /// In ar, this message translates to:
  /// **'غيّر موقع البحث إلى {arg0}'**
  String changeTheSearchLocationTo(String arg0);

  /// No description provided for @chooseADateAndTimePriceAnd.
  ///
  /// In ar, this message translates to:
  /// **'اختر التاريخ والوقت. السعر والتوفر حسب الفترة المختارة.'**
  String get chooseADateAndTimePriceAnd;

  /// No description provided for @requestedTimeRiyadhTime.
  ///
  /// In ar, this message translates to:
  /// **'الوقت المطلوب: {arg0} · بتوقيت الرياض'**
  String requestedTimeRiyadhTime(String arg0);

  /// No description provided for @mudmarAssistant.
  ///
  /// In ar, this message translates to:
  /// **'مساعد مضمار'**
  String get mudmarAssistant;

  /// No description provided for @tellMeWhatMattersToYouAnd.
  ///
  /// In ar, this message translates to:
  /// **'قلّي وش يهمك، وأنا أبحث لك.'**
  String get tellMeWhatMattersToYouAnd;

  /// No description provided for @newConversation.
  ///
  /// In ar, this message translates to:
  /// **'محادثة جديدة'**
  String get newConversation;

  /// No description provided for @letSFindYourIdealPlace.
  ///
  /// In ar, this message translates to:
  /// **'خلّنا نلقى مكانك المناسب'**
  String get letSFindYourIdealPlace;

  /// No description provided for @hiTellMeAboutThePlaceYou.
  ///
  /// In ar, this message translates to:
  /// **'أهلًا! قلّي عن المكان اللي في بالك. ابدأ بميزانيتك، موقعك، أو أهم المرافق اللي تحتاجها، وأسألك عن اللي ناقص.'**
  String get hiTellMeAboutThePlaceYou;

  /// No description provided for @youCouldStartWith.
  ///
  /// In ar, this message translates to:
  /// **'تقدر تبدأ مثلًا بـ'**
  String get youCouldStartWith;

  /// No description provided for @aGymInAlYasminForAround.
  ///
  /// In ar, this message translates to:
  /// **'نادي بالياسمين بحدود ٣٠٠ ريال شهريًا'**
  String get aGymInAlYasminForAround;

  /// No description provided for @aPoolAndSaunaAreMyTop.
  ///
  /// In ar, this message translates to:
  /// **'أهم شيء عندي مسبح وساونا'**
  String get aPoolAndSaunaAreMyTop;

  /// No description provided for @iDLikeToBookACourt.
  ///
  /// In ar, this message translates to:
  /// **'أبغى أحجز ملعب بتاريخ ووقت محدد'**
  String get iDLikeToBookACourt;

  /// No description provided for @orDescribeWhatYouReLookingFor.
  ///
  /// In ar, this message translates to:
  /// **'أو اكتب طلبك بطريقتك، ونكمّل سوا.'**
  String get orDescribeWhatYouReLookingFor;

  /// No description provided for @searchingAndCheckingOptions.
  ///
  /// In ar, this message translates to:
  /// **'أبحث وأراجع الخيارات…'**
  String get searchingAndCheckingOptions;

  /// No description provided for @unableToSendRequest.
  ///
  /// In ar, this message translates to:
  /// **'تعذر إرسال الطلب: {arg0}'**
  String unableToSendRequest(String arg0);

  /// No description provided for @directSearch.
  ///
  /// In ar, this message translates to:
  /// **'البحث المباشر'**
  String get directSearch;

  /// No description provided for @noMatchesForYourCurrentRequirementsTry.
  ///
  /// In ar, this message translates to:
  /// **'ما لقيت تطابقًا ضمن الشروط الحالية. تقدر تعدّل الميزانية أو الموقع أو المرافق.'**
  String get noMatchesForYourCurrentRequirementsTry;

  /// No description provided for @allPlaces.
  ///
  /// In ar, this message translates to:
  /// **'كل الأماكن'**
  String get allPlaces;

  /// No description provided for @clearAllFiltersAndShowEveryPlace.
  ///
  /// In ar, this message translates to:
  /// **'امسح كل الشروط واعرض كل الأماكن بدون نطاق مسافة'**
  String get clearAllFiltersAndShowEveryPlace;

  /// No description provided for @resultsMatchYourPreferencesFinalAvailabilityAnd.
  ///
  /// In ar, this message translates to:
  /// **'النتائج حسب شروطك · التوفر والأسعار النهائية عند اختيار الحجز'**
  String get resultsMatchYourPreferencesFinalAvailabilityAnd;

  /// No description provided for @viewPackages.
  ///
  /// In ar, this message translates to:
  /// **'عرض الباقات'**
  String get viewPackages;

  /// No description provided for @chooseDateAndTime2.
  ///
  /// In ar, this message translates to:
  /// **'اختيار التاريخ والوقت'**
  String get chooseDateAndTime2;

  /// No description provided for @reloadPlaces.
  ///
  /// In ar, this message translates to:
  /// **'إعادة تحميل الأماكن'**
  String get reloadPlaces;

  /// No description provided for @scrollToSeeMore.
  ///
  /// In ar, this message translates to:
  /// **'مرّر لعرض المزيد'**
  String get scrollToSeeMore;

  /// No description provided for @compareThemForMe.
  ///
  /// In ar, this message translates to:
  /// **'قارنهم لي'**
  String get compareThemForMe;

  /// No description provided for @aLittleCheaper.
  ///
  /// In ar, this message translates to:
  /// **'أرخص شوي'**
  String get aLittleCheaper;

  /// No description provided for @iDLikeCheaperOptionsWhileKeeping.
  ///
  /// In ar, this message translates to:
  /// **'أبغى خيارات أرخص مع الحفاظ على المرافق المطلوبة'**
  String get iDLikeCheaperOptionsWhileKeeping;

  /// No description provided for @changeLocation2.
  ///
  /// In ar, this message translates to:
  /// **'أبغى أغيّر الموقع'**
  String get changeLocation2;

  /// No description provided for @describeWhatYouHaveInMind.
  ///
  /// In ar, this message translates to:
  /// **'اكتب اللي في بالك…'**
  String get describeWhatYouHaveInMind;

  /// No description provided for @sendMessage.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الرسالة'**
  String get sendMessage;

  /// No description provided for @whereDoYouPreferToTrain.
  ///
  /// In ar, this message translates to:
  /// **'وين تفضّل تتمرّن؟'**
  String get whereDoYouPreferToTrain;

  /// No description provided for @searchForACityOrNeighbourhood.
  ///
  /// In ar, this message translates to:
  /// **'ابحث عن مدينة أو حي'**
  String get searchForACityOrNeighbourhood;

  /// No description provided for @searchThisLocation.
  ///
  /// In ar, this message translates to:
  /// **'البحث في هذا الموقع'**
  String get searchThisLocation;

  /// No description provided for @useMyCurrentLocation.
  ///
  /// In ar, this message translates to:
  /// **'استخدم موقعي الحالي'**
  String get useMyCurrentLocation;

  /// No description provided for @sportsVenuesNearYouWithinYourChosen.
  ///
  /// In ar, this message translates to:
  /// **'أماكن رياضية حولك، حسب المسافة اللي تختارها'**
  String get sportsVenuesNearYouWithinYourChosen;

  /// No description provided for @imageUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'الصورة غير متاحة'**
  String get imageUnavailable;

  /// No description provided for @helloIDLikeToFollowUp.
  ///
  /// In ar, this message translates to:
  /// **'مرحبًا، أود متابعة طلب الاشتراك {arg0}'**
  String helloIDLikeToFollowUp(String arg0);

  /// No description provided for @whatsappIsUnavailableForThisVenue.
  ///
  /// In ar, this message translates to:
  /// **'واتساب غير متاح لهذا المكان'**
  String get whatsappIsUnavailableForThisVenue;

  /// No description provided for @contactTheVenueOnWhatsapp.
  ///
  /// In ar, this message translates to:
  /// **'تواصل مع المكان عبر واتساب'**
  String get contactTheVenueOnWhatsapp;

  /// No description provided for @yourFitnessJourneyDeservesTheRightStart.
  ///
  /// In ar, this message translates to:
  /// **'بدايتك الرياضية تستحق اختيارًا مناسبًا'**
  String get yourFitnessJourneyDeservesTheRightStart;

  /// No description provided for @yourFitnessJourneyInOnePlace.
  ///
  /// In ar, this message translates to:
  /// **'رحلتك الرياضية، في مكان واحد'**
  String get yourFitnessJourneyInOnePlace;

  /// No description provided for @active.
  ///
  /// In ar, this message translates to:
  /// **'نشط'**
  String get active;

  /// No description provided for @awaitingConfirmation.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار التأكيد'**
  String get awaitingConfirmation;

  /// No description provided for @expired.
  ///
  /// In ar, this message translates to:
  /// **'منتهي'**
  String get expired;

  /// No description provided for @tryAgain2.
  ///
  /// In ar, this message translates to:
  /// **'{arg0} · إعادة المحاولة'**
  String tryAgain2(String arg0);

  /// No description provided for @yourFirstMembershipAwaits.
  ///
  /// In ar, this message translates to:
  /// **'اشتراكك الأول ينتظرك'**
  String get yourFirstMembershipAwaits;

  /// No description provided for @chooseTheRightPlaceAndPackageNyour.
  ///
  /// In ar, this message translates to:
  /// **'اختر المكان والباقة المناسبة،\nوستجد تفاصيل اشتراكك هنا.'**
  String get chooseTheRightPlaceAndPackageNyour;

  /// No description provided for @discoverPlaces.
  ///
  /// In ar, this message translates to:
  /// **'اكتشف الأماكن'**
  String get discoverPlaces;

  /// No description provided for @noMembershipsWithThisStatus.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد اشتراكات بهذه الحالة'**
  String get noMembershipsWithThisStatus;

  /// No description provided for @chooseAnotherStatusToViewYourRequests.
  ///
  /// In ar, this message translates to:
  /// **'اختر حالة أخرى لعرض طلباتك.'**
  String get chooseAnotherStatusToViewYourRequests;

  /// No description provided for @loadMore.
  ///
  /// In ar, this message translates to:
  /// **'تحميل المزيد'**
  String get loadMore;

  /// No description provided for @timedBooking.
  ///
  /// In ar, this message translates to:
  /// **'{arg0} · حجز موعد'**
  String timedBooking(String arg0);

  /// No description provided for @viewBookingDetails.
  ///
  /// In ar, this message translates to:
  /// **'عرض تفاصيل الحجز'**
  String get viewBookingDetails;

  /// No description provided for @viewEntryPass.
  ///
  /// In ar, this message translates to:
  /// **'عرض بطاقة الدخول'**
  String get viewEntryPass;

  /// No description provided for @browsePackages.
  ///
  /// In ar, this message translates to:
  /// **'استعرض الباقات'**
  String get browsePackages;

  /// No description provided for @trackRequest.
  ///
  /// In ar, this message translates to:
  /// **'متابعة الطلب'**
  String get trackRequest;

  /// No description provided for @entryPass.
  ///
  /// In ar, this message translates to:
  /// **'بطاقة الدخول'**
  String get entryPass;

  /// No description provided for @requestDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل الطلب'**
  String get requestDetails;

  /// No description provided for @yourRequestHasBeenSent.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال طلبك'**
  String get yourRequestHasBeenSent;

  /// No description provided for @yourFirstStepHasReachedTheClub.
  ///
  /// In ar, this message translates to:
  /// **'خطوتك الأولى وصلت للنادي'**
  String get yourFirstStepHasReachedTheClub;

  /// No description provided for @awaitingVenueConfirmation.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار تأكيد المكان'**
  String get awaitingVenueConfirmation;

  /// No description provided for @yourRequestHasBeenSentYourMembership.
  ///
  /// In ar, this message translates to:
  /// **'الطلب مُرسل، والاشتراك لم يتفعّل بعد.'**
  String get yourRequestHasBeenSentYourMembership;

  /// No description provided for @requestNumber.
  ///
  /// In ar, this message translates to:
  /// **'رقم الطلب'**
  String get requestNumber;

  /// No description provided for @confirmationMethod.
  ///
  /// In ar, this message translates to:
  /// **'طريقة التأكيد: {arg0}'**
  String confirmationMethod(String arg0);

  /// No description provided for @completeConfirmationWithTheVenueThenTrack.
  ///
  /// In ar, this message translates to:
  /// **'أكمل التأكيد مع المكان، ثم تابع حالة الطلب من حجوزاتي.'**
  String get completeConfirmationWithTheVenueThenTrack;

  /// No description provided for @waitForVenueConfirmationBeforeVisitingAnd.
  ///
  /// In ar, this message translates to:
  /// **'انتظر تأكيد المكان قبل الزيارة، وأكمل الدفع عند الوصول.'**
  String get waitForVenueConfirmationBeforeVisitingAnd;

  /// No description provided for @trackRequestStatus.
  ///
  /// In ar, this message translates to:
  /// **'متابعة حالة الطلب'**
  String get trackRequestStatus;

  /// No description provided for @membershipStartsAfterVenueConfirmation.
  ///
  /// In ar, this message translates to:
  /// **'لن يبدأ الاشتراك قبل تأكيد المكان'**
  String get membershipStartsAfterVenueConfirmation;

  /// No description provided for @bookingDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل الحجز'**
  String get bookingDetails;

  /// No description provided for @membershipDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل الاشتراك'**
  String get membershipDetails;

  /// No description provided for @allYourBookingDetailsInOnePlace.
  ///
  /// In ar, this message translates to:
  /// **'كل تفاصيل موعدك في مكان واحد'**
  String get allYourBookingDetailsInOnePlace;

  /// No description provided for @previousMembership.
  ///
  /// In ar, this message translates to:
  /// **'اشتراك سابق'**
  String get previousMembership;

  /// No description provided for @trackTheNextStepForYourMembership.
  ///
  /// In ar, this message translates to:
  /// **'تابع الخطوة القادمة لاشتراكك'**
  String get trackTheNextStepForYourMembership;

  /// No description provided for @booking.
  ///
  /// In ar, this message translates to:
  /// **'حجز {arg0}'**
  String booking(String arg0);

  /// No description provided for @request.
  ///
  /// In ar, this message translates to:
  /// **'طلب {arg0}'**
  String request(String arg0);

  /// No description provided for @yourMembershipIsActive.
  ///
  /// In ar, this message translates to:
  /// **'اشتراكك نشط'**
  String get yourMembershipIsActive;

  /// No description provided for @yourMembershipHasExpired.
  ///
  /// In ar, this message translates to:
  /// **'انتهت مدة الاشتراك'**
  String get yourMembershipHasExpired;

  /// No description provided for @theRequestWasnTActivated.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم تفعيل الطلب'**
  String get theRequestWasnTActivated;

  /// No description provided for @yourRequestHasBeenSentMembershipStarts.
  ///
  /// In ar, this message translates to:
  /// **'الطلب مُرسل، ولن يبدأ الاشتراك قبل التأكيد.'**
  String get yourRequestHasBeenSentMembershipStarts;

  /// No description provided for @yourMembershipHasExpiredAndTheEntry.
  ///
  /// In ar, this message translates to:
  /// **'انتهت صلاحية الاشتراك، ورمز الدخول غير صالح.'**
  String get yourMembershipHasExpiredAndTheEntry;

  /// No description provided for @checkWithTheVenueBeforeSubmittingA.
  ///
  /// In ar, this message translates to:
  /// **'راجع المكان لمعرفة التفاصيل قبل إرسال طلب جديد.'**
  String get checkWithTheVenueBeforeSubmittingA;

  /// No description provided for @yourBookingIsConfirmed.
  ///
  /// In ar, this message translates to:
  /// **'حجزك مؤكد'**
  String get yourBookingIsConfirmed;

  /// No description provided for @bookingStatus.
  ///
  /// In ar, this message translates to:
  /// **'حالة الحجز: {arg0}'**
  String bookingStatus(String arg0);

  /// No description provided for @payOnArrivalAtTheVenueKeep.
  ///
  /// In ar, this message translates to:
  /// **'الدفع عند الوصول إلى المكان. احتفظ برقم الحجز للرجوع إليه.'**
  String get payOnArrivalAtTheVenueKeep;

  /// No description provided for @checkYourBookingStatusBeforeVisitingThe.
  ///
  /// In ar, this message translates to:
  /// **'راجع حالة الحجز قبل التوجه إلى المكان.'**
  String get checkYourBookingStatusBeforeVisitingThe;

  /// No description provided for @requestSent.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال الطلب'**
  String get requestSent;

  /// No description provided for @theVenueMayContactYouToComplete.
  ///
  /// In ar, this message translates to:
  /// **'قد يتواصل معك المكان لإتمام التفاصيل'**
  String get theVenueMayContactYouToComplete;

  /// No description provided for @membershipActivation.
  ///
  /// In ar, this message translates to:
  /// **'تفعيل الاشتراك'**
  String get membershipActivation;

  /// No description provided for @datesAndEntryCodeAppearAfterActivation.
  ///
  /// In ar, this message translates to:
  /// **'تظهر التواريخ ورمز الدخول بعد التفعيل'**
  String get datesAndEntryCodeAppearAfterActivation;

  /// No description provided for @beforeVisitingTheClub.
  ///
  /// In ar, this message translates to:
  /// **'قبل زيارتك للنادي'**
  String get beforeVisitingTheClub;

  /// No description provided for @waitForConfirmationEntryCodesAreUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'انتظر تأكيد الطلب. رمز الدخول لا يكون متاحًا للطلبات المعلّقة.'**
  String get waitForConfirmationEntryCodesAreUnavailable;

  /// No description provided for @readyToGetBackToTraining.
  ///
  /// In ar, this message translates to:
  /// **'جاهز ترجع للتمرين؟'**
  String get readyToGetBackToTraining;

  /// No description provided for @checkCurrentPricesAndPackagesBeforeRequesting.
  ///
  /// In ar, this message translates to:
  /// **'راجع الأسعار والباقات الحالية قبل إنشاء طلب اشتراك جديد.'**
  String get checkCurrentPricesAndPackagesBeforeRequesting;

  /// No description provided for @whatSNext.
  ///
  /// In ar, this message translates to:
  /// **'ما الخطوة التالية؟'**
  String get whatSNext;

  /// No description provided for @contactTheVenueToUnderstandWhyYour.
  ///
  /// In ar, this message translates to:
  /// **'تواصل مع المكان لتوضيح سبب عدم قبول الطلب، أو استعرض باقة أخرى تناسبك.'**
  String get contactTheVenueToUnderstandWhyYour;

  /// No description provided for @browseCurrentPackages.
  ///
  /// In ar, this message translates to:
  /// **'استعرض الباقات الحالية'**
  String get browseCurrentPackages;

  /// No description provided for @chooseAnotherPackage.
  ///
  /// In ar, this message translates to:
  /// **'اختيار باقة أخرى'**
  String get chooseAnotherPackage;

  /// No description provided for @viewVenueDetails.
  ///
  /// In ar, this message translates to:
  /// **'عرض تفاصيل المكان'**
  String get viewVenueDetails;

  /// No description provided for @membershipInactive.
  ///
  /// In ar, this message translates to:
  /// **'الاشتراك غير نشط'**
  String get membershipInactive;

  /// No description provided for @entryCodeUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'رمز الدخول غير متاح'**
  String get entryCodeUnavailable;

  /// No description provided for @makeSureYourMembershipIsActiveAnd.
  ///
  /// In ar, this message translates to:
  /// **'تأكد من تفعيل الاشتراك وصلاحيته قبل زيارة النادي.'**
  String get makeSureYourMembershipIsActiveAnd;

  /// No description provided for @refreshStatus.
  ///
  /// In ar, this message translates to:
  /// **'تحديث الحالة'**
  String get refreshStatus;

  /// No description provided for @showYourCodeWhenYouArriveAt.
  ///
  /// In ar, this message translates to:
  /// **'أظهر الرمز عند وصولك للنادي'**
  String get showYourCodeWhenYouArriveAt;

  /// No description provided for @validUntil.
  ///
  /// In ar, this message translates to:
  /// **'صالحة حتى {arg0}'**
  String validUntil(String arg0);

  /// No description provided for @unableToDisplayEntryCode.
  ///
  /// In ar, this message translates to:
  /// **'تعذر عرض رمز الدخول'**
  String get unableToDisplayEntryCode;

  /// No description provided for @ticketCopied.
  ///
  /// In ar, this message translates to:
  /// **'تم النسخ'**
  String get ticketCopied;

  /// No description provided for @enlargeEntryCode.
  ///
  /// In ar, this message translates to:
  /// **'تكبير رمز الدخول'**
  String get enlargeEntryCode;

  /// No description provided for @entryCode.
  ///
  /// In ar, this message translates to:
  /// **'رمز الدخول'**
  String get entryCode;

  /// No description provided for @showThisCodeAtReception.
  ///
  /// In ar, this message translates to:
  /// **'أظهر الرمز لموظف الاستقبال'**
  String get showThisCodeAtReception;

  /// No description provided for @startDate.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ البداية'**
  String get startDate;

  /// No description provided for @endDate.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الانتهاء'**
  String get endDate;

  /// No description provided for @thePriceHasChangedGoBackAnd.
  ///
  /// In ar, this message translates to:
  /// **'تغيّر سعر الفترة. ارجع لاختيار الموعد مجددًا قبل التأكيد.'**
  String get thePriceHasChangedGoBackAnd;

  /// No description provided for @confirmBooking.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الحجز'**
  String get confirmBooking;

  /// No description provided for @checkTheVenueDateAndTimeBefore.
  ///
  /// In ar, this message translates to:
  /// **'راجع المكان والتاريخ والوقت قبل التأكيد'**
  String get checkTheVenueDateAndTimeBefore;

  /// No description provided for @total.
  ///
  /// In ar, this message translates to:
  /// **'الإجمالي'**
  String get total;

  /// No description provided for @confirming.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ التأكيد…'**
  String get confirming;

  /// No description provided for @bookingTime.
  ///
  /// In ar, this message translates to:
  /// **'موعد الحجز'**
  String get bookingTime;

  /// No description provided for @durationMinutes.
  ///
  /// In ar, this message translates to:
  /// **'المدة: {arg0} دقيقة'**
  String durationMinutes(String arg0);

  /// No description provided for @payOnArrival.
  ///
  /// In ar, this message translates to:
  /// **'الدفع عند الوصول'**
  String get payOnArrival;

  /// No description provided for @yourBookingIsConfirmedAfterAvailabilityIs.
  ///
  /// In ar, this message translates to:
  /// **'يُؤكد الحجز بعد التحقق من توفر الفترة. يُدفع المبلغ عند الوصول إلى المكان.'**
  String get yourBookingIsConfirmedAfterAvailabilityIs;

  /// No description provided for @notesOptional.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات · اختياري'**
  String get notesOptional;

  /// No description provided for @addAnyDetailsYouDLikeTo.
  ///
  /// In ar, this message translates to:
  /// **'أضف أي تفاصيل تود مشاركتها'**
  String get addAnyDetailsYouDLikeTo;

  /// No description provided for @goBackAndChooseAnotherTime.
  ///
  /// In ar, this message translates to:
  /// **'العودة لاختيار موعد آخر'**
  String get goBackAndChooseAnotherTime;

  /// No description provided for @confirmMembership.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الاشتراك'**
  String get confirmMembership;

  /// No description provided for @reviewThePackageAndHowToConfirm.
  ///
  /// In ar, this message translates to:
  /// **'راجع الباقة وطريقة تأكيد طلبك'**
  String get reviewThePackageAndHowToConfirm;

  /// No description provided for @sending.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ الإرسال…'**
  String get sending;

  /// No description provided for @sendRequest.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الطلب'**
  String get sendRequest;

  /// No description provided for @membershipDuration2.
  ///
  /// In ar, this message translates to:
  /// **'مدة الاشتراك: {arg0}'**
  String membershipDuration2(String arg0);

  /// No description provided for @confirmationMethod2.
  ///
  /// In ar, this message translates to:
  /// **'طريقة التأكيد'**
  String get confirmationMethod2;

  /// No description provided for @viaWhatsapp.
  ///
  /// In ar, this message translates to:
  /// **'عبر واتساب'**
  String get viaWhatsapp;

  /// No description provided for @contactTheVenueToCompleteConfirmation.
  ///
  /// In ar, this message translates to:
  /// **'تواصل مع المكان لإتمام تأكيد الطلب'**
  String get contactTheVenueToCompleteConfirmation;

  /// No description provided for @payAtTheVenueAfterYourRequest.
  ///
  /// In ar, this message translates to:
  /// **'أكمل الدفع في المكان بعد تأكيد طلبك'**
  String get payAtTheVenueAfterYourRequest;

  /// No description provided for @yourRequestNeedsVenueConfirmation.
  ///
  /// In ar, this message translates to:
  /// **'طلبك يحتاج تأكيد المكان'**
  String get yourRequestNeedsVenueConfirmation;

  /// No description provided for @submittingARequestDoesnTActivateMembership.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الطلب لا يفعّل الاشتراك ولا يؤكد استلام الدفع. تبدأ العضوية بعد التفعيل.'**
  String get submittingARequestDoesnTActivateMembership;

  /// No description provided for @nyouCanSafelySubmitTheSameRequest.
  ///
  /// In ar, this message translates to:
  /// **'{arg0}\nيمكنك إعادة إرسال الطلب نفسه بأمان.'**
  String nyouCanSafelySubmitTheSameRequest(String arg0);

  /// No description provided for @venue.
  ///
  /// In ar, this message translates to:
  /// **'المكان'**
  String get venue;

  /// No description provided for @confirmed.
  ///
  /// In ar, this message translates to:
  /// **'مؤكد'**
  String get confirmed;

  /// No description provided for @completed.
  ///
  /// In ar, this message translates to:
  /// **'مكتمل'**
  String get completed;

  /// No description provided for @inactive.
  ///
  /// In ar, this message translates to:
  /// **'غير مفعّل'**
  String get inactive;

  /// No description provided for @membershipBadge.
  ///
  /// In ar, this message translates to:
  /// **'اشتراك'**
  String get membershipBadge;

  /// No description provided for @timedBooking2.
  ///
  /// In ar, this message translates to:
  /// **'حجز موعد'**
  String get timedBooking2;

  /// No description provided for @durationUnavailable.
  ///
  /// In ar, this message translates to:
  /// **'المدة غير متاحة'**
  String get durationUnavailable;

  /// No description provided for @requestSentMembershipHasnTStartedYet.
  ///
  /// In ar, this message translates to:
  /// **'الطلب مُرسل · لم يبدأ الاشتراك بعد'**
  String get requestSentMembershipHasnTStartedYet;

  /// No description provided for @unavailable.
  ///
  /// In ar, this message translates to:
  /// **'غير متاح'**
  String get unavailable;

  /// No description provided for @oneDay.
  ///
  /// In ar, this message translates to:
  /// **'يوم واحد'**
  String get oneDay;

  /// No description provided for @oneWeek.
  ///
  /// In ar, this message translates to:
  /// **'أسبوع واحد'**
  String get oneWeek;

  /// No description provided for @oneMonth.
  ///
  /// In ar, this message translates to:
  /// **'شهر واحد'**
  String get oneMonth;

  /// No description provided for @oneYear.
  ///
  /// In ar, this message translates to:
  /// **'سنة واحدة'**
  String get oneYear;

  /// No description provided for @savesYouSar.
  ///
  /// In ar, this message translates to:
  /// **'{arg0} أوفر بـ {arg1} ر.س{arg2}'**
  String savesYouSar(String arg0, String arg1, String arg2);

  /// No description provided for @compareTheDetailsAndChooseWhatMatters.
  ///
  /// In ar, this message translates to:
  /// **'قارن التفاصيل واختر حسب أولوياتك'**
  String get compareTheDetailsAndChooseWhatMatters;

  /// No description provided for @chooseTwoClubsToCompare.
  ///
  /// In ar, this message translates to:
  /// **'اختر ناديين للمقارنة'**
  String get chooseTwoClubsToCompare;

  /// No description provided for @compareYourNextPlace.
  ///
  /// In ar, this message translates to:
  /// **'قارن مكانك القادم'**
  String get compareYourNextPlace;

  /// No description provided for @addAClubOrQuicklyReplaceYour.
  ///
  /// In ar, this message translates to:
  /// **'أضف ناديًا أو استبدل اختيارك بسرعة'**
  String get addAClubOrQuicklyReplaceYour;

  /// No description provided for @allTheDetailsThatMatterSideBy.
  ///
  /// In ar, this message translates to:
  /// **'كل التفاصيل التي تهمّك، جنبًا إلى جنب.'**
  String get allTheDetailsThatMatterSideBy;

  /// No description provided for @aClearerChoiceWithTwoClubs.
  ///
  /// In ar, this message translates to:
  /// **'قرار أوضح باختيار ناديين'**
  String get aClearerChoiceWithTwoClubs;

  /// No description provided for @compareBeforeYouChoose.
  ///
  /// In ar, this message translates to:
  /// **'قارن قبل ما تختار'**
  String get compareBeforeYouChoose;

  /// No description provided for @pricesFacilitiesAndRatingsSideBySide.
  ///
  /// In ar, this message translates to:
  /// **'الأسعار والمرافق والتقييمات جنبًا إلى جنب.\nأضف ناديين وابدأ المقارنة.'**
  String get pricesFacilitiesAndRatingsSideBySide;

  /// No description provided for @chooseTheFirstPlace.
  ///
  /// In ar, this message translates to:
  /// **'اختر المكان الأول'**
  String get chooseTheFirstPlace;

  /// No description provided for @addTheFirstPlace.
  ///
  /// In ar, this message translates to:
  /// **'أضف المكان الأول'**
  String get addTheFirstPlace;

  /// No description provided for @changeYourChoice.
  ///
  /// In ar, this message translates to:
  /// **'غيّر اختيارك'**
  String get changeYourChoice;

  /// No description provided for @addTheSecondPlace.
  ///
  /// In ar, this message translates to:
  /// **'أضف المكان الثاني'**
  String get addTheSecondPlace;

  /// No description provided for @chooseThePlaceYouDLikeTo.
  ///
  /// In ar, this message translates to:
  /// **'اختر المكان الذي تريد مقارنته أدناه.'**
  String get chooseThePlaceYouDLikeTo;

  /// No description provided for @yourChoiceIsSavedChooseTheOther.
  ///
  /// In ar, this message translates to:
  /// **'اختيارك محفوظ، اختر المكان الآخر أدناه.'**
  String get yourChoiceIsSavedChooseTheOther;

  /// No description provided for @change2.
  ///
  /// In ar, this message translates to:
  /// **'تغيير {arg0}'**
  String change2(String arg0);

  /// No description provided for @searchByVenueOrNeighbourhood.
  ///
  /// In ar, this message translates to:
  /// **'ابحث عن اسم المكان أو الحي'**
  String get searchByVenueOrNeighbourhood;

  /// No description provided for @clear.
  ///
  /// In ar, this message translates to:
  /// **'مسح'**
  String get clear;

  /// No description provided for @suggestedAlternatives.
  ///
  /// In ar, this message translates to:
  /// **'اقتراحات للاستبدال'**
  String get suggestedAlternatives;

  /// No description provided for @unableToLoadPlaces3.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل الأماكن.'**
  String get unableToLoadPlaces3;

  /// No description provided for @noMatchingPlacesTryAnotherSearch.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد أماكن مطابقة. جرّب بحثًا آخر.'**
  String get noMatchingPlacesTryAnotherSearch;

  /// No description provided for @choosingAPlaceOpensTheComparison.
  ///
  /// In ar, this message translates to:
  /// **'اختيار المكان يفتح المقارنة مباشرة.'**
  String get choosingAPlaceOpensTheComparison;

  /// No description provided for @replace.
  ///
  /// In ar, this message translates to:
  /// **'استبدال المكان {arg0}'**
  String replace(String arg0);

  /// No description provided for @yourChoiceInTheOtherSlotWill.
  ///
  /// In ar, this message translates to:
  /// **'اختيارك في الخانة الأخرى سيبقى محفوظًا.'**
  String get yourChoiceInTheOtherSlotWill;

  /// No description provided for @currentPlace.
  ///
  /// In ar, this message translates to:
  /// **'المكان الحالي · {arg0}'**
  String currentPlace(String arg0);

  /// No description provided for @unableToLoadComparisonDetails.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل تفاصيل المقارنة.'**
  String get unableToLoadComparisonDetails;

  /// No description provided for @packagePrice.
  ///
  /// In ar, this message translates to:
  /// **'سعر الباقة'**
  String get packagePrice;

  /// No description provided for @noReviews.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد تقييمات'**
  String get noReviews;

  /// No description provided for @outOf.
  ///
  /// In ar, this message translates to:
  /// **'{arg0} من ٥'**
  String outOf(String arg0);

  /// No description provided for @numberOfBranches.
  ///
  /// In ar, this message translates to:
  /// **'عدد الفروع'**
  String get numberOfBranches;

  /// No description provided for @branches3.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{{arg0} فرع} two{فرعان} few{{arg0} فروع} many{{arg0} فرعًا} other{{arg0} فرعًا}}'**
  String branches3(String arg0, num count);

  /// No description provided for @available.
  ///
  /// In ar, this message translates to:
  /// **'متوفر'**
  String get available;

  /// No description provided for @unavailable2.
  ///
  /// In ar, this message translates to:
  /// **'غير متوفر'**
  String get unavailable2;

  /// No description provided for @pool2.
  ///
  /// In ar, this message translates to:
  /// **'المسبح'**
  String get pool2;

  /// No description provided for @sauna2.
  ///
  /// In ar, this message translates to:
  /// **'الساونا'**
  String get sauna2;

  /// No description provided for @personalTrainer.
  ///
  /// In ar, this message translates to:
  /// **'المدرب الشخصي'**
  String get personalTrainer;

  /// No description provided for @twoClubsTheRightChoiceForYou.
  ///
  /// In ar, this message translates to:
  /// **'ناديان، واختيار على مقاسك'**
  String get twoClubsTheRightChoiceForYou;

  /// No description provided for @changePlaces.
  ///
  /// In ar, this message translates to:
  /// **'تغيير الأماكن'**
  String get changePlaces;

  /// No description provided for @isRatedHigherCompareFacilitiesAndChoose.
  ///
  /// In ar, this message translates to:
  /// **'{arg0} أعلى تقييمًا. قارن المرافق واختر حسب أولوياتك.'**
  String isRatedHigherCompareFacilitiesAndChoose(String arg0);

  /// No description provided for @comparePricesFacilitiesAndRatingsToFind.
  ///
  /// In ar, this message translates to:
  /// **'قارن الأسعار والمرافق والتقييمات واختر حسب أولوياتك.'**
  String get comparePricesFacilitiesAndRatingsToFind;

  /// No description provided for @detailedComparison.
  ///
  /// In ar, this message translates to:
  /// **'المقارنة بالتفصيل'**
  String get detailedComparison;

  /// No description provided for @view.
  ///
  /// In ar, this message translates to:
  /// **'عرض {arg0}'**
  String view(String arg0);

  /// No description provided for @greenHighlightsTheAdvantageForEachCriterion.
  ///
  /// In ar, this message translates to:
  /// **'الخلفية الخضراء تبرز الميزة في كل معيار. تُعرض الأسعار حسب الباقات المتاحة لكل مكان رياضي.'**
  String get greenHighlightsTheAdvantageForEachCriterion;

  /// No description provided for @venueReviews.
  ///
  /// In ar, this message translates to:
  /// **'تقييمات المكان'**
  String get venueReviews;

  /// No description provided for @everyExperienceMakesADifference.
  ///
  /// In ar, this message translates to:
  /// **'كل تجربة تصنع فرقًا'**
  String get everyExperienceMakesADifference;

  /// No description provided for @writeTheFirstReview.
  ///
  /// In ar, this message translates to:
  /// **'اكتب أول تقييم'**
  String get writeTheFirstReview;

  /// No description provided for @membersExperiences.
  ///
  /// In ar, this message translates to:
  /// **'تجارب المتدربين'**
  String get membersExperiences;

  /// No description provided for @unableToLoadReviews.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحميل التقييمات'**
  String get unableToLoadReviews;

  /// No description provided for @outOf2.
  ///
  /// In ar, this message translates to:
  /// **'من ٥'**
  String get outOf2;

  /// No description provided for @reviews.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, one{{arg0} تقييم} two{تقييمان} few{{arg0} تقييمات} many{{arg0} تقييمًا} other{{arg0} تقييمًا}}'**
  String reviews(String arg0, num count);

  /// No description provided for @report.
  ///
  /// In ar, this message translates to:
  /// **'إبلاغ'**
  String get report;

  /// No description provided for @venueResponse.
  ///
  /// In ar, this message translates to:
  /// **'رد المكان'**
  String get venueResponse;

  /// No description provided for @solo.
  ///
  /// In ar, this message translates to:
  /// **'فردية'**
  String get solo;

  /// No description provided for @group.
  ///
  /// In ar, this message translates to:
  /// **'جماعية'**
  String get group;

  /// No description provided for @family2.
  ///
  /// In ar, this message translates to:
  /// **'عائلية'**
  String get family2;

  /// No description provided for @overallExperience.
  ///
  /// In ar, this message translates to:
  /// **'التجربة العامة'**
  String get overallExperience;

  /// No description provided for @staff.
  ///
  /// In ar, this message translates to:
  /// **'الطاقم'**
  String get staff;

  /// No description provided for @cleanliness.
  ///
  /// In ar, this message translates to:
  /// **'النظافة'**
  String get cleanliness;

  /// No description provided for @facilities.
  ///
  /// In ar, this message translates to:
  /// **'المرافق'**
  String get facilities;

  /// No description provided for @valueForMoney.
  ///
  /// In ar, this message translates to:
  /// **'القيمة مقابل السعر'**
  String get valueForMoney;

  /// No description provided for @chooseARatingForEveryCategory.
  ///
  /// In ar, this message translates to:
  /// **'اختر تقييمًا لكل فئة.'**
  String get chooseARatingForEveryCategory;

  /// No description provided for @chooseYourVisitDate.
  ///
  /// In ar, this message translates to:
  /// **'اختر تاريخ الزيارة.'**
  String get chooseYourVisitDate;

  /// No description provided for @weVeReceivedYourReview.
  ///
  /// In ar, this message translates to:
  /// **'وصلنا تقييمك'**
  String get weVeReceivedYourReview;

  /// No description provided for @thanksForSharingYourExperience.
  ///
  /// In ar, this message translates to:
  /// **'شكرًا لمشاركتك التجربة'**
  String get thanksForSharingYourExperience;

  /// No description provided for @backToReviews.
  ///
  /// In ar, this message translates to:
  /// **'العودة للتقييمات'**
  String get backToReviews;

  /// No description provided for @shareYourExperience.
  ///
  /// In ar, this message translates to:
  /// **'شارك تجربتك'**
  String get shareYourExperience;

  /// No description provided for @yourOpinionHelpsOthersChoose.
  ///
  /// In ar, this message translates to:
  /// **'رأيك يساعد غيرك على الاختيار'**
  String get yourOpinionHelpsOthersChoose;

  /// No description provided for @noCompletedBookingsAvailableToReviewYou.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد حجوزات مكتملة متاحة للتقييم. يمكنك إضافة تقييم واحد لكل حجز.'**
  String get noCompletedBookingsAvailableToReviewYou;

  /// No description provided for @chooseTheBookingYouDLikeTo.
  ///
  /// In ar, this message translates to:
  /// **'اختر الحجز الذي تريد تقييمه'**
  String get chooseTheBookingYouDLikeTo;

  /// No description provided for @booking2.
  ///
  /// In ar, this message translates to:
  /// **'حجز #{arg0} · {arg1}'**
  String booking2(String arg0, String arg1);

  /// No description provided for @reviewBooking.
  ///
  /// In ar, this message translates to:
  /// **'تقييم الحجز #{arg0}'**
  String reviewBooking(String arg0);

  /// No description provided for @reviewTitle.
  ///
  /// In ar, this message translates to:
  /// **'عنوان التقييم'**
  String get reviewTitle;

  /// No description provided for @anExperienceWorthRepeating.
  ///
  /// In ar, this message translates to:
  /// **'تجربة تستحق التكرار'**
  String get anExperienceWorthRepeating;

  /// No description provided for @addATitleForYourReview.
  ///
  /// In ar, this message translates to:
  /// **'أضف عنوانًا للتقييم'**
  String get addATitleForYourReview;

  /// No description provided for @yourExperience.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل تجربتك'**
  String get yourExperience;

  /// No description provided for @whatDidYouLikeWhatCouldBe.
  ///
  /// In ar, this message translates to:
  /// **'وش أعجبك؟ ووش ممكن يتحسّن؟'**
  String get whatDidYouLikeWhatCouldBe;

  /// No description provided for @describeYourExperience.
  ///
  /// In ar, this message translates to:
  /// **'اكتب تفاصيل تجربتك'**
  String get describeYourExperience;

  /// No description provided for @visitDate.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الزيارة'**
  String get visitDate;

  /// No description provided for @chooseDate.
  ///
  /// In ar, this message translates to:
  /// **'اختر التاريخ'**
  String get chooseDate;

  /// No description provided for @visitType.
  ///
  /// In ar, this message translates to:
  /// **'نوع الزيارة'**
  String get visitType;

  /// No description provided for @submitReview.
  ///
  /// In ar, this message translates to:
  /// **'إرسال التقييم'**
  String get submitReview;

  /// No description provided for @outOf3.
  ///
  /// In ar, this message translates to:
  /// **'{arg0}: {arg1} من 5'**
  String outOf3(String arg0, String arg1);

  /// No description provided for @yourExperienceHelpsOthers.
  ///
  /// In ar, this message translates to:
  /// **'تجربتك تساعد الآخرين'**
  String get yourExperienceHelpsOthers;

  /// No description provided for @thankYouForYourTimeNyourReview.
  ///
  /// In ar, this message translates to:
  /// **'شكرًا لوقتك ومشاركتك.\nتقييمك قيد المراجعة وسيظهر بعد اعتماده.'**
  String get thankYouForYourTimeNyourReview;

  /// No description provided for @noReviewsForThisVenueYetNyour.
  ///
  /// In ar, this message translates to:
  /// **'ما فيه تقييمات لهذا المكان بعد.\nرأيك يساعد غيرك يختار بثقة.'**
  String get noReviewsForThisVenueYetNyour;

  /// No description provided for @reportSentThankYou.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال البلاغ. شكرًا لك.'**
  String get reportSentThankYou;

  /// No description provided for @reportAReview.
  ///
  /// In ar, this message translates to:
  /// **'الإبلاغ عن تقييم'**
  String get reportAReview;

  /// No description provided for @inappropriateContent.
  ///
  /// In ar, this message translates to:
  /// **'محتوى غير لائق'**
  String get inappropriateContent;

  /// No description provided for @offensiveLanguageOrContentThatDoesnT.
  ///
  /// In ar, this message translates to:
  /// **'لغة مسيئة أو محتوى لا يناسب المجتمع'**
  String get offensiveLanguageOrContentThatDoesnT;

  /// No description provided for @misleadingInformation.
  ///
  /// In ar, this message translates to:
  /// **'معلومات مضللة'**
  String get misleadingInformation;

  /// No description provided for @incorrectInformationOrAnExperienceThatIsn.
  ///
  /// In ar, this message translates to:
  /// **'معلومات خاطئة أو تجربة غير حقيقية'**
  String get incorrectInformationOrAnExperienceThatIsn;

  /// No description provided for @advertisingOrRepeatedContent.
  ///
  /// In ar, this message translates to:
  /// **'إعلان أو محتوى متكرر'**
  String get advertisingOrRepeatedContent;

  /// No description provided for @promotionalContentOrContentUnrelatedToThe.
  ///
  /// In ar, this message translates to:
  /// **'محتوى ترويجي أو غير متعلق بالمكان'**
  String get promotionalContentOrContentUnrelatedToThe;

  /// No description provided for @additionalDetailsOptional.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل إضافية · اختياري'**
  String get additionalDetailsOptional;

  /// No description provided for @tellUsMore.
  ///
  /// In ar, this message translates to:
  /// **'أخبرنا المزيد'**
  String get tellUsMore;

  /// No description provided for @yourReportIsConfidentialYourIdentityWon.
  ///
  /// In ar, this message translates to:
  /// **'البلاغ سري، ولن تظهر هويتك لصاحب التقييم.'**
  String get yourReportIsConfidentialYourIdentityWon;

  /// No description provided for @submitReport.
  ///
  /// In ar, this message translates to:
  /// **'إرسال البلاغ'**
  String get submitReport;

  /// No description provided for @signInToContinue2.
  ///
  /// In ar, this message translates to:
  /// **'سجل الدخول للمتابعة.'**
  String get signInToContinue2;

  /// No description provided for @youVeAlreadyReviewedThisBooking.
  ///
  /// In ar, this message translates to:
  /// **'سبق أن أضفت تقييمًا لهذا الحجز.'**
  String get youVeAlreadyReviewedThisBooking;

  /// No description provided for @yourSessionHasExpiredPleaseSignIn2.
  ///
  /// In ar, this message translates to:
  /// **'انتهت الجلسة. سجل الدخول مجددًا.'**
  String get yourSessionHasExpiredPleaseSignIn2;

  /// No description provided for @unableToCompleteTheRequestPleaseTry.
  ///
  /// In ar, this message translates to:
  /// **'تعذر إكمال الطلب. حاول مجددًا.'**
  String get unableToCompleteTheRequestPleaseTry;

  /// No description provided for @newLabel.
  ///
  /// In ar, this message translates to:
  /// **'جديد'**
  String get newLabel;

  /// No description provided for @continueLabel.
  ///
  /// In ar, this message translates to:
  /// **'متابعة'**
  String get continueLabel;

  /// No description provided for @photoPosition.
  ///
  /// In ar, this message translates to:
  /// **'{arg0} من {arg1}{arg2}'**
  String photoPosition(String arg0, String arg1, String arg2);

  /// No description provided for @verifiedSuffix.
  ///
  /// In ar, this message translates to:
  /// **' · تم التحقق'**
  String get verifiedSuffix;

  /// No description provided for @firstPlace.
  ///
  /// In ar, this message translates to:
  /// **'الأول'**
  String get firstPlace;

  /// No description provided for @secondPlace.
  ///
  /// In ar, this message translates to:
  /// **'الثاني'**
  String get secondPlace;

  /// No description provided for @packagesAndTimedBooking.
  ///
  /// In ar, this message translates to:
  /// **'باقات وحجز موعد'**
  String get packagesAndTimedBooking;

  /// No description provided for @packages.
  ///
  /// In ar, this message translates to:
  /// **'باقات'**
  String get packages;

  /// No description provided for @sortedByDistanceSuffix.
  ///
  /// In ar, this message translates to:
  /// **' · مرتبة حسب المسافة'**
  String get sortedByDistanceSuffix;

  /// No description provided for @visitTypeSuffix.
  ///
  /// In ar, this message translates to:
  /// **' · زيارة {type}'**
  String visitTypeSuffix(String type);

  /// No description provided for @monthlySuffix.
  ///
  /// In ar, this message translates to:
  /// **' شهريًا'**
  String get monthlySuffix;

  /// No description provided for @aiBannerTitle.
  ///
  /// In ar, this message translates to:
  /// **'وش ودّك تلعب اليوم؟'**
  String get aiBannerTitle;

  /// No description provided for @aiBannerLabel.
  ///
  /// In ar, this message translates to:
  /// **'مضمار الذكي'**
  String get aiBannerLabel;

  /// No description provided for @aiBannerHint.
  ///
  /// In ar, this message translates to:
  /// **'اسألني عن أي مكان…'**
  String get aiBannerHint;

  /// No description provided for @aiBannerPadel.
  ///
  /// In ar, this message translates to:
  /// **'أبي ملعب بادل قريب مني'**
  String get aiBannerPadel;

  /// No description provided for @aiBannerGym.
  ///
  /// In ar, this message translates to:
  /// **'وش أفضل نادي في الرياض؟'**
  String get aiBannerGym;

  /// No description provided for @aiBannerActivity.
  ///
  /// In ar, this message translates to:
  /// **'اقترح لي نشاط جديد'**
  String get aiBannerActivity;

  /// No description provided for @arabicLanguageName.
  ///
  /// In ar, this message translates to:
  /// **'العربية'**
  String get arabicLanguageName;

  /// No description provided for @englishLanguageName.
  ///
  /// In ar, this message translates to:
  /// **'الإنجليزية'**
  String get englishLanguageName;

  /// No description provided for @gymInNeighborhoodForAround.
  ///
  /// In ar, this message translates to:
  /// **'نادي ب{neighborhood} بحدود ٣٠٠ ريال'**
  String gymInNeighborhoodForAround(String neighborhood);

  /// No description provided for @gymNearbyForAround.
  ///
  /// In ar, this message translates to:
  /// **'نادي قريب مني بحدود ٣٠٠ ريال'**
  String get gymNearbyForAround;

  /// No description provided for @morningBookingPeriod.
  ///
  /// In ar, this message translates to:
  /// **'الفترة الصباحية'**
  String get morningBookingPeriod;

  /// No description provided for @afternoonBookingPeriod.
  ///
  /// In ar, this message translates to:
  /// **'الفترة العصرية'**
  String get afternoonBookingPeriod;

  /// No description provided for @eveningBookingPeriod.
  ///
  /// In ar, this message translates to:
  /// **'الفترة المسائية'**
  String get eveningBookingPeriod;

  /// No description provided for @fullName.
  ///
  /// In ar, this message translates to:
  /// **'الاسم'**
  String get fullName;

  /// No description provided for @checkYourPhone.
  ///
  /// In ar, this message translates to:
  /// **'تحقّق من رقم جوالك'**
  String get checkYourPhone;

  /// No description provided for @verifyPhone.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد وتسجيل الدخول'**
  String get verifyPhone;

  /// No description provided for @editMobileNumber.
  ///
  /// In ar, this message translates to:
  /// **'تعديل رقم الجوال'**
  String get editMobileNumber;

  /// No description provided for @enterAValidMobileNumber.
  ///
  /// In ar, this message translates to:
  /// **'أدخل رقم جوال صحيح (05xxxxxxxx أو 5xxxxxxxx)'**
  String get enterAValidMobileNumber;

  /// No description provided for @addToAppleWallet.
  ///
  /// In ar, this message translates to:
  /// **'إضافة إلى محفظة Apple'**
  String get addToAppleWallet;

  /// No description provided for @addToGoogleWallet.
  ///
  /// In ar, this message translates to:
  /// **'الإضافة إلى محفظة Google'**
  String get addToGoogleWallet;

  /// No description provided for @walletAdding.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ الإضافة إلى المحفظة…'**
  String get walletAdding;

  /// No description provided for @walletAddFailed.
  ///
  /// In ar, this message translates to:
  /// **'تعذرت الإضافة إلى المحفظة. حاول مرة أخرى.'**
  String get walletAddFailed;

  /// No description provided for @walletRetry.
  ///
  /// In ar, this message translates to:
  /// **'إعادة التحقق من توفر المحفظة'**
  String get walletRetry;

  /// No description provided for @membershipValidity.
  ///
  /// In ar, this message translates to:
  /// **'صلاحية الاشتراك'**
  String get membershipValidity;

  /// No description provided for @bookingDate.
  ///
  /// In ar, this message translates to:
  /// **'تاريخ الحجز'**
  String get bookingDate;

  /// No description provided for @validityDuration.
  ///
  /// In ar, this message translates to:
  /// **'مدة الصلاحية'**
  String get validityDuration;

  /// No description provided for @sessionsRemaining.
  ///
  /// In ar, this message translates to:
  /// **'الجلسات المتبقية'**
  String get sessionsRemaining;

  /// No description provided for @paymentDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل الدفع'**
  String get paymentDetails;

  /// No description provided for @bookingNotes.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات الحجز'**
  String get bookingNotes;

  /// No description provided for @bookingReference.
  ///
  /// In ar, this message translates to:
  /// **'رقم الحجز'**
  String get bookingReference;

  /// No description provided for @bookingCancelled.
  ///
  /// In ar, this message translates to:
  /// **'ملغي'**
  String get bookingCancelled;

  /// No description provided for @bookingPaymentUnpaid.
  ///
  /// In ar, this message translates to:
  /// **'غير مدفوع'**
  String get bookingPaymentUnpaid;

  /// No description provided for @bookingPaymentProcessing.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ التحقق من الدفع'**
  String get bookingPaymentProcessing;

  /// No description provided for @bookingPaymentPaid.
  ///
  /// In ar, this message translates to:
  /// **'مدفوع'**
  String get bookingPaymentPaid;

  /// No description provided for @bookingPaymentPartial.
  ///
  /// In ar, this message translates to:
  /// **'مدفوع جزئياً'**
  String get bookingPaymentPartial;

  /// No description provided for @bookingPaymentRefunded.
  ///
  /// In ar, this message translates to:
  /// **'مسترد'**
  String get bookingPaymentRefunded;

  /// No description provided for @bookingPaymentPartiallyRefunded.
  ///
  /// In ar, this message translates to:
  /// **'مسترد جزئياً'**
  String get bookingPaymentPartiallyRefunded;

  /// No description provided for @bookingPaymentReview.
  ///
  /// In ar, this message translates to:
  /// **'الدفع يحتاج إلى مراجعة'**
  String get bookingPaymentReview;

  /// No description provided for @accessPaymentRequired.
  ///
  /// In ar, this message translates to:
  /// **'يجب تحصيل المبلغ قبل الدخول. رمز QR يعرّف حجزك.'**
  String get accessPaymentRequired;

  /// No description provided for @accessUpcoming.
  ///
  /// In ar, this message translates to:
  /// **'حجزك مؤكد. يتاح الدخول عند وقت البداية.'**
  String get accessUpcoming;

  /// No description provided for @accessUsed.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل الدخول لهذه الزيارة.'**
  String get accessUsed;

  /// No description provided for @accessExhausted.
  ///
  /// In ar, this message translates to:
  /// **'تم استخدام جميع الجلسات.'**
  String get accessExhausted;

  /// No description provided for @accessRevoked.
  ///
  /// In ar, this message translates to:
  /// **'الدخول غير متاح. تواصل مع المنشأة.'**
  String get accessRevoked;

  /// No description provided for @bookingPendingDeadline.
  ///
  /// In ar, this message translates to:
  /// **'آخر موعد للتأكيد'**
  String get bookingPendingDeadline;

  /// No description provided for @cancelBookingAction.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الحجز'**
  String get cancelBookingAction;

  /// No description provided for @cancelBookingQuestion.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد إلغاء هذا الحجز؟'**
  String get cancelBookingQuestion;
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
    'that was used.',
  );
}
