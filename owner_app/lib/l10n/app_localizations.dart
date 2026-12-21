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

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Mudmar Owner'**
  String get appTitle;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Your venues, together'**
  String get welcome;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Manage your sports venues and your team.'**
  String get welcomeBody;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @requiredField.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get requiredField;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get invalidEmail;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @signOutBody.
  ///
  /// In en, this message translates to:
  /// **'Sign out of your owner account on this device?'**
  String get signOutBody;

  /// No description provided for @organizations.
  ///
  /// In en, this message translates to:
  /// **'Organizations'**
  String get organizations;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get noResults;

  /// No description provided for @unableToLoad.
  ///
  /// In en, this message translates to:
  /// **'Unable to load. Try again.'**
  String get unableToLoad;

  /// No description provided for @networkError.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get networkError;

  /// No description provided for @sessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Please sign in again.'**
  String get sessionExpired;

  /// No description provided for @accessDenied.
  ///
  /// In en, this message translates to:
  /// **'You do not have access to this action.'**
  String get accessDenied;

  /// No description provided for @validationError.
  ///
  /// In en, this message translates to:
  /// **'Check the information and try again.'**
  String get validationError;

  /// No description provided for @rateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait and try again.'**
  String get rateLimited;

  /// No description provided for @invalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Check your email and password.'**
  String get invalidCredentials;

  /// No description provided for @storageError.
  ///
  /// In en, this message translates to:
  /// **'Unable to access secure storage. Please try again.'**
  String get storageError;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @noAccess.
  ///
  /// In en, this message translates to:
  /// **'No organizations available'**
  String get noAccess;

  /// No description provided for @noAccessBody.
  ///
  /// In en, this message translates to:
  /// **'Contact your organization administrator to arrange access.'**
  String get noAccessBody;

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

  /// No description provided for @arabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get arabic;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @sessionCheck.
  ///
  /// In en, this message translates to:
  /// **'Checking your account'**
  String get sessionCheck;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @signedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as'**
  String get signedInAs;

  /// No description provided for @nothingSelected.
  ///
  /// In en, this message translates to:
  /// **'Nothing selected'**
  String get nothingSelected;

  /// No description provided for @select.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get select;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @places.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get places;

  /// No description provided for @bookings.
  ///
  /// In en, this message translates to:
  /// **'Bookings'**
  String get bookings;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @chooseOrganization.
  ///
  /// In en, this message translates to:
  /// **'Choose an organization'**
  String get chooseOrganization;

  /// No description provided for @switchOrganization.
  ///
  /// In en, this message translates to:
  /// **'Switch organization'**
  String get switchOrganization;

  /// No description provided for @choosePlace.
  ///
  /// In en, this message translates to:
  /// **'Choose a place'**
  String get choosePlace;

  /// No description provided for @allPlaces.
  ///
  /// In en, this message translates to:
  /// **'All places'**
  String get allPlaces;

  /// No description provided for @switchPlace.
  ///
  /// In en, this message translates to:
  /// **'Switch place'**
  String get switchPlace;

  /// No description provided for @currentScope.
  ///
  /// In en, this message translates to:
  /// **'Current scope'**
  String get currentScope;

  /// No description provided for @refreshAccess.
  ///
  /// In en, this message translates to:
  /// **'Refresh access'**
  String get refreshAccess;

  /// No description provided for @accessChanged.
  ///
  /// In en, this message translates to:
  /// **'Your access has changed'**
  String get accessChanged;

  /// No description provided for @accessChangedBody.
  ///
  /// In en, this message translates to:
  /// **'This organization or action is unavailable. Refresh your access or choose another organization.'**
  String get accessChangedBody;

  /// No description provided for @choosePlaceForBookings.
  ///
  /// In en, this message translates to:
  /// **'Choose a place to view its bookings.'**
  String get choosePlaceForBookings;

  /// No description provided for @placeAccessRequired.
  ///
  /// In en, this message translates to:
  /// **'Ask your administrator for place viewing access to select a place.'**
  String get placeAccessRequired;

  /// No description provided for @noPlaces.
  ///
  /// In en, this message translates to:
  /// **'No places are assigned to you yet.'**
  String get noPlaces;

  /// No description provided for @yourWork.
  ///
  /// In en, this message translates to:
  /// **'Your workspace'**
  String get yourWork;

  /// No description provided for @yourWorkBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a section to manage your daily work.'**
  String get yourWorkBody;

  /// No description provided for @viewPlaces.
  ///
  /// In en, this message translates to:
  /// **'View places'**
  String get viewPlaces;

  /// No description provided for @viewBookings.
  ///
  /// In en, this message translates to:
  /// **'View bookings'**
  String get viewBookings;

  /// No description provided for @readOnly.
  ///
  /// In en, this message translates to:
  /// **'Viewing access'**
  String get readOnly;

  /// No description provided for @accountInactive.
  ///
  /// In en, this message translates to:
  /// **'Your account is unavailable. Contact your organization administrator.'**
  String get accountInactive;

  /// No description provided for @checkAccess.
  ///
  /// In en, this message translates to:
  /// **'Checking access'**
  String get checkAccess;

  /// No description provided for @noBookings.
  ///
  /// In en, this message translates to:
  /// **'No bookings found for this place.'**
  String get noBookings;

  /// No description provided for @bookingReference.
  ///
  /// In en, this message translates to:
  /// **'Booking reference'**
  String get bookingReference;

  /// No description provided for @tryAnotherOrganization.
  ///
  /// In en, this message translates to:
  /// **'Choose another organization'**
  String get tryAnotherOrganization;

  /// No description provided for @allPlaceAccess.
  ///
  /// In en, this message translates to:
  /// **'All-place access'**
  String get allPlaceAccess;

  /// No description provided for @specificPlaceAccess.
  ///
  /// In en, this message translates to:
  /// **'Assigned-place access'**
  String get specificPlaceAccess;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statusPending;

  /// No description provided for @statusConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get statusConfirmed;

  /// No description provided for @statusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get statusCompleted;

  /// No description provided for @statusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCancelled;

  /// No description provided for @statusExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get statusExpired;

  /// No description provided for @statusUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get statusUnavailable;

  /// No description provided for @addPlace.
  ///
  /// In en, this message translates to:
  /// **'Add place'**
  String get addPlace;

  /// No description provided for @editPlace.
  ///
  /// In en, this message translates to:
  /// **'Edit place'**
  String get editPlace;

  /// No description provided for @placeDetails.
  ///
  /// In en, this message translates to:
  /// **'Place details'**
  String get placeDetails;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @description.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get description;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @city.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get city;

  /// No description provided for @district.
  ///
  /// In en, this message translates to:
  /// **'District'**
  String get district;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @whatsapp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get whatsapp;

  /// No description provided for @bookingType.
  ///
  /// In en, this message translates to:
  /// **'Booking type'**
  String get bookingType;

  /// No description provided for @packagesOnly.
  ///
  /// In en, this message translates to:
  /// **'Packages'**
  String get packagesOnly;

  /// No description provided for @slotsOnly.
  ///
  /// In en, this message translates to:
  /// **'Time slots'**
  String get slotsOnly;

  /// No description provided for @bothBookingTypes.
  ///
  /// In en, this message translates to:
  /// **'Packages and time slots'**
  String get bothBookingTypes;

  /// No description provided for @audience.
  ///
  /// In en, this message translates to:
  /// **'Audience'**
  String get audience;

  /// No description provided for @men.
  ///
  /// In en, this message translates to:
  /// **'Men'**
  String get men;

  /// No description provided for @women.
  ///
  /// In en, this message translates to:
  /// **'Women'**
  String get women;

  /// No description provided for @everyone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get everyone;

  /// No description provided for @cancellationHours.
  ///
  /// In en, this message translates to:
  /// **'Cancellation notice (hours)'**
  String get cancellationHours;

  /// No description provided for @draft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get draft;

  /// No description provided for @published.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get published;

  /// No description provided for @archived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archived;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @allStatuses.
  ///
  /// In en, this message translates to:
  /// **'All statuses'**
  String get allStatuses;

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortBy;

  /// No description provided for @nameAscending.
  ///
  /// In en, this message translates to:
  /// **'Name A–Z'**
  String get nameAscending;

  /// No description provided for @nameDescending.
  ///
  /// In en, this message translates to:
  /// **'Name Z–A'**
  String get nameDescending;

  /// No description provided for @oldestFirst.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get oldestFirst;

  /// No description provided for @newestFirst.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get newestFirst;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Changes saved'**
  String get saved;

  /// No description provided for @discardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get discardTitle;

  /// No description provided for @discardBody.
  ///
  /// In en, this message translates to:
  /// **'You have unsaved changes. Leave this screen?'**
  String get discardBody;

  /// No description provided for @conflict.
  ///
  /// In en, this message translates to:
  /// **'This content changed. Reload it before saving again.'**
  String get conflict;

  /// No description provided for @reload.
  ///
  /// In en, this message translates to:
  /// **'Reload'**
  String get reload;

  /// No description provided for @invalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number in the allowed range.'**
  String get invalidNumber;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @latitude.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get latitude;

  /// No description provided for @longitude.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get longitude;

  /// No description provided for @searchAddress.
  ///
  /// In en, this message translates to:
  /// **'Search address'**
  String get searchAddress;

  /// No description provided for @useCurrentLocation.
  ///
  /// In en, this message translates to:
  /// **'Use my location'**
  String get useCurrentLocation;

  /// No description provided for @locationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Location is unavailable. You can enter the address and coordinates manually.'**
  String get locationUnavailable;

  /// No description provided for @mapUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Map unavailable. You can still enter the address and coordinates.'**
  String get mapUnavailable;

  /// No description provided for @amenities.
  ///
  /// In en, this message translates to:
  /// **'Amenities'**
  String get amenities;

  /// No description provided for @openingHours.
  ///
  /// In en, this message translates to:
  /// **'Opening hours'**
  String get openingHours;

  /// No description provided for @photos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get photos;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @publication.
  ///
  /// In en, this message translates to:
  /// **'Publication status'**
  String get publication;

  /// No description provided for @publicationBody.
  ///
  /// In en, this message translates to:
  /// **'Change the visibility of this place for customers?'**
  String get publicationBody;

  /// No description provided for @rating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get rating;

  /// No description provided for @reviewsCount.
  ///
  /// In en, this message translates to:
  /// **'Reviews'**
  String get reviewsCount;

  /// No description provided for @noRating.
  ///
  /// In en, this message translates to:
  /// **'No ratings yet'**
  String get noRating;

  /// No description provided for @closed.
  ///
  /// In en, this message translates to:
  /// **'Closed on this day'**
  String get closed;

  /// No description provided for @weekday.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get weekday;

  /// No description provided for @sunday.
  ///
  /// In en, this message translates to:
  /// **'Sunday'**
  String get sunday;

  /// No description provided for @monday.
  ///
  /// In en, this message translates to:
  /// **'Monday'**
  String get monday;

  /// No description provided for @tuesday.
  ///
  /// In en, this message translates to:
  /// **'Tuesday'**
  String get tuesday;

  /// No description provided for @wednesday.
  ///
  /// In en, this message translates to:
  /// **'Wednesday'**
  String get wednesday;

  /// No description provided for @thursday.
  ///
  /// In en, this message translates to:
  /// **'Thursday'**
  String get thursday;

  /// No description provided for @friday.
  ///
  /// In en, this message translates to:
  /// **'Friday'**
  String get friday;

  /// No description provided for @saturday.
  ///
  /// In en, this message translates to:
  /// **'Saturday'**
  String get saturday;

  /// No description provided for @opensAt.
  ///
  /// In en, this message translates to:
  /// **'Opens at (HH:mm)'**
  String get opensAt;

  /// No description provided for @closesAt.
  ///
  /// In en, this message translates to:
  /// **'Closes at (HH:mm)'**
  String get closesAt;

  /// No description provided for @addInterval.
  ///
  /// In en, this message translates to:
  /// **'Add interval'**
  String get addInterval;

  /// No description provided for @editInterval.
  ///
  /// In en, this message translates to:
  /// **'Edit interval'**
  String get editInterval;

  /// No description provided for @invalidHours.
  ///
  /// In en, this message translates to:
  /// **'Use HH:mm and a closing time after opening. Split overnight hours across days.'**
  String get invalidHours;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteBody.
  ///
  /// In en, this message translates to:
  /// **'Delete this item?'**
  String get deleteBody;

  /// No description provided for @cover.
  ///
  /// In en, this message translates to:
  /// **'Cover photo'**
  String get cover;

  /// No description provided for @setCover.
  ///
  /// In en, this message translates to:
  /// **'Set as cover'**
  String get setCover;

  /// No description provided for @altText.
  ///
  /// In en, this message translates to:
  /// **'Photo description'**
  String get altText;

  /// No description provided for @addPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get addPhoto;

  /// No description provided for @camera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get camera;

  /// No description provided for @photoLibrary.
  ///
  /// In en, this message translates to:
  /// **'Photo library'**
  String get photoLibrary;

  /// No description provided for @moveUp.
  ///
  /// In en, this message translates to:
  /// **'Move earlier'**
  String get moveUp;

  /// No description provided for @moveDown.
  ///
  /// In en, this message translates to:
  /// **'Move later'**
  String get moveDown;

  /// No description provided for @uploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading photo'**
  String get uploading;

  /// No description provided for @uploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Upload failed. Check whether the photo was saved before retrying.'**
  String get uploadFailed;

  /// No description provided for @invalidPhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose a JPG, PNG or WebP image no larger than 10 MB.'**
  String get invalidPhoto;

  /// No description provided for @noPhotos.
  ///
  /// In en, this message translates to:
  /// **'No photos yet'**
  String get noPhotos;

  /// No description provided for @noAmenities.
  ///
  /// In en, this message translates to:
  /// **'No amenities selected'**
  String get noAmenities;

  /// No description provided for @noPreviewDescription.
  ///
  /// In en, this message translates to:
  /// **'Add a description to tell customers about this place.'**
  String get noPreviewDescription;

  /// No description provided for @selectForBookings.
  ///
  /// In en, this message translates to:
  /// **'Use this place for bookings'**
  String get selectForBookings;

  /// No description provided for @newOrganization.
  ///
  /// In en, this message translates to:
  /// **'Add organization'**
  String get newOrganization;

  /// No description provided for @organizationDetails.
  ///
  /// In en, this message translates to:
  /// **'Organization details'**
  String get organizationDetails;

  /// No description provided for @billingDetails.
  ///
  /// In en, this message translates to:
  /// **'Billing details'**
  String get billingDetails;

  /// No description provided for @contactEmail.
  ///
  /// In en, this message translates to:
  /// **'Contact email'**
  String get contactEmail;

  /// No description provided for @contactPhone.
  ///
  /// In en, this message translates to:
  /// **'Contact phone'**
  String get contactPhone;

  /// No description provided for @legalName.
  ///
  /// In en, this message translates to:
  /// **'Legal name'**
  String get legalName;

  /// No description provided for @registrationNumber.
  ///
  /// In en, this message translates to:
  /// **'Registration number'**
  String get registrationNumber;

  /// No description provided for @taxNumber.
  ///
  /// In en, this message translates to:
  /// **'Tax number (if applicable)'**
  String get taxNumber;

  /// No description provided for @billingAddress.
  ///
  /// In en, this message translates to:
  /// **'Billing address'**
  String get billingAddress;

  /// No description provided for @billingEmail.
  ///
  /// In en, this message translates to:
  /// **'Billing email'**
  String get billingEmail;

  /// No description provided for @imageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Image unavailable'**
  String get imageUnavailable;

  /// No description provided for @noCategories.
  ///
  /// In en, this message translates to:
  /// **'No active categories. Contact your administrator.'**
  String get noCategories;

  /// No description provided for @amenityLimit.
  ///
  /// In en, this message translates to:
  /// **'You can change up to 100 amenities at a time.'**
  String get amenityLimit;

  /// No description provided for @hourTimezone.
  ///
  /// In en, this message translates to:
  /// **'Opening hours use Riyadh time. Resource availability is managed separately.'**
  String get hourTimezone;

  /// No description provided for @savedDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft saved'**
  String get savedDraft;

  /// No description provided for @chooseStatus.
  ///
  /// In en, this message translates to:
  /// **'Choose publication status'**
  String get chooseStatus;

  /// No description provided for @photoDeleteCover.
  ///
  /// In en, this message translates to:
  /// **'Deleting the cover leaves this place without a cover until you choose another photo. Continue?'**
  String get photoDeleteCover;

  /// No description provided for @ownerSignIn.
  ///
  /// In en, this message translates to:
  /// **'Owner sign in'**
  String get ownerSignIn;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back to Mudmar'**
  String get welcomeBack;

  /// No description provided for @businessCloser.
  ///
  /// In en, this message translates to:
  /// **'Your business, closer'**
  String get businessCloser;

  /// No description provided for @businessWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome back. Everything about your organization in one place.'**
  String get businessWelcome;

  /// No description provided for @emailHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address'**
  String get emailHint;

  /// No description provided for @passwordHint.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get passwordHint;

  /// No description provided for @forgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get forgotPassword;

  /// No description provided for @signInHelp.
  ///
  /// In en, this message translates to:
  /// **'Sign-in help'**
  String get signInHelp;

  /// No description provided for @signInHelpBody.
  ///
  /// In en, this message translates to:
  /// **'Contact your organization administrator for help signing in or recovering your password.'**
  String get signInHelpBody;

  /// No description provided for @organizationPickerBody.
  ///
  /// In en, this message translates to:
  /// **'View the right organization'**
  String get organizationPickerBody;

  /// No description provided for @placesHeading.
  ///
  /// In en, this message translates to:
  /// **'Organizations and places'**
  String get placesHeading;

  /// No description provided for @placesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your business in one view'**
  String get placesSubtitle;

  /// No description provided for @bookingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A clear view of time slots and packages'**
  String get bookingsSubtitle;

  /// No description provided for @moreSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Settings that keep your team organized'**
  String get moreSubtitle;

  /// No description provided for @manageOrganization.
  ///
  /// In en, this message translates to:
  /// **'Organization management'**
  String get manageOrganization;

  /// No description provided for @accountPreferences.
  ///
  /// In en, this message translates to:
  /// **'Account preferences and support'**
  String get accountPreferences;

  /// No description provided for @currentOrganization.
  ///
  /// In en, this message translates to:
  /// **'Current organization'**
  String get currentOrganization;

  /// No description provided for @yourDay.
  ///
  /// In en, this message translates to:
  /// **'Your day in Mudmar'**
  String get yourDay;

  /// No description provided for @photoStudio.
  ///
  /// In en, this message translates to:
  /// **'Photo studio'**
  String get photoStudio;

  /// No description provided for @photoStudioHeadline.
  ///
  /// In en, this message translates to:
  /// **'Your place starts here'**
  String get photoStudioHeadline;

  /// No description provided for @photoOptions.
  ///
  /// In en, this message translates to:
  /// **'Photo options'**
  String get photoOptions;

  /// No description provided for @photoGallery.
  ///
  /// In en, this message translates to:
  /// **'Place photos'**
  String get photoGallery;

  /// No description provided for @photoHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo to edit or set as cover'**
  String get photoHint;

  /// No description provided for @coverDescription.
  ///
  /// In en, this message translates to:
  /// **'The first thing customers see on your place page'**
  String get coverDescription;

  /// No description provided for @noSelectedPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photos to introduce customers to your place'**
  String get noSelectedPhoto;

  /// No description provided for @billingHeading.
  ///
  /// In en, this message translates to:
  /// **'Legal identity and billing address'**
  String get billingHeading;

  /// No description provided for @organizationStart.
  ///
  /// In en, this message translates to:
  /// **'Start organizing your business'**
  String get organizationStart;

  /// No description provided for @publishPlace.
  ///
  /// In en, this message translates to:
  /// **'Publish place'**
  String get publishPlace;

  /// No description provided for @draftPlace.
  ///
  /// In en, this message translates to:
  /// **'Move to draft'**
  String get draftPlace;

  /// No description provided for @archivePlace.
  ///
  /// In en, this message translates to:
  /// **'Archive place'**
  String get archivePlace;

  /// No description provided for @backToPlace.
  ///
  /// In en, this message translates to:
  /// **'Back to place'**
  String get backToPlace;

  /// No description provided for @saveDetails.
  ///
  /// In en, this message translates to:
  /// **'Save details'**
  String get saveDetails;

  /// No description provided for @confirmLocation.
  ///
  /// In en, this message translates to:
  /// **'Confirm location'**
  String get confirmLocation;

  /// No description provided for @locationHint.
  ///
  /// In en, this message translates to:
  /// **'Move the map to choose the location'**
  String get locationHint;

  /// No description provided for @viewPlaceBookings.
  ///
  /// In en, this message translates to:
  /// **'View this place’s bookings'**
  String get viewPlaceBookings;

  /// No description provided for @currencySar.
  ///
  /// In en, this message translates to:
  /// **'SAR'**
  String get currencySar;

  /// No description provided for @allOrganizations.
  ///
  /// In en, this message translates to:
  /// **'All organizations'**
  String get allOrganizations;

  /// No description provided for @todayLabel.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get todayLabel;

  /// No description provided for @confirmedIncome.
  ///
  /// In en, this message translates to:
  /// **'Confirmed booking value'**
  String get confirmedIncome;

  /// No description provided for @confirmedBookingsToday.
  ///
  /// In en, this message translates to:
  /// **'confirmed bookings today'**
  String get confirmedBookingsToday;

  /// No description provided for @collectedLabel.
  ///
  /// In en, this message translates to:
  /// **'Collected'**
  String get collectedLabel;

  /// No description provided for @outstandingLabel.
  ///
  /// In en, this message translates to:
  /// **'Outstanding'**
  String get outstandingLabel;

  /// No description provided for @bookingsToday.
  ///
  /// In en, this message translates to:
  /// **'Today’s bookings'**
  String get bookingsToday;

  /// No description provided for @pendingRequests.
  ///
  /// In en, this message translates to:
  /// **'requests awaiting you'**
  String get pendingRequests;

  /// No description provided for @reviewRequestsBody.
  ///
  /// In en, this message translates to:
  /// **'Review requests to confirm your customers’ bookings'**
  String get reviewRequestsBody;

  /// No description provided for @nextBooking.
  ///
  /// In en, this message translates to:
  /// **'Next booking'**
  String get nextBooking;

  /// No description provided for @noUpcoming.
  ///
  /// In en, this message translates to:
  /// **'No upcoming bookings today'**
  String get noUpcoming;

  /// No description provided for @manualBooking.
  ///
  /// In en, this message translates to:
  /// **'Add manual booking'**
  String get manualBooking;

  /// No description provided for @scanBooking.
  ///
  /// In en, this message translates to:
  /// **'Scan booking QR'**
  String get scanBooking;

  /// No description provided for @requestsTitle.
  ///
  /// In en, this message translates to:
  /// **'Booking requests'**
  String get requestsTitle;

  /// No description provided for @requestReview.
  ///
  /// In en, this message translates to:
  /// **'Review booking request'**
  String get requestReview;

  /// No description provided for @pendingRequestStatus.
  ///
  /// In en, this message translates to:
  /// **'Awaiting approval'**
  String get pendingRequestStatus;

  /// No description provided for @acceptedRequestStatus.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get acceptedRequestStatus;

  /// No description provided for @rejectedRequestStatus.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get rejectedRequestStatus;

  /// No description provided for @acceptRequest.
  ///
  /// In en, this message translates to:
  /// **'Accept request'**
  String get acceptRequest;

  /// No description provided for @rejectRequest.
  ///
  /// In en, this message translates to:
  /// **'Reject with a reason'**
  String get rejectRequest;

  /// No description provided for @rejectionReason.
  ///
  /// In en, this message translates to:
  /// **'Rejection reason'**
  String get rejectionReason;

  /// No description provided for @requestExpired.
  ///
  /// In en, this message translates to:
  /// **'Request expired'**
  String get requestExpired;

  /// No description provided for @requestDecided.
  ///
  /// In en, this message translates to:
  /// **'Request updated'**
  String get requestDecided;

  /// No description provided for @noPendingRequests.
  ///
  /// In en, this message translates to:
  /// **'No requests in this list'**
  String get noPendingRequests;

  /// No description provided for @bookingDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Booking details'**
  String get bookingDetailsTitle;

  /// No description provided for @customerName.
  ///
  /// In en, this message translates to:
  /// **'Customer name'**
  String get customerName;

  /// No description provided for @bookingResource.
  ///
  /// In en, this message translates to:
  /// **'Resource'**
  String get bookingResource;

  /// No description provided for @bookingPackage.
  ///
  /// In en, this message translates to:
  /// **'Package'**
  String get bookingPackage;

  /// No description provided for @startTime.
  ///
  /// In en, this message translates to:
  /// **'Start time'**
  String get startTime;

  /// No description provided for @endTime.
  ///
  /// In en, this message translates to:
  /// **'End time'**
  String get endTime;

  /// No description provided for @bookingTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get bookingTotal;

  /// No description provided for @paidLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paidLabel;

  /// No description provided for @unpaidLabel.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get unpaidLabel;

  /// No description provided for @partialPaidLabel.
  ///
  /// In en, this message translates to:
  /// **'Partially paid'**
  String get partialPaidLabel;

  /// No description provided for @paymentRecords.
  ///
  /// In en, this message translates to:
  /// **'Payment records'**
  String get paymentRecords;

  /// No description provided for @bookingHistory.
  ///
  /// In en, this message translates to:
  /// **'Booking history'**
  String get bookingHistory;

  /// No description provided for @createdBy.
  ///
  /// In en, this message translates to:
  /// **'Created by'**
  String get createdBy;

  /// No description provided for @manualBookingTitle.
  ///
  /// In en, this message translates to:
  /// **'New manual booking'**
  String get manualBookingTitle;

  /// No description provided for @bookingStepOne.
  ///
  /// In en, this message translates to:
  /// **'1 of 3 · Place and customer'**
  String get bookingStepOne;

  /// No description provided for @bookingStepTwo.
  ///
  /// In en, this message translates to:
  /// **'2 of 3 · Choose a booking'**
  String get bookingStepTwo;

  /// No description provided for @bookingStepThree.
  ///
  /// In en, this message translates to:
  /// **'3 of 3 · Review and confirm'**
  String get bookingStepThree;

  /// No description provided for @bookingNotes.
  ///
  /// In en, this message translates to:
  /// **'Note · optional'**
  String get bookingNotes;

  /// No description provided for @chooseBooking.
  ///
  /// In en, this message translates to:
  /// **'Continue to booking selection'**
  String get chooseBooking;

  /// No description provided for @chooseResource.
  ///
  /// In en, this message translates to:
  /// **'Choose a resource'**
  String get chooseResource;

  /// No description provided for @choosePackage.
  ///
  /// In en, this message translates to:
  /// **'Choose a package'**
  String get choosePackage;

  /// No description provided for @chooseDate.
  ///
  /// In en, this message translates to:
  /// **'Choose date'**
  String get chooseDate;

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'Duration in minutes'**
  String get durationMinutes;

  /// No description provided for @availableTimes.
  ///
  /// In en, this message translates to:
  /// **'Available times'**
  String get availableTimes;

  /// No description provided for @notAvailableTime.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get notAvailableTime;

  /// No description provided for @reviewBooking.
  ///
  /// In en, this message translates to:
  /// **'Review booking'**
  String get reviewBooking;

  /// No description provided for @confirmBooking.
  ///
  /// In en, this message translates to:
  /// **'Confirm booking'**
  String get confirmBooking;

  /// No description provided for @payOnArrivalNote.
  ///
  /// In en, this message translates to:
  /// **'The booking will be confirmed with payment due on arrival. Collection is recorded separately.'**
  String get payOnArrivalNote;

  /// No description provided for @bookingSaved.
  ///
  /// In en, this message translates to:
  /// **'Booking confirmed'**
  String get bookingSaved;

  /// No description provided for @priceChanged.
  ///
  /// In en, this message translates to:
  /// **'Price or availability changed. Review the booking and try again.'**
  String get priceChanged;

  /// No description provided for @scanBookingTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan booking QR'**
  String get scanBookingTitle;

  /// No description provided for @scanBookingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the customer’s QR code'**
  String get scanBookingSubtitle;

  /// No description provided for @scanFrameHint.
  ///
  /// In en, this message translates to:
  /// **'Place the QR code inside the frame'**
  String get scanFrameHint;

  /// No description provided for @checkBeforeArrival.
  ///
  /// In en, this message translates to:
  /// **'Verify before check-in'**
  String get checkBeforeArrival;

  /// No description provided for @checkBeforeArrivalBody.
  ///
  /// In en, this message translates to:
  /// **'Booking details and eligibility appear before you confirm check-in.'**
  String get checkBeforeArrivalBody;

  /// No description provided for @manualCode.
  ///
  /// In en, this message translates to:
  /// **'Enter booking reference manually'**
  String get manualCode;

  /// No description provided for @cameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Camera unavailable. Enter the booking reference manually.'**
  String get cameraUnavailable;

  /// No description provided for @startCamera.
  ///
  /// In en, this message translates to:
  /// **'Start camera'**
  String get startCamera;

  /// No description provided for @bookingCode.
  ///
  /// In en, this message translates to:
  /// **'QR code or booking reference'**
  String get bookingCode;

  /// No description provided for @findBooking.
  ///
  /// In en, this message translates to:
  /// **'Find booking'**
  String get findBooking;

  /// No description provided for @bookingFound.
  ///
  /// In en, this message translates to:
  /// **'Booking found'**
  String get bookingFound;

  /// No description provided for @reviewBeforeCheckIn.
  ///
  /// In en, this message translates to:
  /// **'Review the booking before confirming check-in'**
  String get reviewBeforeCheckIn;

  /// No description provided for @confirmCheckIn.
  ///
  /// In en, this message translates to:
  /// **'Confirm check-in'**
  String get confirmCheckIn;

  /// No description provided for @checkInSaved.
  ///
  /// In en, this message translates to:
  /// **'Checked in'**
  String get checkInSaved;

  /// No description provided for @scanAnother.
  ///
  /// In en, this message translates to:
  /// **'Enter another booking reference'**
  String get scanAnother;

  /// No description provided for @checkInUnpaid.
  ///
  /// In en, this message translates to:
  /// **'The amount due has not been collected.'**
  String get checkInUnpaid;

  /// No description provided for @checkInEarly.
  ///
  /// In en, this message translates to:
  /// **'The booking has not started yet.'**
  String get checkInEarly;

  /// No description provided for @checkInUsed.
  ///
  /// In en, this message translates to:
  /// **'This booking has already been checked in.'**
  String get checkInUsed;

  /// No description provided for @checkInExhausted.
  ///
  /// In en, this message translates to:
  /// **'This package has no remaining sessions.'**
  String get checkInExhausted;

  /// No description provided for @checkInInvalid.
  ///
  /// In en, this message translates to:
  /// **'This booking is not valid for entry now.'**
  String get checkInInvalid;

  /// No description provided for @dailyPackageEntry.
  ///
  /// In en, this message translates to:
  /// **'One entry per package per day. A session is deducted on confirmed entry.'**
  String get dailyPackageEntry;

  /// No description provided for @checkInSelectPlace.
  ///
  /// In en, this message translates to:
  /// **'Choose the check-in place first'**
  String get checkInSelectPlace;

  /// No description provided for @noAvailableTimes.
  ///
  /// In en, this message translates to:
  /// **'No available times for this date and duration'**
  String get noAvailableTimes;

  /// No description provided for @financialPartial.
  ///
  /// In en, this message translates to:
  /// **'Financial totals cover places whose payments you may view.'**
  String get financialPartial;

  /// No description provided for @bookingRefShort.
  ///
  /// In en, this message translates to:
  /// **'Booking reference'**
  String get bookingRefShort;

  /// No description provided for @noFinancialAccess.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to view amounts'**
  String get noFinancialAccess;

  /// No description provided for @unknownWriteResult.
  ///
  /// In en, this message translates to:
  /// **'Unable to confirm the result. Retry to verify the same operation.'**
  String get unknownWriteResult;

  /// No description provided for @requestsNav.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get requestsNav;

  /// No description provided for @refundedLabel.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get refundedLabel;

  /// No description provided for @partiallyRefundedLabel.
  ///
  /// In en, this message translates to:
  /// **'Partially refunded'**
  String get partiallyRefundedLabel;

  /// No description provided for @paymentFailedLabel.
  ///
  /// In en, this message translates to:
  /// **'Payment failed'**
  String get paymentFailedLabel;

  /// No description provided for @requestChanged.
  ///
  /// In en, this message translates to:
  /// **'Price or availability changed. Reject this request and ask the customer to submit a new one.'**
  String get requestChanged;

  /// No description provided for @sessionEntryNote.
  ///
  /// In en, this message translates to:
  /// **'Each explicit confirmation consumes one session. Scanning or looking up a booking does not use a session.'**
  String get sessionEntryNote;

  /// No description provided for @sessionsRemaining.
  ///
  /// In en, this message translates to:
  /// **'Sessions remaining'**
  String get sessionsRemaining;

  /// No description provided for @sessionsAfter.
  ///
  /// In en, this message translates to:
  /// **'After confirmation'**
  String get sessionsAfter;

  /// No description provided for @bookingPaymentUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get bookingPaymentUnpaid;

  /// No description provided for @bookingPaymentProcessing.
  ///
  /// In en, this message translates to:
  /// **'Payment processing'**
  String get bookingPaymentProcessing;

  /// No description provided for @bookingPaymentPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get bookingPaymentPaid;

  /// No description provided for @bookingPaymentPartial.
  ///
  /// In en, this message translates to:
  /// **'Partially paid'**
  String get bookingPaymentPartial;

  /// No description provided for @bookingPaymentRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get bookingPaymentRefunded;

  /// No description provided for @bookingPaymentPartiallyRefunded.
  ///
  /// In en, this message translates to:
  /// **'Partially refunded'**
  String get bookingPaymentPartiallyRefunded;

  /// No description provided for @bookingPaymentReview.
  ///
  /// In en, this message translates to:
  /// **'Payment needs review'**
  String get bookingPaymentReview;

  /// No description provided for @accessPaymentRequired.
  ///
  /// In en, this message translates to:
  /// **'Payment must be collected before entry. This QR identifies your booking.'**
  String get accessPaymentRequired;

  /// No description provided for @accessUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Your booking is confirmed. Entry opens at the start time.'**
  String get accessUpcoming;

  /// No description provided for @accessUsed.
  ///
  /// In en, this message translates to:
  /// **'Entry has already been recorded for this visit.'**
  String get accessUsed;

  /// No description provided for @accessExhausted.
  ///
  /// In en, this message translates to:
  /// **'All sessions have been used.'**
  String get accessExhausted;

  /// No description provided for @accessRevoked.
  ///
  /// In en, this message translates to:
  /// **'Entry is unavailable. Contact the venue.'**
  String get accessRevoked;

  /// No description provided for @bookingPendingDeadline.
  ///
  /// In en, this message translates to:
  /// **'Confirmation deadline'**
  String get bookingPendingDeadline;

  /// No description provided for @cancelBookingAction.
  ///
  /// In en, this message translates to:
  /// **'Cancel booking'**
  String get cancelBookingAction;

  /// No description provided for @cancelBookingQuestion.
  ///
  /// In en, this message translates to:
  /// **'Cancel this booking?'**
  String get cancelBookingQuestion;

  /// No description provided for @collectPaymentAction.
  ///
  /// In en, this message translates to:
  /// **'Record payment received'**
  String get collectPaymentAction;

  /// No description provided for @collectPaymentQuestion.
  ///
  /// In en, this message translates to:
  /// **'Confirm that you have received the full outstanding amount.'**
  String get collectPaymentQuestion;

  /// No description provided for @refreshBooking.
  ///
  /// In en, this message translates to:
  /// **'Refresh booking'**
  String get refreshBooking;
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
