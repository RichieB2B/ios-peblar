#!/usr/bin/env python3
"""Generates a minimal single-target PeblarControl.xcodeproj/project.pbxproj stub.

This script does **not** emit PeblarWidgets, PeblarControlTests, PeblarControlUITests,
or Swift Package Manager metadata (`packageReferences`,
`XCRemoteSwiftPackageReference`, `XCSwiftPackageProductDependency`).
By default it **refuses to overwrite** an existing project.pbxproj that contains those
targets (or the widget), so accidental regen does not wipe `xcodebuild test` / widgets.
If you use SPM in the real project, preserve those entries in the checked-in
`PeblarControl.xcodeproj/project.pbxproj`.

To force overwrite anyway (you will lose hand-maintained targets), run:
  PEBLAR_ALLOW_PBX_REGEN=1 ./generate_pbxproj.py
"""

import os
import sys
import uuid

def new_id():
    return uuid.uuid4().hex[:24].upper()

# ── File tree ────────────────────────────────────────────────────────────────
# Each entry: (display_name, relative_path_from_PeblarControl, is_source)
SOURCE_FILES = [
    # App
    ("PeblarControlApp.swift",   "App/PeblarControlApp.swift",   True),
    ("AppEnvironment.swift",     "App/AppEnvironment.swift",      True),
    ("WidgetBackgroundRefresh.swift", "App/WidgetBackgroundRefresh.swift", True),
    # Networking
    ("PeblarSession.swift",      "Networking/PeblarSession.swift",  True),
    ("PeblarAPIClient.swift",    "Networking/PeblarAPIClient.swift", True),
    ("PeblarNetworkStatusWebSocket.swift", "Networking/PeblarNetworkStatusWebSocket.swift", True),
    ("PeblarConnectorWebSocket.swift",     "Networking/PeblarConnectorWebSocket.swift",     True),
    ("PeblarFirmwareUpdateStatusWebSocket.swift", "Networking/PeblarFirmwareUpdateStatusWebSocket.swift", True),
    # Models
    ("ChargerCredentials.swift", "Models/ChargerCredentials.swift", True),
    ("SystemModels.swift",       "Models/SystemModels.swift",       True),
    ("ChargingModels.swift",     "Models/ChargingModels.swift",     True),
    ("ConfigModels.swift",       "Models/ConfigModels.swift",       True),
    ("RFIDModels.swift",         "Models/RFIDModels.swift",         True),
    ("MeterHistoryAnalytics.swift", "Models/MeterHistoryAnalytics.swift", True),
    # Services
    ("KeychainService.swift",    "Services/KeychainService.swift",  True),
    ("ChargerDiscovery.swift",   "Services/ChargerDiscovery.swift", True),
    # Views/Root
    ("ContentView.swift",        "Views/Root/ContentView.swift",    True),
    ("ConnectView.swift",        "Views/Root/ConnectView.swift",    True),
    # Views/Dashboard
    ("DashboardView.swift",      "Views/Dashboard/DashboardView.swift", True),
    ("SessionHistoryView.swift", "Views/Dashboard/SessionHistoryView.swift", True),
    ("PeblarWebView.swift",      "Views/Dashboard/PeblarWebView.swift", True),
    # Views/Monitoring
    ("MeterView.swift",          "Views/Monitoring/MeterView.swift",         True),
    ("SystemStatusView.swift",   "Views/Monitoring/SystemStatusView.swift",  True),
    ("HealthView.swift",         "Views/Monitoring/HealthView.swift",        True),
    ("EVInterfaceView.swift",    "Views/Monitoring/EVInterfaceView.swift",   True),
    # Views/Control
    ("SmartChargingView.swift",  "Views/Control/SmartChargingView.swift",    True),
    ("EVControlView.swift",      "Views/Control/EVControlView.swift",        True),
    # Views/Settings
    ("NetworkView.swift",        "Views/Settings/NetworkView.swift",       True),
    ("SystemInfoView.swift",     "Views/Settings/SystemInfoView.swift",      True),
    ("VersionsView.swift",       "Views/Settings/VersionsView.swift",        True),
    ("UpdateView.swift",         "Views/Settings/UpdateView.swift",          True),
    ("UserConfigView.swift",     "Views/Settings/UserConfigView.swift",      True),
    ("RESTAPIView.swift",        "Views/Settings/RESTAPIView.swift",         True),
    ("ModbusView.swift",         "Views/Settings/ModbusView.swift",          True),
    ("RFIDTokensView.swift",     "Views/Settings/RFIDTokensView.swift",      True),
    # AppIntents
    ("SmartChargingIntents.swift", "AppIntents/SmartChargingIntents.swift", True),
]

