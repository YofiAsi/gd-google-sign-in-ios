//
//  Entry.swift
//  GodotGoogleSignInIOS
//
//  GDExtension entry point. The symbol name must match `entry_symbol` in
//  addons/GodotGoogleSignInIOS/godot_google_sign_in_ios.gdextension (and the
//  desktop stub in Stub/ exports the same symbol as a no-op).
//

import SwiftGodot

#initSwiftExtension(cdecl: "godot_google_sign_in_ios_entry", types: [GoogleSignInClient.self])
