# gd-google-sign-in-ios

Native **Google Sign-In for Godot 4 iOS builds** — a [SwiftGodot](https://github.com/migueldeicaza/SwiftGodot)-based
GDExtension wrapping the official [GoogleSignIn iOS SDK](https://github.com/google/GoogleSignIn-iOS)
(`GIDSignIn`). No web OAuth redirect dance: the user gets the real native account sheet,
and your game gets back a Google **ID token** (plus nonce support) ready for a backend
exchange such as Supabase's `grant_type=id_token`.

Modeled on the structure of [YofiAsi/gd-apple](https://github.com/YofiAsi/gd-apple)
(Sign in with Apple) and the branch layout of
[YofiAsi/gd-google-sign-in](https://github.com/YofiAsi/gd-google-sign-in) (Android):

- `main` — full development environment (Swift package, stub source, CI).
- `plugin` — auto-published by CI, contains only the ready-to-consume addon folder.
  Consume it as a git submodule at `addons/GodotGoogleSignInIOS`.

## GDScript API

The extension registers one class, `GoogleSignInClient`:

```gdscript
if OS.get_name() == "iOS" and ClassDB.class_exists("GoogleSignInClient"):
    var client = ClassDB.instantiate("GoogleSignInClient")
    client.connect("sign_in_success", _on_success)      # (id_token, email, display_name)
    client.connect("sign_in_cancelled", _on_cancelled)  # user closed the sheet (GIDSignInError.canceled, -5)
    client.connect("sign_in_failed", _on_failed)        # (message)
    client.configure(ios_client_id, web_client_id)      # web_client_id may be "" — see below
    client.sign_in(sha256_hex(raw_nonce))               # "" to skip the nonce claim
```

Nonce contract (identical to Sign in with Apple): pass the **SHA-256 hex digest** of your
raw nonce to `sign_in` — Google writes it verbatim into the ID token's `nonce` claim —
and send the **raw** nonce to your backend, which hashes and compares.

`configure`'s second argument is forwarded as `GIDConfiguration.serverClientID`
(e.g. your web/server OAuth client ID). Pass `""` to omit it.

## App configuration (Godot iOS export)

1. In Google Cloud Console, create an **iOS OAuth client ID** for your bundle id.
2. Add the reversed client ID as a URL scheme. In Godot's iOS export preset, put this in
   `application/additional_plist_content`:

   ```xml
   <key>CFBundleURLTypes</key>
   <array>
     <dict>
       <key>CFBundleURLSchemes</key>
       <array>
         <string>com.googleusercontent.apps.YOUR-IOS-CLIENT-ID</string>
       </array>
     </dict>
   </array>
   ```

3. Drop the `plugin` branch contents at `addons/GodotGoogleSignInIOS` and export.

## Building (macOS only)

```sh
./build.sh
```

Produces `addons/GodotGoogleSignInIOS/bin/GodotGoogleSignInIOS.xcframework` and
`SwiftGodot.xcframework` (device + simulator). Requires an Xcode toolchain with
Swift 6.3+ (Xcode 26.1 or newer) because of the pinned SwiftGodot revision.

CI does the same on every push to `main` (plus compiling the no-op Windows/Linux
editor stubs in `Stub/`) and force-publishes the assembled addon to the `plugin` branch.

## License

MIT. GoogleSignIn-iOS, AppAuth, GTMAppAuth and SwiftGodot keep their own licenses.