RESOURCE_FILES = [
    ("Assets.xcassets",          "Assets.xcassets",                          False),
]

PREVIEW_RESOURCE_FILES = [
    ("Preview Assets.xcassets",  "Preview Content/Preview Assets.xcassets",  False),
]

# ── Generate IDs ─────────────────────────────────────────────────────────────
PROJECT_ID          = new_id()
TARGET_ID           = new_id()
CONFIG_LIST_PROJECT = new_id()
CONFIG_LIST_TARGET  = new_id()
CONFIG_DEBUG_PROJECT  = new_id()
CONFIG_RELEASE_PROJECT= new_id()
CONFIG_DEBUG_TARGET   = new_id()
CONFIG_RELEASE_TARGET = new_id()

SOURCES_PHASE_ID    = new_id()
RESOURCES_PHASE_ID  = new_id()
FRAMEWORKS_PHASE_ID = new_id()

MAIN_GROUP_ID       = new_id()
PEBLARCONTROL_GROUP = new_id()
PRODUCTS_GROUP_ID   = new_id()
APP_GROUP_ID        = new_id()
APP_INTENTS_GROUP_ID = new_id()
NETWORKING_GROUP_ID = new_id()
MODELS_GROUP_ID     = new_id()
SERVICES_GROUP_ID   = new_id()
VIEWS_GROUP_ID      = new_id()
ROOT_VIEWS_GROUP_ID   = new_id()
DASHBOARD_GROUP_ID    = new_id()
MONITORING_GROUP_ID   = new_id()
CONTROL_GROUP_ID      = new_id()
SETTINGS_GROUP_ID     = new_id()
PREVIEW_CONTENT_GROUP = new_id()

APP_PRODUCT_ID      = new_id()

# Assign IDs to each file
file_ids = {}     # name -> (file_ref_id, build_file_id)
for (name, path, is_source) in SOURCE_FILES + RESOURCE_FILES + PREVIEW_RESOURCE_FILES:
    file_ids[name] = (new_id(), new_id())

ASSETS_FILE_REF   = file_ids["Assets.xcassets"][0]
ASSETS_BUILD_FILE = file_ids["Assets.xcassets"][1]
PREVIEW_ASSETS_FILE_REF   = file_ids["Preview Assets.xcassets"][0]
PREVIEW_ASSETS_BUILD_FILE = file_ids["Preview Assets.xcassets"][1]


def group_children(names):
    return "\n\t\t\t\t".join(f"{file_ids[n][0]} /* {n} */," for n in names)


def pbx_file_references():
    lines = []
    for (name, path, _) in SOURCE_FILES:
        fid = file_ids[name][0]
        lines.append(f'\t\t{fid} /* {name} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = "{name}"; sourceTree = "<group>"; }};')
    # Assets
    lines.append(f'\t\t{ASSETS_FILE_REF} /* Assets.xcassets */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = Assets.xcassets; sourceTree = "<group>"; }};')
    # Preview Assets
    lines.append(f'\t\t{PREVIEW_ASSETS_FILE_REF} /* Preview Assets.xcassets */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = "Preview Assets.xcassets"; sourceTree = "<group>"; }};')
    # App product
    lines.append(f'\t\t{APP_PRODUCT_ID} /* PeblarControl.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = PeblarControl.app; sourceTree = BUILT_PRODUCTS_DIR; }};')
    return "\n".join(lines)


