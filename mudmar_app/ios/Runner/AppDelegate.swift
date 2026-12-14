import Flutter
import PassKit
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, PKAddPassesViewControllerDelegate {
  private var walletResult: FlutterResult?
  private var pendingPass: PKPass?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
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
              let data = data, data.count <= 5 * 1024 * 1024,
              let pass = try? PKPass(data: data),
              let controller = PKAddPassesViewController(pass: pass),
              var presenter = self.window?.rootViewController else {
          self.finishWallet(error: "Unable to load pass.")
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
    walletResult?(FlutterError(code: "wallet_error", message: error, details: nil))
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
