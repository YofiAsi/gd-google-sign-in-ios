//
//  GoogleSignInClient.swift
//  GodotGoogleSignInIOS
//
//  Native Google Sign-In for Godot 4 iOS builds, wrapping the GoogleSignIn iOS
//  SDK (GIDSignIn). Modeled on the ASAuthorizationController wrapper in
//  YofiAsi/gd-apple, and shaped after the Android GodotGoogleSignIn plugin's
//  GDScript contract: configure once, call sign_in, listen for result signals.
//

import Foundation
import SwiftGodot

#if os(iOS)
import GoogleSignIn
import UIKit
#endif

@Godot
class GoogleSignInClient: RefCounted, @unchecked Sendable {
    /// Emitted when sign-in succeeds: (id_token, email, display_name).
    /// `id_token` is the Google ID token (JWT); if a nonce was passed to
    /// `sign_in`, its value appears verbatim in the token's `nonce` claim.
    @Signal var sign_in_success: SignalWithArguments<String, String, String>

    /// Emitted when the user dismissed the Google sign-in sheet themselves
    /// (GIDSignInError.canceled, code -5 in domain com.google.GIDSignIn).
    /// Not an error — callers should quietly return to their idle state.
    @Signal var sign_in_cancelled: SimpleSignal

    /// Emitted on any other failure, with the SDK's localized description.
    @Signal var sign_in_failed: SignalWithArguments<String>

    /// Configures the shared GIDSignIn instance. Call once before sign_in.
    /// - ios_client_id: the iOS OAuth client ID from Google Cloud Console
    ///   ("*.apps.googleusercontent.com").
    /// - server_client_id: optional (pass "" to omit). When set — e.g. to the web
    ///   client ID a backend like Supabase already trusts — it is forwarded as
    ///   GIDConfiguration.serverClientID so the backend-facing token audience
    ///   matches that client.
    @Callable
    func configure(ios_client_id: String, server_client_id: String) {
        #if os(iOS)
        if server_client_id.isEmpty {
            GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: ios_client_id)
        } else {
            GIDSignIn.sharedInstance.configuration = GIDConfiguration(
                clientID: ios_client_id, serverClientID: server_client_id)
        }
        #endif
    }

    /// Shows the native Google sign-in sheet. Result arrives via the signals.
    /// - hashed_nonce: pass "" for no nonce, otherwise the SHA-256 hex digest of
    ///   your raw nonce. Google writes this value verbatim into the ID token's
    ///   `nonce` claim; send the RAW nonce to your backend (e.g. Supabase), which
    ///   verifies by hashing it and comparing to the claim — the same pattern
    ///   Sign in with Apple uses.
    @Callable
    func sign_in(hashed_nonce: String) {
        #if os(iOS)
        MainActor.assumeIsolated {
            guard let presenter = Self.rootViewController() else {
                sign_in_failed.emit("No root view controller to present Google sign-in from.")
                return
            }
            GIDSignIn.sharedInstance.signIn(
                withPresenting: presenter,
                hint: nil,
                additionalScopes: nil,
                nonce: hashed_nonce.isEmpty ? nil : hashed_nonce
            ) { [weak self] result, error in
                guard let self else { return }
                if let error {
                    let nsError = error as NSError
                    // User closed the sheet: canceled == -5. Detected natively here so
                    // GDScript never has to string-match localized error messages.
                    if nsError.domain == kGIDSignInErrorDomain,
                       nsError.code == GIDSignInError.canceled.rawValue {
                        self.sign_in_cancelled.emit()
                    } else {
                        self.sign_in_failed.emit(error.localizedDescription)
                    }
                    return
                }
                guard let user = result?.user,
                      let idToken = user.idToken?.tokenString,
                      !idToken.isEmpty else {
                    self.sign_in_failed.emit("Google sign-in returned no ID token.")
                    return
                }
                self.sign_in_success.emit(
                    idToken,
                    user.profile?.email ?? "",
                    user.profile?.name ?? "")
            }
        }
        #else
        sign_in_failed.emit("Google sign-in is only available on iOS device builds.")
        #endif
    }

    /// Clears the SDK's cached session so the next sign_in shows the picker again.
    @Callable
    func sign_out() {
        #if os(iOS)
        GIDSignIn.sharedInstance.signOut()
        #endif
    }

    #if os(iOS)
    /// Godot's iOS shell is a single-window UIKit app; its root view controller is
    /// the presenter for the sign-in sheet. Key-window lookup first, then any
    /// window as a fallback (Godot's window may not report key during startup).
    @MainActor
    private static func rootViewController() -> UIViewController? {
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows where window.isKeyWindow {
                return window.rootViewController
            }
        }
        return (UIApplication.shared.connectedScenes.first as? UIWindowScene)?
            .windows.first?.rootViewController
    }
    #endif
}
