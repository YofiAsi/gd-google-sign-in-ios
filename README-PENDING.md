# Plugin branch — first CI build pending

This is a hand-seeded skeleton so game projects can wire the submodule before
the first successful CI build. The `.gdextension` and `bin/` binaries are
deliberately absent (a `.gdextension` pointing at missing libraries would spam
"dynamic library not found" in desktop editors).

Once the "Build iOS plugin and publish plugin branch" workflow on `main`
succeeds, it force-replaces this branch with the full addon:

    plugin.cfg
    godot_google_sign_in_ios.gdextension
    bin/GodotGoogleSignInIOS.xcframework/   (iOS device + simulator)
    bin/SwiftGodot.xcframework/
    bin/godot_google_sign_in_ios_stub.windows.x86_64.dll
    bin/godot_google_sign_in_ios_stub.linux.x86_64.so

Then update the consuming submodule:  cd addons/GodotGoogleSignInIOS && git pull origin plugin
