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
