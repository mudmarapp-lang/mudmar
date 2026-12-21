import Flutter
import GoogleMaps
import GooglePlaces
import PassKit
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, PKAddPassesViewControllerDelegate {
  private var walletResult: FlutterResult?
  private var pendingPass: PKPass?
  private var placesConfigured = false
  private var placesSession: GMSAutocompleteSessionToken?
  private var mapsConfigured = false

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let key = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String,
       !key.isEmpty, !key.hasPrefix("$(") {
      mapsConfigured = GMSServices.provideAPIKey(key)
      placesConfigured = GMSPlacesClient.provideAPIKey(key)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let maps = engineBridge.pluginRegistry.registrar(forPlugin: "MudmarMaps") {
      let channel = FlutterMethodChannel(name: "sa.mudmar/maps_config", binaryMessenger: maps.messenger())
      channel.setMethodCallHandler { [mapsConfigured] call, result in
        guard call.method == "isConfigured" else {
          result(FlutterMethodNotImplemented)
          return
        }
        result(mapsConfigured)
      }
    }
    if let places = engineBridge.pluginRegistry.registrar(forPlugin: "MudmarPlaces") {
      let channel = FlutterMethodChannel(name: "sa.mudmar/places", binaryMessenger: places.messenger())
      channel.setMethodCallHandler { [weak self] call, result in
        self?.handlePlaces(call, result: result)
      }
    }
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "MudmarWallet") else { return }
    registrar.register(WalletButtonFactory(), withId: "com.mudmar/wallet-button")
    let channel = FlutterMethodChannel(name: "com.mudmar/wallet", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { [weak self] call, result in
      if call.method == "isAvailable" {
        result(PKAddPassesViewController.canAddPasses())
        return
      }
      guard call.method == "addPass" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.addPass(call.arguments, result: result)
    }
  }

  private func addPass(_ arguments: Any?, result: @escaping FlutterResult) {
    guard walletResult == nil else {
      result(FlutterError(code: "busy", message: "A pass is already being added.", details: nil))
      return
    }
    guard PKAddPassesViewController.canAddPasses(),
          let args = arguments as? [String: Any],
          let value = args["url"] as? String,
          let url = URL(string: value), url.scheme == "https" else {
      result(FlutterError(code: "unavailable", message: "Wallet unavailable.", details: nil))
      return
    }
    walletResult = result
    let configuration = URLSessionConfiguration.ephemeral
    configuration.timeoutIntervalForRequest = 25
    let session = URLSession(configuration: configuration)
    session.dataTask(with: url) { [weak self] data, response, error in
      session.finishTasksAndInvalidate()
      DispatchQueue.main.async {
        guard let self = self else { return }
        guard error == nil, let http = response as? HTTPURLResponse,
              http.statusCode == 200, http.url?.scheme == "https", http.url?.host == url.host,
              let data = data, !data.isEmpty, data.count <= 5 * 1024 * 1024 else {
          self.finishWallet(error: "wallet_download")
          return
        }
        let pass: PKPass
        do {
          pass = try PKPass(data: data)
        } catch {
          self.finishWallet(error: "wallet_pass_\((error as NSError).code)")
          return
        }
        guard let controller = PKAddPassesViewController(pass: pass) else {
          self.finishWallet(error: "wallet_preview")
          return
        }
        // FlutterSceneDelegate owns the window when the app uses UIScene.
        guard let scene = UIApplication.shared.connectedScenes
          .compactMap({ $0 as? UIWindowScene })
          .first(where: { $0.activationState == .foregroundActive }),
          var presenter = scene.keyWindow?.rootViewController else {
          self.finishWallet(error: "wallet_window")
          return
        }
        while let presented = presenter.presentedViewController { presenter = presented }
        self.pendingPass = pass
        controller.delegate = self
        presenter.present(controller, animated: true)
      }
    }.resume()
  }

  func addPassesViewControllerDidFinish(_ controller: PKAddPassesViewController) {
    controller.dismiss(animated: true)
    let added = pendingPass.map { PKPassLibrary().containsPass($0) } ?? false
    walletResult?(added)
    walletResult = nil
    pendingPass = nil
  }

  private func finishWallet(error: String) {
    NSLog("Mudmar Wallet: %@", error)
    walletResult?(FlutterError(code: error, message: "Unable to add pass.", details: nil))
    walletResult = nil
    pendingPass = nil
  }
}

private class WalletButtonFactory: NSObject, FlutterPlatformViewFactory {
  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    return WalletButtonView(frame: frame)
  }
}

private class WalletButtonView: NSObject, FlutterPlatformView {
  private let button: PKAddPassButton

  init(frame: CGRect) {
    button = PKAddPassButton(addPassButtonStyle: .black)
    super.init()
    button.frame = frame
    button.isUserInteractionEnabled = false
    button.accessibilityElementsHidden = true
  }

  func view() -> UIView { button }
}

private extension AppDelegate {
  func handlePlaces(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    if call.method == "endSession" {
      placesSession = nil
      result(nil)
      return
    }
    guard placesConfigured else {
      result(FlutterError(code: "places_unavailable", message: "Places unavailable", details: nil))
      return
    }
    let args = call.arguments as? [String: String]
    switch call.method {
    case "search":
      guard let query = args?["query"], query.count >= 2 else {
        result([])
        return
      }
      let request = GMSAutocompleteRequest(query: query)
      let filter = GMSAutocompleteFilter()
      filter.countries = ["SA"]
      request.filter = filter
      if placesSession == nil { placesSession = GMSAutocompleteSessionToken() }
      request.sessionToken = placesSession
      GMSPlacesClient.shared().fetchAutocompleteSuggestions(from: request) { suggestions, error in
        if let error {
          result(FlutterError(code: "places_search_failed", message: error.localizedDescription, details: nil))
          return
        }
        result((suggestions ?? []).compactMap { $0.placeSuggestion }.map {
          ["id": $0.placeID, "title": $0.attributedPrimaryText.string,
           "subtitle": $0.attributedSecondaryText?.string ?? ""]
        })
      }
    case "resolve":
      guard let id = args?["id"], !id.isEmpty else {
        result(FlutterError(code: "invalid_place", message: "Missing place ID", details: nil))
        return
      }
      let request = GMSFetchPlaceRequest(
        placeID: id,
        placeProperties: [GMSPlaceProperty.coordinate.rawValue, GMSPlaceProperty.addressComponents.rawValue],
        sessionToken: placesSession)
      placesSession = nil
      GMSPlacesClient.shared().fetchPlace(with: request) { place, error in
        guard let place, CLLocationCoordinate2DIsValid(place.coordinate) else {
          result(FlutterError(code: "places_resolve_failed", message: error?.localizedDescription, details: nil))
          return
        }
        func component(_ type: String) -> GMSAddressComponent? {
          place.addressComponents?.first { $0.types.contains(type) }
        }
        guard component("country")?.shortName == "SA" else {
          result(FlutterError(code: "outside_saudi_arabia", message: "Choose a place in Saudi Arabia", details: nil))
          return
        }
        result(["latitude": place.coordinate.latitude, "longitude": place.coordinate.longitude,
                "countryCode": "SA",
                "city": component("locality")?.name ?? component("administrative_area_level_2")?.name ?? "",
                "neighborhood": component("sublocality_level_1")?.name ?? component("sublocality")?.name ?? ""])
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
