/*
 * Desktop editor stub for the GodotGoogleSignInIOS GDExtension.
 *
 * Exports the same entry symbol as the real iOS library but registers nothing:
 * it exists only so Windows/Linux editors load the .gdextension cleanly instead
 * of spamming "dynamic library not found" on every import. GoogleSignInClient
 * is intentionally NOT registered — ClassDB.class_exists("GoogleSignInClient")
 * stays false off-device, which is how the game detects availability.
 *
 * Compiled by CI (see .github/workflows/build-and-publish.yml) against the
 * gdextension_interface.h from the SwiftGodot revision Package.swift pins.
 */

#include <stddef.h>

#include "gdextension_interface.h"

#if defined(_WIN32)
#define STUB_EXPORT __declspec(dllexport)
#else
#define STUB_EXPORT __attribute__((visibility("default")))
#endif

static void stub_initialize(void *userdata, GDExtensionInitializationLevel p_level) {
	(void)userdata;
	(void)p_level;
}

static void stub_deinitialize(void *userdata, GDExtensionInitializationLevel p_level) {
	(void)userdata;
	(void)p_level;
}

STUB_EXPORT GDExtensionBool godot_google_sign_in_ios_entry(
		GDExtensionInterfaceGetProcAddress p_get_proc_address,
		GDExtensionClassLibraryPtr p_library,
		GDExtensionInitialization *r_initialization) {
	(void)p_get_proc_address;
	(void)p_library;
	r_initialization->userdata = NULL;
	r_initialization->initialize = stub_initialize;
	r_initialization->deinitialize = stub_deinitialize;
	r_initialization->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
	return 1;
}
