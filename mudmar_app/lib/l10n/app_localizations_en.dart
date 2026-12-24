// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get privacyPolicyLink => 'Privacy policy';

  @override
  String get deleteAccountLink => 'Request account deletion';

  @override
  String get nextReservation => 'Your next booking';

  @override
  String get bookAgainAction => 'Book again';

  @override
  String get renewMembershipAction => 'Renew membership';

  @override
  String get pendingFilter => 'Pending';

  @override
  String get bookingModeTitle => 'How would you like to book?';

  @override
  String get choosePackage => 'Choose a package';

  @override
  String get bookTime => 'Book a time';

  @override
  String get paymentMethod => 'Payment method';

  @override
  String get payOnline => 'Pay by card';

  @override
  String get onlineConfirmation =>
      'Your booking is confirmed automatically after payment.';

  @override
  String get checkingPayment => 'Checking payment';

  @override
  String get paymentFailed => 'Payment failed';

  @override
  String get paymentPending => 'Payment pending';

  @override
  String get paymentReview =>
      'Payment needs review. Please contact support about this booking.';

  @override
  String get paymentReceived => 'Payment received';

  @override
  String get checkAgain => 'Check again';

  @override
  String get payToConfirm => 'Pay online to confirm';

  @override
  String get switchToOnlineMessage =>
      'Venue confirmation pauses during checkout. If you close without paying or payment fails, the venue can confirm once we verify that no payment is in progress.';

  @override
  String get resumePayment => 'Continue payment';

  @override
  String get paymentUnavailable => 'Unable to open checkout. Please try again.';

  @override
  String get enableLocationServicesOnYourDeviceThen =>
      'Enable location services on your device, then try again';

  @override
  String get allowLocationAccessToSeeNearbyPlaces =>
      'Allow location access to see nearby places';

  @override
  String get enableLocationPermissionForMudmarInApp =>
      'Enable location permission for Mudmar in app settings';

  @override
  String get unableToFindYourLocationTryAgain =>
      'Unable to find your location. Try again in an open area';

  @override
  String get formattedValue => ', ';

  @override
  String get mudmar => 'Mudmar';

  @override
  String get unableToVerifyYourAccountPleaseTry =>
      'Unable to verify your account. Please try again.';

  @override
  String get tooManyRequestsWaitAMomentAnd =>
      'Too many requests. Wait a moment and try again.';

  @override
  String get unableToCompleteTheRequest => 'Unable to complete the request.';

  @override
  String get unableToConnectCheckYourConnectionAnd =>
      'Unable to connect. Check your connection and try again.';

  @override
  String get unableToSignOutPleaseTryAgain =>
      'Unable to sign out. Please try again.';

  @override
  String get editEmailAddress => 'Edit email address';

  @override
  String get cancel => 'Cancel';

  @override
  String get sendCode => 'Send code';

  @override
  String get reEnterYourPassword => 'Re-enter your password';

  @override
  String get atLeastCharacters => 'At least 8 characters';

  @override
  String get firstName => 'First name';

  @override
  String get ahmed => 'Ahmed';

  @override
  String get alotaibi => 'Alotaibi';

  @override
  String get thisFieldIsRequired => 'This field is required';

  @override
  String get enterAValidEmailAddress => 'Enter a valid email address';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match';

  @override
  String get charactersWithUppercaseAndLowercaseLettersAnd =>
      '8 characters with uppercase and lowercase letters and numbers';

  @override
  String get yourNextPlaceStartsHere => 'Your next place starts here';

  @override
  String get weSentAVerificationCodeTo => 'We sent a verification code to';

  @override
  String get digitVerificationCode => '6-digit verification code';

  @override
  String get enterTheDigitCode => 'Enter the 6-digit code';

  @override
  String get keepYourFavouritesWithYou => 'Keep your favourites with you';

  @override
  String get signInForMoreFeatures => 'Sign in for more features';

  @override
  String get welcomeBack => 'Welcome back';

  @override
  String get phoneCodeInstructions =>
      'Enter your mobile number to receive a verification code.';

  @override
  String get signInAndContinueYourJourney =>
      'Sign in and continue your journey';

  @override
  String get joinMudmar => 'Join Mudmar';

  @override
  String get oneAccountForYourPlacesAndExperiences =>
      'One account for your places and experiences';

  @override
  String get checkYourEmail => 'Check your email';

  @override
  String get justOneMoreStep => 'Just one more step';

  @override
  String get back => 'Back';

  @override
  String get yourFavouritesAndExperiencesTogether =>
      'Your favourites and experiences, together';

  @override
  String get savePlacesWriteReviewsAndManageYour =>
      'Save places, write reviews, and manage your memberships with your account.';

  @override
  String get signIn => 'Sign in';

  @override
  String get createAnAccount => 'Create an account';

  @override
  String get saveFavouritesShareYourExperienceAndTrack =>
      'Save favourites, share your experience, and track memberships.';

  @override
  String get lastName => 'Last name';

  @override
  String get emailAddress => 'Email address';

  @override
  String get password => 'Password';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get createAccount => 'Create account';

  @override
  String get verifyEmail => 'Verify email';

  @override
  String get newToMudmarCreateAnAccount => 'New to Mudmar? Create an account';

  @override
  String get alreadyHaveAnAccountSignIn => 'Already have an account? Sign in';

  @override
  String didnTReceiveACodeResendIn(String arg0) {
    return 'Didn\'t receive a code? Resend in 0:$arg0';
  }

  @override
  String get didnTReceiveACodeResend => 'Didn\'t receive a code? Resend';

  @override
  String get continueAsAGuest => 'Continue as a guest';

  @override
  String get unableToLoadFavouritesPleaseTryAgain =>
      'Unable to load favourites. Please try again.';

  @override
  String get signInToSaveFavourites => 'Sign in to save favourites.';

  @override
  String get unableToSaveFavouritesPleaseTryAgain =>
      'Unable to save favourites. Please try again.';

  @override
  String get month => 'month';

  @override
  String get year => 'year';

  @override
  String days(String arg0, num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$arg0 days',
      one: '$arg0 day',
    );
    return '$_temp0';
  }

  @override
  String get package => 'Package';

  @override
  String get openHours => 'Open 24 hours';

  @override
  String get sunday => 'Sunday';

  @override
  String get monday => 'Monday';

  @override
  String get tuesday => 'Tuesday';

  @override
  String get wednesday => 'Wednesday';

  @override
  String get thursday => 'Thursday';

  @override
  String get friday => 'Friday';

  @override
  String get saturday => 'Saturday';

  @override
  String get openingHoursUnavailable => 'Opening hours unavailable';

  @override
  String get closed => 'Closed';

  @override
  String openNowClosesAt(String arg0) {
    return 'Open now · Closes at $arg0';
  }

  @override
  String get closedNow => 'Closed now';

  @override
  String closedNowOpensAt(String arg0) {
    return 'Closed now · Opens at $arg0';
  }

  @override
  String get noReviewsYet => 'No reviews yet';

  @override
  String meters(String arg0) {
    return '$arg0 m';
  }

  @override
  String get priceUnavailable => 'Price unavailable';

  @override
  String sar(String arg0, String arg1) {
    return 'SAR $arg0$arg1';
  }

  @override
  String get nearestToYou => 'Nearest to you';

  @override
  String get startWithPlacesClosestToYourLocation =>
      'Start with places closest to your location';

  @override
  String get highestRated => 'Highest rated';

  @override
  String get startWithTheHighestRatedPlaces =>
      'Start with the highest-rated places';

  @override
  String get lowestPrice => 'Lowest price';

  @override
  String get startWithTheLowestPrices => 'Start with the lowest prices';

  @override
  String sar2(String arg0) {
    return 'SAR $arg0';
  }

  @override
  String aboutSarMonth(String arg0) {
    return 'About SAR $arg0 / month';
  }

  @override
  String get findingYourLocation => 'Finding your location…';

  @override
  String get setYourCurrentLocation => 'Set your current location';

  @override
  String get areaNameUnavailable => 'Area name unavailable';

  @override
  String get chooseHowYouTrain => 'Choose how you train';

  @override
  String get browseByCategory => 'Browse by category';

  @override
  String get browsePlaces => 'Browse places';

  @override
  String get sportsVenuesAroundYourLocation =>
      'Sports venues around your location';

  @override
  String get nearMe => 'Near me';

  @override
  String km2(String arg0) {
    return '$arg0 km';
  }

  @override
  String get openNow => 'Open now';

  @override
  String get setYourLocationToSeeNearbyPlaces =>
      'Set your location to see nearby places';

  @override
  String get sortResults => 'Sort results';

  @override
  String get chooseHowPlacesAreOrdered => 'Choose how places are ordered';

  @override
  String get setYourLocationToSortByDistance =>
      'Set your location to sort by distance';

  @override
  String get applySorting => 'Apply sorting';

  @override
  String get priceRange => 'Price range';

  @override
  String get fromSar => 'From · SAR';

  @override
  String get enterAValidPrice => 'Enter a valid price';

  @override
  String get toNoLimit => 'To · No limit';

  @override
  String get enterAValidMaximumPrice => 'Enter a valid maximum price';

  @override
  String get confirm => 'Confirm';

  @override
  String get filters => 'Filters';

  @override
  String get membershipDuration => 'Membership duration';

  @override
  String get months => '3 months';

  @override
  String get week => 'Week';

  @override
  String get day => 'Day';

  @override
  String get monthlyPrice => 'Monthly price';

  @override
  String sar3(String arg0, String arg1) {
    return 'SAR $arg0 — $arg1';
  }

  @override
  String get minimumMaximum => 'Minimum — Maximum';

  @override
  String get section => 'Section';

  @override
  String get all => 'All';

  @override
  String get menOnly => 'Men only';

  @override
  String get womenOnly => 'Women only';

  @override
  String get menAndWomen => 'Men and women';

  @override
  String get rating => 'Rating';

  @override
  String andAbove(String arg0) {
    return '$arg0 and above';
  }

  @override
  String get searchRadiusKm => 'Search radius · 7 km';

  @override
  String get searchRadius => 'Search radius';

  @override
  String kmFromYourSelectedLocation(String arg0) {
    return '$arg0 km from your selected location';
  }

  @override
  String get refineYourSearch => 'Refine your search';

  @override
  String get filter => 'Filter';

  @override
  String get clearAll => 'Clear all';

  @override
  String get showFiltersInFullScreen => 'Show filters in full screen';

  @override
  String get closeFilters => 'Close filters';

  @override
  String get amenitiesAndServices => 'Amenities and services';

  @override
  String get unableToLoadAmenitiesAndServices =>
      'Unable to load amenities and services';

  @override
  String get tryAgain => 'Try again';

  @override
  String get noAmenitiesOrServicesAvailable =>
      'No amenities or services available';

  @override
  String get allSections => 'All sections';

  @override
  String get noLimit => 'No limit';

  @override
  String fromSar2(String arg0) {
    return 'From · SAR $arg0';
  }

  @override
  String to(String arg0) {
    return 'To · $arg0';
  }

  @override
  String get km3 => '7 km';

  @override
  String get showResults => 'Show results';

  @override
  String get loadingAmenitiesAndServices => 'Loading amenities and services';

  @override
  String get unableToLoadBookingOptions => 'Unable to load booking options';

  @override
  String get noResourcesAvailableToBook => 'No resources available to book';

  @override
  String get courtOrSpace => 'Court or space';

  @override
  String get showMoreSpaces => 'Show more spaces';

  @override
  String minutes(String arg0, num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$arg0 minutes',
      one: '$arg0 minute',
    );
    return '$_temp0';
  }

  @override
  String get selectDate => 'Select date';

  @override
  String get change => 'Change';

  @override
  String get availableTimes => 'Available times';

  @override
  String get noBookingDurationsAvailableForThisSpace =>
      'No booking durations available for this space';

  @override
  String get booked => 'Booked';

  @override
  String get unableToLoadAvailableTimes => 'Unable to load available times';

  @override
  String get noTimesAvailableOnThisDayChoose =>
      'No times available on this day. Choose another day.';

  @override
  String get showMoreTimes => 'Show more times';

  @override
  String get chooseDateAndTime => 'Choose date and time';

  @override
  String get continueBooking => 'Continue booking';

  @override
  String get weCouldnTFindThisPlaceIn =>
      'We couldn\'t find this place in Saudi Arabia. Try another name.';

  @override
  String get unableToSearchForPlacesPleaseTry =>
      'Unable to search for places. Please try again.';

  @override
  String get unableToLocateThisPlaceChooseA =>
      'Unable to locate this place. Choose a place in Saudi Arabia.';

  @override
  String get unableToLoadTheMap => 'Unable to load the map';

  @override
  String get googleMapsIsCurrentlyUnavailable =>
      'Google Maps is currently unavailable';

  @override
  String get searchForALocation => 'Search for a location';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get myCurrentLocation => 'My current location';

  @override
  String get allowLocationAccessOrSearchForA =>
      'Allow location access or search for a place in Saudi Arabia';

  @override
  String get findMyLocationAgain => 'Find my location again';

  @override
  String get unableToLoadPlaces => 'Unable to load places';

  @override
  String get unableToLoadSomePlaces => 'Unable to load some places';

  @override
  String noPlacesMatchYourSearchWithinKm(String radius) {
    return 'No places match your search within $radius km';
  }

  @override
  String get adjustFilters => 'Adjust filters';

  @override
  String get openSettings => 'Open settings';

  @override
  String get unrated => 'Unrated';

  @override
  String get noDataAvailable => 'No data available';

  @override
  String get unableToLoadData => 'Unable to load data';

  @override
  String get showMore => 'Show more';

  @override
  String get chooseYourPackage => 'Choose your package';

  @override
  String get chooseTheRightPackageForYou => 'Choose the right package for you';

  @override
  String get packageIncludes => 'Package includes';

  @override
  String get pricesMayChangeTheVenueConfirmsThe =>
      'Prices may change. The venue confirms the final price and package details before activation.';

  @override
  String get chooseAPackageToContinue => 'Choose a package to continue';

  @override
  String totalFor(String arg0) {
    return 'Total for $arg0';
  }

  @override
  String continue2(String arg0) {
    return 'Continue · $arg0';
  }

  @override
  String get venuePhotos => 'Venue photos';

  @override
  String get unableToLoadPhotos => 'Unable to load photos';

  @override
  String get thisVenueHasnTAddedPhotosYet =>
      'This venue hasn\'t added photos yet';

  @override
  String photo(String arg0) {
    return 'Photo $arg0';
  }

  @override
  String get swipeToBrowsePhotos => 'Swipe to browse photos';

  @override
  String get unableToLoadMorePhotos => 'Unable to load more photos';

  @override
  String get showMorePhotos => 'Show more photos';

  @override
  String get venueBranches => 'Venue branches';

  @override
  String branches(String arg0, String arg1) {
    return '$arg0 branches$arg1';
  }

  @override
  String get viewBranchesOnTheMap => 'View branches on the map';

  @override
  String get directions => 'Directions';

  @override
  String get trainingAndWellness => 'Training and wellness';

  @override
  String get trainer => 'Trainer';

  @override
  String get relaxation => 'Relaxation';

  @override
  String get pool => 'Pool';

  @override
  String get sauna => 'Sauna';

  @override
  String get comfortAtTheVenue => 'Comfort at the venue';

  @override
  String get services => 'Services';

  @override
  String get spacesForEveryone => 'Spaces for everyone';

  @override
  String get accessibility => 'Accessibility';

  @override
  String get otherFacilities => 'Other facilities';

  @override
  String get facilitiesForYourWorkout => 'Facilities for your workout';

  @override
  String get thisVenueHasnTAddedFacilitiesYet =>
      'This venue hasn\'t added facilities yet';

  @override
  String get onlyFacilitiesAvailableAtThisVenueAre =>
      'Only facilities available at this venue are shown.';

  @override
  String get searchResults => 'Search results';

  @override
  String get findingTheBestOptionsForYou => 'Finding the best options for you';

  @override
  String get letSFindOptionsThatSuitYou => 'Let\'s find options that suit you';

  @override
  String get availablePlaces => 'Available places';

  @override
  String withinKm(String arg0, String arg1) {
    return '$arg0 · Within $arg1 km';
  }

  @override
  String placesForYou(String arg0, String quantity) {
    String _temp0 = intl.Intl.selectLogic(quantity, {
      'one': '$arg0 place for you',
      'other': '$arg0 places for you',
    });
    return '$_temp0';
  }

  @override
  String get searchingForPlaces => 'Searching for places…';

  @override
  String get sortBy => 'Sort by';

  @override
  String get mostVisited => 'Most visited';

  @override
  String get loadingPlaces => 'Loading places';

  @override
  String get loadingOptionsNearYou => 'Loading options near you…';

  @override
  String get widenYourSearch => 'Widen your search?';

  @override
  String get checkYourInternetConnectionNthenTryAgain =>
      'Check your internet connection,\nthen try again.';

  @override
  String get noSportsVenuesMatchYourChoicesNtry =>
      'No sports venues match your choices.\nTry adjusting the filters or location.';

  @override
  String get backToDiscover => 'Back to discover';

  @override
  String get changeLocation => 'Change location';

  @override
  String get browsePlacesFromTheHomeScreen =>
      'Browse places from the home screen';

  @override
  String get searchAnotherNeighbourhoodOrCity =>
      'Search another neighbourhood or city';

  @override
  String get unableToOpenTheLinkPleaseTry =>
      'Unable to open the link. Please try again.';

  @override
  String get venueDetails => 'Venue details';

  @override
  String distanceAway(String arg0) {
    return '$arg0 away';
  }

  @override
  String get removeFromFavourites => 'Remove from favourites';

  @override
  String get addToFavourites => 'Add to favourites';

  @override
  String photos(String arg0, num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$arg0 photos',
      one: '$arg0 photo',
    );
    return '$_temp0';
  }

  @override
  String get branches2 => 'Branches';

  @override
  String get forMen => 'For men';

  @override
  String get forWomen => 'For women';

  @override
  String get forEveryone => 'For everyone';

  @override
  String get viewComparison => 'View comparison';

  @override
  String get continueComparison => 'Continue comparison';

  @override
  String get addToComparison => 'Add to comparison';

  @override
  String get contactTheVenue => 'Contact the venue';

  @override
  String get yourSpaceForYourFavouriteActivity =>
      'Your space for your favourite activity';

  @override
  String get thisVenueHasnTAddedADescription =>
      'This venue hasn\'t added a description yet.';

  @override
  String get chooseYourPreferredDayAndTime =>
      'Choose your preferred day and time';

  @override
  String get packagesAndPrices => 'Packages and prices';

  @override
  String get allPackages => 'All packages';

  @override
  String get noPackagesAvailable => 'No packages available';

  @override
  String get popularChoice => 'Popular choice';

  @override
  String get chooseThisPackage => 'Choose this package';

  @override
  String get everythingYouNeed => 'Everything you need';

  @override
  String get allFacilities => 'All facilities';

  @override
  String get noFacilitiesAddedYet => 'No facilities added yet';

  @override
  String get locationAndBranches => 'Location and branches';

  @override
  String get viewMap => 'View map';

  @override
  String distanceFromYou(String arg0) {
    return '$arg0 from you';
  }

  @override
  String get directionsToTheVenue => 'Directions to the venue';

  @override
  String get visitorReviews => 'Visitor reviews';

  @override
  String get viewAll => 'View all';

  @override
  String get experiencesThatMakeADifference =>
      'Experiences that make a difference';

  @override
  String basedOnReviews(String arg0) {
    return 'Based on $arg0 reviews';
  }

  @override
  String get beTheFirstToShareYourExperience =>
      'Be the first to share your experience';

  @override
  String get viewAllReviews => 'View all reviews';

  @override
  String get writeAReview => 'Write a review';

  @override
  String get whatsapp => 'WhatsApp';

  @override
  String get callTheVenue => 'Call the venue';

  @override
  String get from => 'From';

  @override
  String get chooseYourTime => 'Choose your time';

  @override
  String get yourCurrentLocation => 'Your current location';

  @override
  String get chooseYourCategory => 'Choose your category';

  @override
  String get reloadCategories => 'Reload categories';

  @override
  String get placesWorthTrying => 'Places worth trying';

  @override
  String get browseAllCategories => 'Browse all categories';

  @override
  String get reloadMostVisitedPlaces => 'Reload most-visited places';

  @override
  String get mostVisitedOnMudmar => 'Most visited on Mudmar';

  @override
  String get yourNextPlaceIsCloserThanYou =>
      'Your next place is closer than you think';

  @override
  String get discoverPlacesAroundYouAndChooseNthe =>
      'Discover places around you and choose\nthe right one for your day.';

  @override
  String get openMap => 'Open map';

  @override
  String get discoverPlacesNearYou => 'Discover places near you';

  @override
  String get tapToSetYourCurrentLocation => 'Tap to set your current location';

  @override
  String get reloadNearbyPlaces => 'Reload nearby places';

  @override
  String get tryAnotherArea => 'Try another area?';

  @override
  String get noNearbyOpenNow => 'Nothing open nearby';

  @override
  String noNearbyOpenWithinKm(String radius) {
    return 'No sports venues are open within $radius km right now.';
  }

  @override
  String get showAllHours => 'Show all venues';

  @override
  String get expandNearbyTitle => 'Search farther away?';

  @override
  String noNearbyVenuesWithinKm(String radius) {
    return 'No sports venues within $radius km of your location.';
  }

  @override
  String expandNearbyToKm(String radius) {
    return 'Search within $radius km';
  }

  @override
  String get placesNearYou => 'Places near you';

  @override
  String kilometres(String arg0) {
    return '$arg0 kilometres';
  }

  @override
  String get km4 => '1 km';

  @override
  String get km5 => '30 km';

  @override
  String get applyRadius => 'Apply radius';

  @override
  String get viewWeeklyOpeningHours => 'View weekly opening hours';

  @override
  String todaySHours(String arg0) {
    return 'Today\'s hours · $arg0';
  }

  @override
  String get openingHours => 'Opening hours';

  @override
  String get close => 'Close';

  @override
  String today(String arg0) {
    return 'Today, $arg0';
  }

  @override
  String get today2 => 'Today';

  @override
  String get allTimesAreInRiyadhTime => 'All times are in Riyadh time';

  @override
  String get refreshPlaces => 'Refresh places';

  @override
  String get searchForAPlaceOrSport => 'Search for a place or sport';

  @override
  String get filterSearch => 'Filter search';

  @override
  String formattedValue8(String arg0, String arg1, String arg2) {
    return '$arg0, $arg1, $arg2';
  }

  @override
  String outOfReviews(String arg0, String arg1) {
    return '$arg0 out of 5 · $arg1 reviews';
  }

  @override
  String from2(String arg0) {
    return 'From $arg0';
  }

  @override
  String get addToFavourites2 => 'Add to favourites';

  @override
  String get unableToLoadMoreTryAgain => 'Unable to load more · Try again';

  @override
  String get loadingMorePlaces => 'Loading more places';

  @override
  String get discover => 'Discover';

  @override
  String get compare => 'Compare';

  @override
  String get map => 'Map';

  @override
  String get myBookings => 'My bookings';

  @override
  String get myAccount => 'My account';

  @override
  String get placesNearYou2 => 'Places near you';

  @override
  String get findSportsVenuesAroundYou => 'Find sports venues around you';

  @override
  String get allowLocationAccessWhileSearchingNorChoose =>
      'Allow location access while searching,\nor choose your city and neighbourhood manually.';

  @override
  String get allowLocationAccess => 'Allow location access';

  @override
  String get searchOnTheMap => 'Search on the map';

  @override
  String get searchByCityOrNeighbourhood => 'Search by city or neighbourhood';

  @override
  String get favourites => 'Favourites';

  @override
  String get yourSavedPlaces => 'Your saved places';

  @override
  String get unableToLoadFavouritesTryAgain =>
      'Unable to load favourites · Try again';

  @override
  String get noSavedPlacesYet => 'No saved places yet';

  @override
  String get signInToContinue => 'Sign in to continue.';

  @override
  String get yourAccountSessionHasChangedPleaseTry =>
      'Your account session has changed. Please try again.';

  @override
  String get yourSessionHasExpiredPleaseSignIn =>
      'Your session has expired. Please sign in again.';

  @override
  String get unableToSaveChanges => 'Unable to save changes.';

  @override
  String get unableToConnectPleaseTryAgain =>
      'Unable to connect. Please try again.';

  @override
  String get signInToAccessYourAccount => 'Sign in to access your account';

  @override
  String get everythingForYourSportingJourney =>
      'Everything for your sporting journey';

  @override
  String get edit => 'Edit';

  @override
  String get editProfile => 'Edit profile';

  @override
  String savedPlaces(String arg0, num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$arg0 saved places',
      one: '$arg0 saved place',
    );
    return '$_temp0';
  }

  @override
  String bookings(String arg0, num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$arg0 bookings',
      one: '$arg0 booking',
    );
    return '$_temp0';
  }

  @override
  String get settings => 'Settings';

  @override
  String get notifications => 'Notifications';

  @override
  String get emailAndInApp => 'Email and in-app';

  @override
  String get language => 'Language';

  @override
  String get security => 'Security';

  @override
  String get changePassword => 'Change password';

  @override
  String get signingOut => 'Signing out…';

  @override
  String get signOut => 'Sign out';

  @override
  String get signOutConfirmation => 'Are you sure you want to sign out?';

  @override
  String get signOutOfYourAccountOnThis =>
      'Sign out of your account on this device';

  @override
  String get unableToSignOutPleaseTryAgain2 =>
      'Unable to sign out. Please try again.';

  @override
  String get personalInformation => 'Personal information';

  @override
  String get keepYourDetailsUpToDate => 'Keep your details up to date';

  @override
  String get enterYourFirstName => 'Enter your first name';

  @override
  String get mobileNumber => 'Mobile number';

  @override
  String get enterANumberInTheFormatXxxxxxxx =>
      'Enter a number in the format +9665XXXXXXXX';

  @override
  String get saving => 'Saving…';

  @override
  String get saveChanges => 'Save changes';

  @override
  String get aNewPasswordForYourAccount => 'A new password for your account';

  @override
  String get chooseAStrongPassword => 'Choose a strong password';

  @override
  String get afterChangingYourPasswordSignInAgain =>
      'After changing your password, sign in again with the new password.';

  @override
  String get currentPassword => 'Current password';

  @override
  String get enterYourCurrentPassword => 'Enter your current password';

  @override
  String get newPassword => 'New password';

  @override
  String get useCharactersWithUppercaseAndLowercaseLetters =>
      'Use 8 characters with uppercase and lowercase letters and numbers';

  @override
  String get reEnterTheNewPassword => 'Re-enter the new password';

  @override
  String get passwordChangedPleaseSignInAgain =>
      'Password changed. Please sign in again.';

  @override
  String get savePassword => 'Save password';

  @override
  String get chooseHowYouReceiveUpdates => 'Choose how you receive updates';

  @override
  String get ordersAndMemberships =>
      'Bookings, reminders and offers sent to your saved email';

  @override
  String get inApp => 'In-app';

  @override
  String get updatesAboutYourAccount =>
      'Push alerts for bookings, reminders and offers';

  @override
  String get youReInControl => 'You\'re in control';

  @override
  String get youCanChangeThesePreferencesAtAny =>
      'You can change these preferences at any time.';

  @override
  String get savePreferences => 'Save preferences';

  @override
  String get appLanguage => 'App language';

  @override
  String get chooseYourPreferredLanguage => 'Choose your preferred language';

  @override
  String get currentLanguage => 'Current language';

  @override
  String get saveLanguage => 'Save language';

  @override
  String get changesSaved => 'Changes saved';

  @override
  String get setYourLocationUsingChangeLocationSo =>
      'Set your location using “Change location” so I can search nearby, or enter your city and neighbourhood.';

  @override
  String get unableToLoadPlaces2 => 'Unable to load places';

  @override
  String get unableToFindYourLocationEnterA =>
      'Unable to find your location. Enter a city or neighbourhood.';

  @override
  String get changeTheLocationToMyCurrentLocation =>
      'Change the location to my current location and clear the previous neighbourhood';

  @override
  String changeTheSearchLocationTo(String arg0) {
    return 'Change the search location to $arg0';
  }

  @override
  String get chooseADateAndTimePriceAnd =>
      'Choose a date and time. Price and availability depend on your selected time.';

  @override
  String requestedTimeRiyadhTime(String arg0) {
    return 'Requested time: $arg0 · Riyadh time';
  }

  @override
  String get mudmarAssistant => 'Mudmar assistant';

  @override
  String get tellMeWhatMattersToYouAnd =>
      'Tell me what matters to you and I\'ll search for you.';

  @override
  String get newConversation => 'New conversation';

  @override
  String get letSFindYourIdealPlace => 'Let\'s find your ideal place';

  @override
  String get hiTellMeAboutThePlaceYou =>
      'Hi! Tell me about the place you have in mind. Start with your budget, location, or must-have facilities, and I\'ll ask about anything else I need.';

  @override
  String get youCouldStartWith => 'You could start with';

  @override
  String get aGymInAlYasminForAround =>
      'A gym in Al Yasmin for around SAR 300 per month';

  @override
  String get aPoolAndSaunaAreMyTop => 'A pool and sauna are my top priorities';

  @override
  String get iDLikeToBookACourt =>
      'I\'d like to book a court for a specific date and time';

  @override
  String get orDescribeWhatYouReLookingFor =>
      'Or describe what you\'re looking for, and we\'ll take it from there.';

  @override
  String get searchingAndCheckingOptions => 'Searching and checking options…';

  @override
  String unableToSendRequest(String arg0) {
    return 'Unable to send request: $arg0';
  }

  @override
  String get directSearch => 'Direct search';

  @override
  String get noMatchesForYourCurrentRequirementsTry =>
      'No matches for your current requirements. Try adjusting your budget, location, or facilities.';

  @override
  String get allPlaces => 'All places';

  @override
  String get clearAllFiltersAndShowEveryPlace =>
      'Clear all filters and show every place without a distance limit';

  @override
  String get resultsMatchYourPreferencesFinalAvailabilityAnd =>
      'Results match your preferences · Final availability and prices are shown when booking';

  @override
  String get viewPackages => 'View packages';

  @override
  String get chooseDateAndTime2 => 'Choose date and time';

  @override
  String get reloadPlaces => 'Reload places';

  @override
  String get scrollToSeeMore => 'Scroll to see more';

  @override
  String get compareThemForMe => 'Compare them for me';

  @override
  String get aLittleCheaper => 'A little cheaper';

  @override
  String get iDLikeCheaperOptionsWhileKeeping =>
      'I\'d like cheaper options while keeping the facilities I requested';

  @override
  String get changeLocation2 => 'Change location';

  @override
  String get describeWhatYouHaveInMind => 'Describe what you have in mind…';

  @override
  String get sendMessage => 'Send message';

  @override
  String get whereDoYouPreferToTrain => 'Where do you prefer to train?';

  @override
  String get searchForACityOrNeighbourhood =>
      'Search for a city or neighbourhood';

  @override
  String get searchThisLocation => 'Search this location';

  @override
  String get useMyCurrentLocation => 'Use my current location';

  @override
  String get sportsVenuesNearYouWithinYourChosen =>
      'Sports venues near you, within your chosen radius';

  @override
  String get imageUnavailable => 'Image unavailable';

  @override
  String helloIDLikeToFollowUp(String arg0) {
    return 'Hello, I\'d like to follow up on membership request $arg0';
  }

  @override
  String get whatsappIsUnavailableForThisVenue =>
      'WhatsApp is unavailable for this venue';

  @override
  String get contactTheVenueOnWhatsapp => 'Contact the venue on WhatsApp';

  @override
  String get yourFitnessJourneyDeservesTheRightStart =>
      'Your fitness journey deserves the right start';

  @override
  String get yourFitnessJourneyInOnePlace =>
      'Your fitness journey, in one place';

  @override
  String get active => 'Active';

  @override
  String get awaitingConfirmation => 'Awaiting confirmation';

  @override
  String get expired => 'Expired';

  @override
  String tryAgain2(String arg0) {
    return '$arg0 · Try again';
  }

  @override
  String get yourFirstMembershipAwaits => 'Your first membership awaits';

  @override
  String get chooseTheRightPlaceAndPackageNyour =>
      'Choose the right place and package.\nYour membership details will appear here.';

  @override
  String get discoverPlaces => 'Discover places';

  @override
  String get noMembershipsWithThisStatus => 'No memberships with this status';

  @override
  String get chooseAnotherStatusToViewYourRequests =>
      'Choose another status to view your requests.';

  @override
  String get loadMore => 'Load more';

  @override
  String timedBooking(String arg0) {
    return '$arg0 · Timed booking';
  }

  @override
  String get viewBookingDetails => 'View booking details';

  @override
  String get viewEntryPass => 'View entry pass';

  @override
  String get browsePackages => 'Browse packages';

  @override
  String get trackRequest => 'Track request';

  @override
  String get entryPass => 'Entry pass';

  @override
  String get requestDetails => 'Request details';

  @override
  String get yourRequestHasBeenSent => 'Your request has been sent';

  @override
  String get yourFirstStepHasReachedTheClub =>
      'Your first step has reached the club';

  @override
  String get awaitingVenueConfirmation => 'Awaiting venue confirmation';

  @override
  String get yourRequestHasBeenSentYourMembership =>
      'Your request has been sent. Your membership isn\'t active yet.';

  @override
  String get requestNumber => 'Request number';

  @override
  String confirmationMethod(String arg0) {
    return 'Confirmation method: $arg0';
  }

  @override
  String get completeConfirmationWithTheVenueThenTrack =>
      'Complete confirmation with the venue, then track the request in My bookings.';

  @override
  String get waitForVenueConfirmationBeforeVisitingAnd =>
      'Wait for venue confirmation before visiting, and pay on arrival.';

  @override
  String get trackRequestStatus => 'Track request status';

  @override
  String get membershipStartsAfterVenueConfirmation =>
      'Membership starts after venue confirmation';

  @override
  String get bookingDetails => 'Booking details';

  @override
  String get membershipDetails => 'Membership details';

  @override
  String get allYourBookingDetailsInOnePlace =>
      'All your booking details in one place';

  @override
  String get previousMembership => 'Previous membership';

  @override
  String get trackTheNextStepForYourMembership =>
      'Track the next step for your membership';

  @override
  String booking(String arg0) {
    return 'Booking $arg0';
  }

  @override
  String request(String arg0) {
    return 'Request $arg0';
  }

  @override
  String get yourMembershipIsActive => 'Your membership is active';

  @override
  String get yourMembershipHasExpired => 'Your membership has expired';

  @override
  String get theRequestWasnTActivated => 'The request wasn\'t activated';

  @override
  String get yourRequestHasBeenSentMembershipStarts =>
      'Your request has been sent. Membership starts after confirmation.';

  @override
  String get yourMembershipHasExpiredAndTheEntry =>
      'Your membership has expired and the entry code is no longer valid.';

  @override
  String get checkWithTheVenueBeforeSubmittingA =>
      'Check with the venue before submitting a new request.';

  @override
  String get yourBookingIsConfirmed => 'Your booking is confirmed';

  @override
  String bookingStatus(String arg0) {
    return 'Booking status: $arg0';
  }

  @override
  String get payOnArrivalAtTheVenueKeep =>
      'Pay on arrival at the venue. Keep your booking number for reference.';

  @override
  String get checkYourBookingStatusBeforeVisitingThe =>
      'Check your booking status before visiting the venue.';

  @override
  String get requestSent => 'Request sent';

  @override
  String get theVenueMayContactYouToComplete =>
      'The venue may contact you to complete the details';

  @override
  String get membershipActivation => 'Membership activation';

  @override
  String get datesAndEntryCodeAppearAfterActivation =>
      'Dates and entry code appear after activation';

  @override
  String get beforeVisitingTheClub => 'Before visiting the club';

  @override
  String get waitForConfirmationEntryCodesAreUnavailable =>
      'Wait for confirmation. Entry codes are unavailable for pending requests.';

  @override
  String get readyToGetBackToTraining => 'Ready to get back to training?';

  @override
  String get checkCurrentPricesAndPackagesBeforeRequesting =>
      'Check current prices and packages before requesting a new membership.';

  @override
  String get whatSNext => 'What\'s next?';

  @override
  String get contactTheVenueToUnderstandWhyYour =>
      'Contact the venue to understand why your request wasn\'t accepted, or browse another package.';

  @override
  String get browseCurrentPackages => 'Browse current packages';

  @override
  String get chooseAnotherPackage => 'Choose another package';

  @override
  String get viewVenueDetails => 'View venue details';

  @override
  String get membershipInactive => 'Membership inactive';

  @override
  String get entryCodeUnavailable => 'Entry code unavailable';

  @override
  String get makeSureYourMembershipIsActiveAnd =>
      'Make sure your membership is active and valid before visiting.';

  @override
  String get refreshStatus => 'Refresh status';

  @override
  String get showYourCodeWhenYouArriveAt =>
      'Show your code when you arrive at the club';

  @override
  String validUntil(String arg0) {
    return 'Valid until $arg0';
  }

  @override
  String get unableToDisplayEntryCode => 'Unable to display entry code';

  @override
  String get ticketCopied => 'Copied';

  @override
  String get enlargeEntryCode => 'Enlarge entry code';

  @override
  String get entryCode => 'Entry code';

  @override
  String get showThisCodeAtReception => 'Show this code at reception';

  @override
  String get startDate => 'Start date';

  @override
  String get endDate => 'End date';

  @override
  String get thePriceHasChangedGoBackAnd =>
      'The price has changed. Go back and select a time again before confirming.';

  @override
  String get confirmBooking => 'Confirm booking';

  @override
  String get checkTheVenueDateAndTimeBefore =>
      'Check the venue, date, and time before confirming';

  @override
  String get total => 'Total';

  @override
  String get confirming => 'Confirming…';

  @override
  String get bookingTime => 'Booking time';

  @override
  String durationMinutes(String arg0) {
    return 'Duration: $arg0 minutes';
  }

  @override
  String get payOnArrival => 'Pay on arrival';

  @override
  String get yourBookingIsConfirmedAfterAvailabilityIs =>
      'Your booking is confirmed after availability is checked. Payment is due on arrival at the venue.';

  @override
  String get notesOptional => 'Notes · Optional';

  @override
  String get addAnyDetailsYouDLikeTo => 'Add any details you\'d like to share';

  @override
  String get goBackAndChooseAnotherTime => 'Go back and choose another time';

  @override
  String get confirmMembership => 'Confirm membership';

  @override
  String get reviewThePackageAndHowToConfirm =>
      'Review the package and how to confirm your request';

  @override
  String get sending => 'Sending…';

  @override
  String get sendRequest => 'Send request';

  @override
  String membershipDuration2(String arg0) {
    return 'Membership duration: $arg0';
  }

  @override
  String get confirmationMethod2 => 'Confirmation method';

  @override
  String get viaWhatsapp => 'Via WhatsApp';

  @override
  String get contactTheVenueToCompleteConfirmation =>
      'Contact the venue to complete confirmation';

  @override
  String get payAtTheVenueAfterYourRequest =>
      'Pay at the venue after your request is confirmed';

  @override
  String get yourRequestNeedsVenueConfirmation =>
      'Your request needs venue confirmation';

  @override
  String get submittingARequestDoesnTActivateMembership =>
      'Submitting a request doesn\'t activate membership or confirm payment. Membership begins after activation.';

  @override
  String nyouCanSafelySubmitTheSameRequest(String arg0) {
    return '$arg0\nYou can safely submit the same request again.';
  }

  @override
  String get venue => 'Venue';

  @override
  String get confirmed => 'Confirmed';

  @override
  String get completed => 'Completed';

  @override
  String get inactive => 'Inactive';

  @override
  String get membershipBadge => 'Membership';

  @override
  String get timedBooking2 => 'Timed booking';

  @override
  String get durationUnavailable => 'Duration unavailable';

  @override
  String get requestSentMembershipHasnTStartedYet =>
      'Request sent · Membership hasn\'t started yet';

  @override
  String get unavailable => 'Unavailable';

  @override
  String get oneDay => 'One day';

  @override
  String get oneWeek => 'One week';

  @override
  String get oneMonth => 'One month';

  @override
  String get oneYear => 'One year';

  @override
  String savesYouSar(String arg0, String arg1, String arg2) {
    return '$arg0 saves you SAR $arg1$arg2';
  }

  @override
  String get compareTheDetailsAndChooseWhatMatters =>
      'Compare the details and choose what matters to you';

  @override
  String get chooseTwoClubsToCompare => 'Choose two clubs to compare';

  @override
  String get compareYourNextPlace => 'Compare your next place';

  @override
  String get addAClubOrQuicklyReplaceYour =>
      'Add a club or quickly replace your choice';

  @override
  String get allTheDetailsThatMatterSideBy =>
      'All the details that matter, side by side.';

  @override
  String get aClearerChoiceWithTwoClubs => 'A clearer choice with two clubs';

  @override
  String get compareBeforeYouChoose => 'Compare before you choose';

  @override
  String get pricesFacilitiesAndRatingsSideBySide =>
      'Prices, facilities, and ratings side by side.\nAdd two clubs to start comparing.';

  @override
  String get chooseTheFirstPlace => 'Choose the first place';

  @override
  String get addTheFirstPlace => 'Add the first place';

  @override
  String get changeYourChoice => 'Change your choice';

  @override
  String get addTheSecondPlace => 'Add the second place';

  @override
  String get chooseThePlaceYouDLikeTo =>
      'Choose the place you\'d like to compare below.';

  @override
  String get yourChoiceIsSavedChooseTheOther =>
      'Your choice is saved. Choose the other place below.';

  @override
  String change2(String arg0) {
    return 'Change $arg0';
  }

  @override
  String get searchByVenueOrNeighbourhood => 'Search by venue or neighbourhood';

  @override
  String get clear => 'Clear';

  @override
  String get suggestedAlternatives => 'Suggested alternatives';

  @override
  String get unableToLoadPlaces3 => 'Unable to load places.';

  @override
  String get noMatchingPlacesTryAnotherSearch =>
      'No matching places. Try another search.';

  @override
  String get choosingAPlaceOpensTheComparison =>
      'Choosing a place opens the comparison.';

  @override
  String replace(String arg0) {
    return 'Replace $arg0';
  }

  @override
  String get yourChoiceInTheOtherSlotWill =>
      'Your choice in the other slot will be kept.';

  @override
  String currentPlace(String arg0) {
    return 'Current place · $arg0';
  }

  @override
  String get unableToLoadComparisonDetails =>
      'Unable to load comparison details.';

  @override
  String get packagePrice => 'Package price';

  @override
  String get noReviews => 'No reviews';

  @override
  String outOf(String arg0) {
    return '$arg0 out of 5';
  }

  @override
  String get numberOfBranches => 'Number of branches';

  @override
  String branches3(String arg0, num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$arg0 branches',
      one: '$arg0 branch',
    );
    return '$_temp0';
  }

  @override
  String get available => 'Available';

  @override
  String get unavailable2 => 'Unavailable';

  @override
  String get pool2 => 'Pool';

  @override
  String get sauna2 => 'Sauna';

  @override
  String get personalTrainer => 'Personal trainer';

  @override
  String get twoClubsTheRightChoiceForYou =>
      'Two clubs, the right choice for you';

  @override
  String get changePlaces => 'Change places';

  @override
  String isRatedHigherCompareFacilitiesAndChoose(String arg0) {
    return '$arg0 is rated higher. Compare facilities and choose what matters to you.';
  }

  @override
  String get comparePricesFacilitiesAndRatingsToFind =>
      'Compare prices, facilities, and ratings to find your best fit.';

  @override
  String get detailedComparison => 'Detailed comparison';

  @override
  String view(String arg0) {
    return 'View $arg0';
  }

  @override
  String get greenHighlightsTheAdvantageForEachCriterion =>
      'Green highlights the advantage for each criterion. Prices reflect the packages available at each sports venue.';

  @override
  String get venueReviews => 'Venue reviews';

  @override
  String get everyExperienceMakesADifference =>
      'Every experience makes a difference';

  @override
  String get writeTheFirstReview => 'Write the first review';

  @override
  String get membersExperiences => 'Members\' experiences';

  @override
  String get unableToLoadReviews => 'Unable to load reviews';

  @override
  String get outOf2 => 'out of 5';

  @override
  String reviews(String arg0, num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$arg0 reviews',
      one: '$arg0 review',
    );
    return '$_temp0';
  }

  @override
  String get report => 'Report';

  @override
  String get venueResponse => 'Venue response';

  @override
  String get solo => 'Solo';

  @override
  String get group => 'Group';

  @override
  String get family2 => 'Family';

  @override
  String get overallExperience => 'Overall experience';

  @override
  String get staff => 'Staff';

  @override
  String get cleanliness => 'Cleanliness';

  @override
  String get facilities => 'Facilities';

  @override
  String get valueForMoney => 'Value for money';

  @override
  String get chooseARatingForEveryCategory =>
      'Choose a rating for every category.';

  @override
  String get chooseYourVisitDate => 'Choose your visit date.';

  @override
  String get weVeReceivedYourReview => 'We\'ve received your review';

  @override
  String get thanksForSharingYourExperience =>
      'Thanks for sharing your experience';

  @override
  String get backToReviews => 'Back to reviews';

  @override
  String get shareYourExperience => 'Share your experience';

  @override
  String get yourOpinionHelpsOthersChoose => 'Your opinion helps others choose';

  @override
  String get noCompletedBookingsAvailableToReviewYou =>
      'No completed bookings available to review. You can add one review per booking.';

  @override
  String get chooseTheBookingYouDLikeTo =>
      'Choose the booking you\'d like to review';

  @override
  String booking2(String arg0, String arg1) {
    return 'Booking #$arg0 · $arg1';
  }

  @override
  String reviewBooking(String arg0) {
    return 'Review booking #$arg0';
  }

  @override
  String get reviewTitle => 'Review title';

  @override
  String get anExperienceWorthRepeating => 'An experience worth repeating';

  @override
  String get addATitleForYourReview => 'Add a title for your review';

  @override
  String get yourExperience => 'Your experience';

  @override
  String get whatDidYouLikeWhatCouldBe =>
      'What did you like? What could be better?';

  @override
  String get describeYourExperience => 'Describe your experience';

  @override
  String get visitDate => 'Visit date';

  @override
  String get chooseDate => 'Choose date';

  @override
  String get visitType => 'Visit type';

  @override
  String get submitReview => 'Submit review';

  @override
  String outOf3(String arg0, String arg1) {
    return '$arg0: $arg1 out of 5';
  }

  @override
  String get yourExperienceHelpsOthers => 'Your experience helps others';

  @override
  String get thankYouForYourTimeNyourReview =>
      'Thank you for your time.\nYour review is pending moderation and will appear once approved.';

  @override
  String get noReviewsForThisVenueYetNyour =>
      'No reviews for this venue yet.\nYour opinion helps others choose with confidence.';

  @override
  String get reportSentThankYou => 'Report sent. Thank you.';

  @override
  String get reportAReview => 'Report a review';

  @override
  String get inappropriateContent => 'Inappropriate content';

  @override
  String get offensiveLanguageOrContentThatDoesnT =>
      'Offensive language or content that doesn\'t suit the community';

  @override
  String get misleadingInformation => 'Misleading information';

  @override
  String get incorrectInformationOrAnExperienceThatIsn =>
      'Incorrect information or an experience that isn\'t genuine';

  @override
  String get advertisingOrRepeatedContent => 'Advertising or repeated content';

  @override
  String get promotionalContentOrContentUnrelatedToThe =>
      'Promotional content or content unrelated to the venue';

  @override
  String get additionalDetailsOptional => 'Additional details · Optional';

  @override
  String get tellUsMore => 'Tell us more';

  @override
  String get yourReportIsConfidentialYourIdentityWon =>
      'Your report is confidential. Your identity won\'t be shared with the reviewer.';

  @override
  String get submitReport => 'Submit report';

  @override
  String get signInToContinue2 => 'Sign in to continue.';

  @override
  String get youVeAlreadyReviewedThisBooking =>
      'You\'ve already reviewed this booking.';

  @override
  String get yourSessionHasExpiredPleaseSignIn2 =>
      'Your session has expired. Please sign in again.';

  @override
  String get unableToCompleteTheRequestPleaseTry =>
      'Unable to complete the request. Please try again.';

  @override
  String get newLabel => 'New';

  @override
  String get continueLabel => 'Continue';

  @override
  String photoPosition(String arg0, String arg1, String arg2) {
    return '$arg0 of $arg1$arg2';
  }

  @override
  String get verifiedSuffix => ' · Verified';

  @override
  String get firstPlace => 'first';

  @override
  String get secondPlace => 'second';

  @override
  String get packagesAndTimedBooking => 'Packages and timed booking';

  @override
  String get packages => 'Packages';

  @override
  String get sortedByDistanceSuffix => ' · Sorted by distance';

  @override
  String visitTypeSuffix(String type) {
    return ' · $type visit';
  }

  @override
  String get monthlySuffix => ' per month';

  @override
  String get aiBannerTitle => 'Up for a game?';

  @override
  String get aiBannerLabel => 'Mudmar AI';

  @override
  String get aiBannerHint => 'Ask about any venue…';

  @override
  String get aiBannerPadel => 'Find a padel court nearby';

  @override
  String get aiBannerGym => 'What’s the best gym in Riyadh?';

  @override
  String get aiBannerActivity => 'Suggest a new activity';

  @override
  String get arabicLanguageName => 'Arabic';

  @override
  String get englishLanguageName => 'English';

  @override
  String gymInNeighborhoodForAround(String neighborhood) {
    return 'A gym in $neighborhood for around SAR 300';
  }

  @override
  String get gymNearbyForAround => 'A gym near me for around SAR 300';

  @override
  String get morningBookingPeriod => 'Morning';

  @override
  String get afternoonBookingPeriod => 'Afternoon';

  @override
  String get eveningBookingPeriod => 'Evening';

  @override
  String get fullName => 'Name';

  @override
  String get checkYourPhone => 'Verify your mobile number';

  @override
  String get verifyPhone => 'Verify and sign in';

  @override
  String get editMobileNumber => 'Edit mobile number';

  @override
  String get enterAValidMobileNumber =>
      'Enter a valid mobile number (05xxxxxxxx or 5xxxxxxxx)';

  @override
  String get addToAppleWallet => 'Add to Apple Wallet';

  @override
  String get addToGoogleWallet => 'Add to Google Wallet';

  @override
  String get walletAdding => 'Adding to wallet…';

  @override
  String get walletAddFailed => 'Unable to add to wallet. Please try again.';

  @override
  String get walletRetry => 'Check wallet availability again';

  @override
  String get membershipValidity => 'Membership validity';

  @override
  String get bookingDate => 'Booking date';

  @override
  String get validityDuration => 'Validity period';

  @override
  String get sessionsRemaining => 'Sessions remaining';

  @override
  String get paymentDetails => 'Payment details';

  @override
  String get bookingNotes => 'Booking notes';

  @override
  String get bookingReference => 'Booking reference';

  @override
  String get bookingCancelled => 'Cancelled';

  @override
  String get bookingPaymentUnpaid => 'Unpaid';

  @override
  String get bookingPaymentProcessing => 'Payment processing';

  @override
  String get bookingPaymentPaid => 'Paid';

  @override
  String get bookingPaymentPartial => 'Partially paid';

  @override
  String get bookingPaymentRefunded => 'Refunded';

  @override
  String get bookingPaymentPartiallyRefunded => 'Partially refunded';

  @override
  String get bookingPaymentReview => 'Payment needs review';

  @override
  String get accessPaymentRequired =>
      'Payment must be collected before entry. This QR identifies your booking.';

  @override
  String get accessUpcoming =>
      'Your booking is confirmed. Entry opens at the start time.';

  @override
  String get accessUsed => 'Entry has already been recorded for this visit.';

  @override
  String get accessExhausted => 'All sessions have been used.';

  @override
  String get accessRevoked => 'Entry is unavailable. Contact the venue.';

  @override
  String get bookingPendingDeadline => 'Confirmation deadline';

  @override
  String get cancelBookingAction => 'Cancel booking';

  @override
  String get cancelBookingQuestion => 'Cancel this booking?';
}