def pbx_build_files():
    lines = []
    for (name, _, _) in SOURCE_FILES:
        bid = file_ids[name][1]
        fid = file_ids[name][0]
        lines.append(f'\t\t{bid} /* {name} in Sources */ = {{isa = PBXBuildFile; fileRef = {fid} /* {name} */; }};')
    # Assets resource
    lines.append(f'\t\t{ASSETS_BUILD_FILE} /* Assets.xcassets in Resources */ = {{isa = PBXBuildFile; fileRef = {ASSETS_FILE_REF} /* Assets.xcassets */; }};')
    lines.append(f'\t\t{PREVIEW_ASSETS_BUILD_FILE} /* Preview Assets.xcassets in Resources */ = {{isa = PBXBuildFile; fileRef = {PREVIEW_ASSETS_FILE_REF} /* Preview Assets.xcassets */; }};')
    return "\n".join(lines)


def sources_build_files():
    return "\n\t\t\t\t".join(f"{file_ids[n][1]} /* {n} in Sources */," for (n, _, _) in SOURCE_FILES)


pbxproj = f"""// !$*UTF8*$!
{{
\tarchiveVersion = 1;
\tclasses = {{
\t}};
\tobjectVersion = 56;
\tobjects = {{

/* Begin PBXBuildFile section */
{pbx_build_files()}
/* End PBXBuildFile section */

/* Begin PBXFileReference section */
{pbx_file_references()}
/* End PBXFileReference section */

/* Begin PBXFrameworksBuildPhase section */
\t\t{FRAMEWORKS_PHASE_ID} /* Frameworks */ = {{
\t\t\tisa = PBXFrameworksBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXFrameworksBuildPhase section */

/* Begin PBXGroup section */
\t\t{MAIN_GROUP_ID} = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{PEBLARCONTROL_GROUP} /* PeblarControl */,
\t\t\t\t{PRODUCTS_GROUP_ID} /* Products */,
\t\t\t);
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{PRODUCTS_GROUP_ID} /* Products */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{APP_PRODUCT_ID} /* PeblarControl.app */,
\t\t\t);
\t\t\tname = Products;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{PEBLARCONTROL_GROUP} /* PeblarControl */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{APP_GROUP_ID} /* App */,
\t\t\t\t{APP_INTENTS_GROUP_ID} /* AppIntents */,
\t\t\t\t{NETWORKING_GROUP_ID} /* Networking */,
\t\t\t\t{MODELS_GROUP_ID} /* Models */,
\t\t\t\t{SERVICES_GROUP_ID} /* Services */,
\t\t\t\t{VIEWS_GROUP_ID} /* Views */,
\t\t\t\t{ASSETS_FILE_REF} /* Assets.xcassets */,
\t\t\t\t{PREVIEW_CONTENT_GROUP} /* Preview Content */,
\t\t\t);
\t\t\tpath = PeblarControl;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{APP_GROUP_ID} /* App */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{file_ids["PeblarControlApp.swift"][0]} /* PeblarControlApp.swift */,
\t\t\t\t{file_ids["AppEnvironment.swift"][0]} /* AppEnvironment.swift */,
\t\t\t\t{file_ids["WidgetBackgroundRefresh.swift"][0]} /* WidgetBackgroundRefresh.swift */,
\t\t\t);
\t\t\tpath = App;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{APP_INTENTS_GROUP_ID} /* AppIntents */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{file_ids["SmartChargingIntents.swift"][0]} /* SmartChargingIntents.swift */,
\t\t\t);
\t\t\tpath = AppIntents;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{NETWORKING_GROUP_ID} /* Networking */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{file_ids["PeblarSession.swift"][0]} /* PeblarSession.swift */,
\t\t\t\t{file_ids["PeblarAPIClient.swift"][0]} /* PeblarAPIClient.swift */,
\t\t\t\t{file_ids["PeblarNetworkStatusWebSocket.swift"][0]} /* PeblarNetworkStatusWebSocket.swift */,
\t\t\t);
\t\t\tpath = Networking;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{MODELS_GROUP_ID} /* Models */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{file_ids["ChargerCredentials.swift"][0]} /* ChargerCredentials.swift */,
\t\t\t\t{file_ids["SystemModels.swift"][0]} /* SystemModels.swift */,
\t\t\t\t{file_ids["ChargingModels.swift"][0]} /* ChargingModels.swift */,
\t\t\t\t{file_ids["ConfigModels.swift"][0]} /* ConfigModels.swift */,
\t\t\t\t{file_ids["RFIDModels.swift"][0]} /* RFIDModels.swift */,
\t\t\t\t{file_ids["MeterHistoryAnalytics.swift"][0]} /* MeterHistoryAnalytics.swift */,
\t\t\t);
\t\t\tpath = Models;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{SERVICES_GROUP_ID} /* Services */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{file_ids["KeychainService.swift"][0]} /* KeychainService.swift */,
\t\t\t\t{file_ids["ChargerDiscovery.swift"][0]} /* ChargerDiscovery.swift */,
\t\t\t);
\t\t\tpath = Services;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{VIEWS_GROUP_ID} /* Views */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{ROOT_VIEWS_GROUP_ID} /* Root */,
\t\t\t\t{DASHBOARD_GROUP_ID} /* Dashboard */,
\t\t\t\t{MONITORING_GROUP_ID} /* Monitoring */,
\t\t\t\t{CONTROL_GROUP_ID} /* Control */,
\t\t\t\t{SETTINGS_GROUP_ID} /* Settings */,
\t\t\t);
\t\t\tpath = Views;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{ROOT_VIEWS_GROUP_ID} /* Root */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{file_ids["ContentView.swift"][0]} /* ContentView.swift */,
\t\t\t\t{file_ids["ConnectView.swift"][0]} /* ConnectView.swift */,
\t\t\t);
\t\t\tpath = Root;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{DASHBOARD_GROUP_ID} /* Dashboard */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{file_ids["DashboardView.swift"][0]} /* DashboardView.swift */,
\t\t\t\t{file_ids["SessionHistoryView.swift"][0]} /* SessionHistoryView.swift */,
\t\t\t\t{file_ids["PeblarWebView.swift"][0]} /* PeblarWebView.swift */,
\t\t\t);
\t\t\tpath = Dashboard;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{MONITORING_GROUP_ID} /* Monitoring */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{file_ids["MeterView.swift"][0]} /* MeterView.swift */,
\t\t\t\t{file_ids["SystemStatusView.swift"][0]} /* SystemStatusView.swift */,
\t\t\t\t{file_ids["HealthView.swift"][0]} /* HealthView.swift */,
\t\t\t\t{file_ids["EVInterfaceView.swift"][0]} /* EVInterfaceView.swift */,
\t\t\t);
\t\t\tpath = Monitoring;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{CONTROL_GROUP_ID} /* Control */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{file_ids["SmartChargingView.swift"][0]} /* SmartChargingView.swift */,
\t\t\t\t{file_ids["EVControlView.swift"][0]} /* EVControlView.swift */,
\t\t\t);
\t\t\tpath = Control;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{SETTINGS_GROUP_ID} /* Settings */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{file_ids["NetworkView.swift"][0]} /* NetworkView.swift */,
\t\t\t\t{file_ids["SystemInfoView.swift"][0]} /* SystemInfoView.swift */,
\t\t\t\t{file_ids["VersionsView.swift"][0]} /* VersionsView.swift */,
\t\t\t\t{file_ids["UpdateView.swift"][0]} /* UpdateView.swift */,
\t\t\t\t{file_ids["UserConfigView.swift"][0]} /* UserConfigView.swift */,
\t\t\t\t{file_ids["RESTAPIView.swift"][0]} /* RESTAPIView.swift */,
\t\t\t\t{file_ids["ModbusView.swift"][0]} /* ModbusView.swift */,
\t\t\t\t{file_ids["RFIDTokensView.swift"][0]} /* RFIDTokensView.swift */,
\t\t\t);
\t\t\tpath = Settings;
\t\t\tsourceTree = "<group>";
\t\t}};
\t\t{PREVIEW_CONTENT_GROUP} /* Preview Content */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
\t\t\t\t{PREVIEW_ASSETS_FILE_REF} /* Preview Assets.xcassets */,
\t\t\t);
\t\t\tpath = "Preview Content";
\t\t\tsourceTree = "<group>";
\t\t}};
/* End PBXGroup section */

/* Begin PBXNativeTarget section */
\t\t{TARGET_ID} /* PeblarControl */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {CONFIG_LIST_TARGET} /* Build configuration list for PBXNativeTarget "PeblarControl" */;
\t\t\tbuildPhases = (
\t\t\t\t{SOURCES_PHASE_ID} /* Sources */,
\t\t\t\t{FRAMEWORKS_PHASE_ID} /* Frameworks */,
\t\t\t\t{RESOURCES_PHASE_ID} /* Resources */,
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t);
\t\t\tname = PeblarControl;
\t\t\tpackageProductDependencies = (
\t\t\t);
\t\t\tproductName = PeblarControl;
\t\t\tproductReference = {APP_PRODUCT_ID} /* PeblarControl.app */;
\t\t\tproductType = "com.apple.product-type.application";
\t\t}};
/* End PBXNativeTarget section */

/* Begin PBXProject section */
\t\t{PROJECT_ID} /* Project object */ = {{
\t\t\tisa = PBXProject;
\t\t\tattributes = {{
\t\t\t\tBuildIndependentTargetsInParallel = 1;
\t\t\t\tLastSwiftUpdateCheck = 1530;
\t\t\t\tLastUpgradeCheck = 1530;
\t\t\t\tTargetAttributes = {{
\t\t\t\t\t{TARGET_ID} = {{
\t\t\t\t\t\tCreatedOnToolsVersion = 15.3;
\t\t\t\t\t}};
\t\t\t\t}};
\t\t\t}};
\t\t\tbuildConfigurationList = {CONFIG_LIST_PROJECT} /* Build configuration list for PBXProject "PeblarControl" */;
\t\t\tcompatibilityVersion = "Xcode 14.0";
\t\t\tdevelopmentRegion = en;
\t\t\thasScannedForEncodings = 0;
\t\t\tknownRegions = (
\t\t\t\ten,
\t\t\t\tBase,
\t\t\t);
\t\t\tmainGroup = {MAIN_GROUP_ID};
\t\t\tproductRefGroup = {PRODUCTS_GROUP_ID} /* Products */;
\t\t\tprojectDirPath = "";
\t\t\tprojectRoot = "";
\t\t\ttargets = (
\t\t\t\t{TARGET_ID} /* PeblarControl */,
\t\t\t);
\t\t}};
/* End PBXProject section */

/* Begin PBXResourcesBuildPhase section */
\t\t{RESOURCES_PHASE_ID} /* Resources */ = {{
\t\t\tisa = PBXResourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t\t{PREVIEW_ASSETS_BUILD_FILE} /* Preview Assets.xcassets in Resources */,
\t\t\t\t{ASSETS_BUILD_FILE} /* Assets.xcassets in Resources */,
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXResourcesBuildPhase section */

/* Begin PBXSourcesBuildPhase section */
\t\t{SOURCES_PHASE_ID} /* Sources */ = {{
\t\t\tisa = PBXSourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t\t{sources_build_files()}
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};
/* End PBXSourcesBuildPhase section */

/* Begin XCBuildConfiguration section */
\t\t{CONFIG_DEBUG_PROJECT} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tASSET_CATALOG_COMPILER_OPTIMIZATION = time;
\t\t\t\tCLANG_ANALYZER_NONNULL = YES;
\t\t\t\tCLANG_ANALYZER_NUMBER_OBJECT_CONVERSION = YES_AGGRESSIVE;
\t\t\t\tCLANG_CXX_LANGUAGE_STANDARD = "gnu++20";
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\t\tCLANG_ENABLE_OBJC_WEAK = YES;
\t\t\t\tCLANG_WARN_BLOCK_CAPTURE_AUTORELEASING = YES;
\t\t\t\tCLANG_WARN_BOOL_CONVERSION = YES;
\t\t\t\tCLANG_WARN_COMMA = YES;
\t\t\t\tCLANG_WARN_CONSTANT_CONVERSION = YES;
\t\t\t\tCLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS = YES;
\t\t\t\tCLANG_WARN_DIRECT_OBJC_ISA_USAGE = YES_ERROR;
\t\t\t\tCLANG_WARN_DOCUMENTATION_COMMENTS = YES;
\t\t\t\tCLANG_WARN_EMPTY_BODY = YES;
\t\t\t\tCLANG_WARN_ENUM_CONVERSION = YES;
\t\t\t\tCLANG_WARN_INFINITE_RECURSION = YES;
\t\t\t\tCLANG_WARN_INT_CONVERSION = YES;
\t\t\t\tCLANG_WARN_NON_LITERAL_NULL_CONVERSION = YES;
\t\t\t\tCLANG_WARN_OBJC_IMPLICIT_RETAIN_CYCLE = YES;
\t\t\t\tCLANG_WARN_OBJC_LITERAL_CONVERSION = YES;
\t\t\t\tCLANG_WARN_OBJC_ROOT_CLASS = YES_ERROR;
\t\t\t\tCLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER = YES;
\t\t\t\tCLANG_WARN_RANGE_LOOP_ANALYSIS = YES;
\t\t\t\tCLANG_WARN_STRICT_PROTOTYPES = YES;
\t\t\t\tCLANG_WARN_SUSPICIOUS_MOVE = YES;
\t\t\t\tCLANG_WARN_UNGUARDED_AVAILABILITY = YES_AGGRESSIVE;
\t\t\t\tCLANG_WARN_UNREACHABLE_CODE = YES;
\t\t\t\tCLANG_WARN__DUPLICATE_METHOD_DECL = YES;
\t\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;
\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\t\tENABLE_TESTABILITY = YES;
\t\t\t\tENABLE_USER_SCRIPT_SANDBOXING = YES;
\t\t\t\tGCC_C_LANGUAGE_STANDARD = gnu17;
\t\t\t\tGCC_DYNAMIC_NO_PIC = NO;
\t\t\t\tGCC_NO_COMMON_BLOCKS = YES;
\t\t\t\tGCC_OPTIMIZATION_LEVEL = 0;
\t\t\t\tGCC_PREPROCESSOR_DEFINITIONS = (
\t\t\t\t\t"DEBUG=1",
\t\t\t\t\t"$(inherited)",
\t\t\t\t);
\t\t\t\tGCC_WARN_64_TO_32_BIT_CONVERSION = YES;
\t\t\t\tGCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;
\t\t\t\tGCC_WARN_UNDECLARED_SELECTOR = YES;
\t\t\t\tGCC_WARN_UNINITIALIZED_AUTOS = YES_AGGRESSIVE;
\t\t\t\tGCC_WARN_UNUSED_FUNCTION = YES;
\t\t\t\tGCC_WARN_UNUSED_VARIABLE = YES;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;
\t\t\t\tMTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;
\t\t\t\tMTL_FAST_MATH = YES;
\t\t\t\tONLY_ACTIVE_ARCH = YES;
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = "DEBUG $(inherited)";
\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-Onone";
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{CONFIG_RELEASE_PROJECT} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tASSET_CATALOG_COMPILER_OPTIMIZATION = time;
\t\t\t\tCLANG_ANALYZER_NONNULL = YES;
\t\t\t\tCLANG_ANALYZER_NUMBER_OBJECT_CONVERSION = YES_AGGRESSIVE;
\t\t\t\tCLANG_CXX_LANGUAGE_STANDARD = "gnu++20";
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\t\tCLANG_ENABLE_OBJC_WEAK = YES;
\t\t\t\tCLANG_WARN_BLOCK_CAPTURE_AUTORELEASING = YES;
\t\t\t\tCLANG_WARN_BOOL_CONVERSION = YES;
\t\t\t\tCLANG_WARN_COMMA = YES;
\t\t\t\tCLANG_WARN_CONSTANT_CONVERSION = YES;
\t\t\t\tCLANG_WARN_DEPRECATED_OBJC_IMPLEMENTATIONS = YES;
\t\t\t\tCLANG_WARN_DIRECT_OBJC_ISA_USAGE = YES_ERROR;
\t\t\t\tCLANG_WARN_DOCUMENTATION_COMMENTS = YES;
\t\t\t\tCLANG_WARN_EMPTY_BODY = YES;
\t\t\t\tCLANG_WARN_ENUM_CONVERSION = YES;
\t\t\t\tCLANG_WARN_INFINITE_RECURSION = YES;
\t\t\t\tCLANG_WARN_INT_CONVERSION = YES;
\t\t\t\tCLANG_WARN_NON_LITERAL_NULL_CONVERSION = YES;
\t\t\t\tCLANG_WARN_OBJC_IMPLICIT_RETAIN_CYCLE = YES;
\t\t\t\tCLANG_WARN_OBJC_LITERAL_CONVERSION = YES;
\t\t\t\tCLANG_WARN_OBJC_ROOT_CLASS = YES_ERROR;
\t\t\t\tCLANG_WARN_QUOTED_INCLUDE_IN_FRAMEWORK_HEADER = YES;
\t\t\t\tCLANG_WARN_RANGE_LOOP_ANALYSIS = YES;
\t\t\t\tCLANG_WARN_STRICT_PROTOTYPES = YES;
\t\t\t\tCLANG_WARN_SUSPICIOUS_MOVE = YES;
\t\t\t\tCLANG_WARN_UNGUARDED_AVAILABILITY = YES_AGGRESSIVE;
\t\t\t\tCLANG_WARN_UNREACHABLE_CODE = YES;
\t\t\t\tCLANG_WARN__DUPLICATE_METHOD_DECL = YES;
\t\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\t\tDEBUG_INFORMATION_FORMAT = "dwarf-with-dsym";
\t\t\t\tENABLE_NS_ASSERTIONS = NO;
\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\t\tENABLE_USER_SCRIPT_SANDBOXING = YES;
\t\t\t\tGCC_C_LANGUAGE_STANDARD = gnu17;
\t\t\t\tGCC_NO_COMMON_BLOCKS = YES;
\t\t\t\tGCC_WARN_64_TO_32_BIT_CONVERSION = YES;
\t\t\t\tGCC_WARN_ABOUT_RETURN_TYPE = YES_ERROR;
\t\t\t\tGCC_WARN_UNDECLARED_SELECTOR = YES;
\t\t\t\tGCC_WARN_UNINITIALIZED_AUTOS = YES_AGGRESSIVE;
\t\t\t\tGCC_WARN_UNUSED_FUNCTION = YES;
\t\t\t\tGCC_WARN_UNUSED_VARIABLE = YES;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;
\t\t\t\tMTL_ENABLE_DEBUG_INFO = NO;
\t\t\t\tMTL_FAST_MATH = YES;
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;
\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-O";
\t\t\t\tVALIDATE_PRODUCT = YES;
\t\t\t}};
\t\t\tname = Release;
\t\t}};
\t\t{CONFIG_DEBUG_TARGET} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tASSTETS_CATALOG_APP_ICON_SET_NAME = AppIcon;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 23;
\t\t\t\tGENERATE_INFOPLIST_FILE = YES;
\t\t\t\tINFOPLIST_KEY_NSBonjourServices = "_http._tcp";
\t\t\t\tINFOPLIST_KEY_NSLocalNetworkUsageDescription = "Control my Peblar needs local network access to discover and communicate with your Peblar EV charger.";
\t\t\t\tINFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;
\t\t\t\tINFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents = YES;
\t\t\t\tINFOPLIST_KEY_UILaunchScreen_Generation = YES;
\t\t\t\tINFOPLIST_KEY_UISupportedInterfaceOrientations_iPad = "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight";
\t\t\t\tINFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone = "UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight";
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;
\t\t\t\tMARKETING_VERSION = 1.1;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = "com.peblarcontrol";
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";
\t\t\t}};
\t\t\tname = Debug;
\t\t}};
\t\t{CONFIG_RELEASE_TARGET} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
\t\t\t\tASSTETS_CATALOG_APP_ICON_SET_NAME = AppIcon;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 23;
\t\t\t\tGENERATE_INFOPLIST_FILE = YES;
\t\t\t\tINFOPLIST_KEY_NSLocalNetworkUsageDescription = "Control my Peblar needs local network access to discover and communicate with your Peblar EV charger.";
\t\t\t\tINFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;
\t\t\t\tINFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents = YES;
\t\t\t\tINFOPLIST_KEY_UILaunchScreen_Generation = YES;
\t\t\t\tINFOPLIST_KEY_UISupportedInterfaceOrientations_iPad = "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight";
\t\t\t\tINFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone = "UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight";
\t\t\t\tINFOPLIST_KEY_NSBonjourServices = "_http._tcp";
\t\t\t\tINFOPLIST_KEY_NSLocalNetworkUsageDescription = "Control my Peblar needs local network access to discover and communicate with your Peblar EV charger.";
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 17.0;
\t\t\t\tMARKETING_VERSION = 1.1;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = "com.peblarcontrol";
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSUPPORTED_PLATFORMS = "iphoneos iphonesimulator";
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";
\t\t\t}};
\t\t\tname = Release;
\t\t}};
/* End XCBuildConfiguration section */

/* Begin XCConfigurationList section */
\t\t{CONFIG_LIST_PROJECT} /* Build configuration list for PBXProject "PeblarControl" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{CONFIG_DEBUG_PROJECT} /* Debug */,
\t\t\t\t{CONFIG_RELEASE_PROJECT} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
\t\t{CONFIG_LIST_TARGET} /* Build configuration list for PBXNativeTarget "PeblarControl" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{CONFIG_DEBUG_TARGET} /* Debug */,
\t\t\t\t{CONFIG_RELEASE_TARGET} /* Release */,
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};
/* End XCConfigurationList section */
\t}};
\trootObject = {PROJECT_ID} /* Project object */;
}}
"""

PBX_PATH = os.path.join("PeblarControl.xcodeproj", "project.pbxproj")

_MARKERS = ("PeblarControlTests", "PeblarControlUITests", "PeblarWidgets")


def main() -> None:
    if os.path.isfile(PBX_PATH):
        with open(PBX_PATH, encoding="utf-8") as f:
            existing = f.read()
        if any(m in existing for m in _MARKERS) and os.environ.get(
            "PEBLAR_ALLOW_PBX_REGEN"
        ) != "1":
            print(
                "Refusing to overwrite PeblarControl.xcodeproj/project.pbxproj: "
                "existing project contains targets this script does not emit "
                f"({', '.join(_MARKERS)}).\n"
                "To force overwrite, set PEBLAR_ALLOW_PBX_REGEN=1 (you will lose "
                "those targets until you restore from git).",
                file=sys.stderr,
            )
            sys.exit(1)
    os.makedirs("PeblarControl.xcodeproj", exist_ok=True)
    with open(PBX_PATH, "w", encoding="utf-8") as f:
        f.write(pbxproj)
    print("project.pbxproj written successfully.")


if __name__ == "__main__":
    main()
