#!/usr/bin/env python3
"""按目录内容生成 ios/ValenFrench.xcodeproj/project.pbxproj。

工程很小（单 target），手改 pbxproj 容易漏掉四处引用。这里由文件树推导：
Sources = ios/ValenFrench 下所有 .swift，Resources = Resources/ 下所有非 .swift 文件。
ID 由路径的 md5 派生，重跑结果稳定，不产生无意义 diff。
"""
import hashlib
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
IOS = ROOT / "ios"
APP = IOS / "ValenFrench"

BUNDLE_ID = "cn.valenrobotic.bellafrench"
MARKETING_VERSION = "0.9.1"
BUILD_NUMBER = "6"

GROUPS = ["App", "Core", "UI", "Services", "Resources"]


def oid(*parts: str) -> str:
    digest = hashlib.md5("|".join(parts).encode()).hexdigest().upper()
    return "FB" + digest[:22]


def collect(folder: pathlib.Path, suffix: str | None = None, exclude_suffix: str | None = None):
    if not folder.exists():
        return []
    files = []
    for path in sorted(folder.iterdir()):
        if path.name.startswith("."):
            continue
        if path.is_dir():
            continue
        if suffix and path.suffix != suffix:
            continue
        if exclude_suffix and path.suffix == exclude_suffix:
            continue
        files.append(path)
    return files


sources = []
resources = []
for group in GROUPS:
    folder = APP / group
    if group == "Resources":
        resources = collect(folder, exclude_suffix=".swift")
    else:
        sources.extend(collect(folder, suffix=".swift"))

if not sources:
    print("没有找到 Swift 源文件", file=sys.stderr)
    sys.exit(1)

lines = []
lines.append("// !$*UTF8*$!")
lines.append("{")
lines.append("\tarchiveVersion = 1;")
lines.append("\tclasses = {")
lines.append("\t};")
lines.append("\tobjectVersion = 56;")
lines.append("\tobjects = {")
lines.append("")

# PBXBuildFile
lines.append("/* Begin PBXBuildFile section */")
for path in sources:
    rel = path.relative_to(APP)
    lines.append(
        f"\t\t{oid('build', str(rel))} /* {path.name} in Sources */ = "
        f"{{isa = PBXBuildFile; fileRef = {oid('file', str(rel))} /* {path.name} */; }};"
    )
for path in resources:
    rel = path.relative_to(APP)
    lines.append(
        f"\t\t{oid('build', str(rel))} /* {path.name} in Resources */ = "
        f"{{isa = PBXBuildFile; fileRef = {oid('file', str(rel))} /* {path.name} */; }};"
    )
assets_id = oid("file", "Assets.xcassets")
lines.append(
    f"\t\t{oid('build', 'Assets.xcassets')} /* Assets.xcassets in Resources */ = "
    f"{{isa = PBXBuildFile; fileRef = {assets_id} /* Assets.xcassets */; }};"
)
lines.append("/* End PBXBuildFile section */")
lines.append("")

# PBXFileReference
lines.append("/* Begin PBXFileReference section */")
for path in sources:
    rel = path.relative_to(APP)
    lines.append(
        f"\t\t{oid('file', str(rel))} /* {path.name} */ = "
        f"{{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {path.name}; sourceTree = \"<group>\"; }};"
    )
for path in resources:
    rel = path.relative_to(APP)
    kind = "text.json" if path.suffix == ".json" else "text"
    lines.append(
        f"\t\t{oid('file', str(rel))} /* {path.name} */ = "
        f"{{isa = PBXFileReference; lastKnownFileType = {kind}; path = {path.name}; sourceTree = \"<group>\"; }};"
    )
lines.append(
    f"\t\t{assets_id} /* Assets.xcassets */ = "
    "{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = Assets.xcassets; sourceTree = \"<group>\"; };"
)
lines.append(
    f"\t\t{oid('file', 'Info.plist')} /* Info.plist */ = "
    "{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = \"<group>\"; };"
)
lines.append(
    f"\t\t{oid('file', 'app')} /* ValenFrench.app */ = "
    "{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; "
    "path = ValenFrench.app; sourceTree = BUILT_PRODUCTS_DIR; };"
)
lines.append("/* End PBXFileReference section */")
lines.append("")

# Frameworks
lines.append("/* Begin PBXFrameworksBuildPhase section */")
lines.append(
    f"\t\t{oid('phase', 'frameworks')} /* Frameworks */ = {{\n"
    "\t\t\tisa = PBXFrameworksBuildPhase;\n"
    "\t\t\tbuildActionMask = 2147483647;\n"
    "\t\t\tfiles = (\n"
    "\t\t\t);\n"
    "\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
    "\t\t};"
)
lines.append("/* End PBXFrameworksBuildPhase section */")
lines.append("")

# Groups
lines.append("/* Begin PBXGroup section */")
children = "\n".join(f"\t\t\t\t{oid('group', g)} /* {g} */," for g in GROUPS)
children += f"\n\t\t\t\t{assets_id} /* Assets.xcassets */,"
children += f"\n\t\t\t\t{oid('file', 'Info.plist')} /* Info.plist */,"
children += f"\n\t\t\t\t{oid('group', 'Products')} /* Products */,"
lines.append(
    f"\t\t{oid('group', 'root')} = {{\n"
    "\t\t\tisa = PBXGroup;\n"
    "\t\t\tchildren = (\n"
    f"{children}\n"
    "\t\t\t);\n"
    "\t\t\tpath = ValenFrench;\n"
    "\t\t\tsourceTree = \"<group>\";\n"
    "\t\t};"
)
for group in GROUPS:
    folder = APP / group
    files = [p for p in sorted(folder.iterdir()) if not p.name.startswith(".") and p.is_file()] if folder.exists() else []
    entries = "\n".join(f"\t\t\t\t{oid('file', str(p.relative_to(APP)))} /* {p.name} */," for p in files)
    lines.append(
        f"\t\t{oid('group', group)} /* {group} */ = {{\n"
        "\t\t\tisa = PBXGroup;\n"
        "\t\t\tchildren = (\n"
        f"{entries}\n"
        "\t\t\t);\n"
        f"\t\t\tpath = {group};\n"
        "\t\t\tsourceTree = \"<group>\";\n"
        "\t\t};"
    )
lines.append(
    f"\t\t{oid('group', 'Products')} /* Products */ = {{\n"
    "\t\t\tisa = PBXGroup;\n"
    "\t\t\tchildren = (\n"
    f"\t\t\t\t{oid('file', 'app')} /* ValenFrench.app */,\n"
    "\t\t\t);\n"
    "\t\t\tname = Products;\n"
    "\t\t\tsourceTree = \"<group>\";\n"
    "\t\t};"
)
lines.append("/* End PBXGroup section */")
lines.append("")

# Target
lines.append("/* Begin PBXNativeTarget section */")
lines.append(
    f"\t\t{oid('target')} /* ValenFrench */ = {{\n"
    "\t\t\tisa = PBXNativeTarget;\n"
    f"\t\t\tbuildConfigurationList = {oid('configlist', 'target')} /* Build configuration list for PBXNativeTarget \"ValenFrench\" */;\n"
    "\t\t\tbuildPhases = (\n"
    f"\t\t\t\t{oid('phase', 'sources')} /* Sources */,\n"
    f"\t\t\t\t{oid('phase', 'frameworks')} /* Frameworks */,\n"
    f"\t\t\t\t{oid('phase', 'resources')} /* Resources */,\n"
    "\t\t\t);\n"
    "\t\t\tbuildRules = (\n"
    "\t\t\t);\n"
    "\t\t\tdependencies = (\n"
    "\t\t\t);\n"
    "\t\t\tname = ValenFrench;\n"
    "\t\t\tproductName = ValenFrench;\n"
    f"\t\t\tproductReference = {oid('file', 'app')} /* ValenFrench.app */;\n"
    "\t\t\tproductType = \"com.apple.product-type.application\";\n"
    "\t\t};"
)
lines.append("/* End PBXNativeTarget section */")
lines.append("")

# Project
lines.append("/* Begin PBXProject section */")
lines.append(
    f"\t\t{oid('project')} /* Project object */ = {{\n"
    "\t\t\tisa = PBXProject;\n"
    "\t\t\tattributes = {\n"
    "\t\t\t\tBuildIndependentTargetsInParallel = 1;\n"
    "\t\t\t\tLastSwiftUpdateCheck = 1600;\n"
    "\t\t\t\tLastUpgradeCheck = 1600;\n"
    "\t\t\t\tTargetAttributes = {\n"
    f"\t\t\t\t\t{oid('target')} = {{\n"
    "\t\t\t\t\t\tCreatedOnToolsVersion = 16.0;\n"
    "\t\t\t\t\t};\n"
    "\t\t\t\t};\n"
    "\t\t\t};\n"
    f"\t\t\tbuildConfigurationList = {oid('configlist', 'project')} /* Build configuration list for PBXProject \"ValenFrench\" */;\n"
    "\t\t\tcompatibilityVersion = \"Xcode 14.0\";\n"
    "\t\t\tdevelopmentRegion = zh_CN;\n"
    "\t\t\thasScannedForEncodings = 0;\n"
    "\t\t\tknownRegions = (\n"
    "\t\t\t\tzh_CN,\n"
    "\t\t\t\ten,\n"
    "\t\t\t\tBase,\n"
    "\t\t\t);\n"
    f"\t\t\tmainGroup = {oid('group', 'root')};\n"
    f"\t\t\tproductRefGroup = {oid('group', 'Products')} /* Products */;\n"
    "\t\t\tprojectDirPath = \"\";\n"
    "\t\t\tprojectRoot = \"\";\n"
    "\t\t\ttargets = (\n"
    f"\t\t\t\t{oid('target')} /* ValenFrench */,\n"
    "\t\t\t);\n"
    "\t\t};"
)
lines.append("/* End PBXProject section */")
lines.append("")

# Resources phase
lines.append("/* Begin PBXResourcesBuildPhase section */")
entries = "\n".join(
    f"\t\t\t\t{oid('build', str(p.relative_to(APP)))} /* {p.name} in Resources */," for p in resources
)
entries += f"\n\t\t\t\t{oid('build', 'Assets.xcassets')} /* Assets.xcassets in Resources */,"
lines.append(
    f"\t\t{oid('phase', 'resources')} /* Resources */ = {{\n"
    "\t\t\tisa = PBXResourcesBuildPhase;\n"
    "\t\t\tbuildActionMask = 2147483647;\n"
    "\t\t\tfiles = (\n"
    f"{entries}\n"
    "\t\t\t);\n"
    "\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
    "\t\t};"
)
lines.append("/* End PBXResourcesBuildPhase section */")
lines.append("")

# Sources phase
lines.append("/* Begin PBXSourcesBuildPhase section */")
entries = "\n".join(
    f"\t\t\t\t{oid('build', str(p.relative_to(APP)))} /* {p.name} in Sources */," for p in sources
)
lines.append(
    f"\t\t{oid('phase', 'sources')} /* Sources */ = {{\n"
    "\t\t\tisa = PBXSourcesBuildPhase;\n"
    "\t\t\tbuildActionMask = 2147483647;\n"
    "\t\t\tfiles = (\n"
    f"{entries}\n"
    "\t\t\t);\n"
    "\t\t\trunOnlyForDeploymentPostprocessing = 0;\n"
    "\t\t};"
)
lines.append("/* End PBXSourcesBuildPhase section */")
lines.append("")

PROJECT_DEBUG = """\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tCLANG_ANALYZER_NONNULL = YES;
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\t\tCLANG_WARN_BOOL_CONVERSION = YES;
\t\t\t\tCLANG_WARN_DOCUMENTATION_COMMENTS = YES;
\t\t\t\tCLANG_WARN_EMPTY_BODY = YES;
\t\t\t\tCLANG_WARN_ENUM_CONVERSION = YES;
\t\t\t\tCLANG_WARN_INFINITE_RECURSION = YES;
\t\t\t\tCLANG_WARN_INT_CONVERSION = YES;
\t\t\t\tCLANG_WARN_UNREACHABLE_CODE = YES;
\t\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;
\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\t\tENABLE_TESTABILITY = YES;
\t\t\t\tGCC_C_LANGUAGE_STANDARD = gnu17;
\t\t\t\tGCC_DYNAMIC_NO_PIC = NO;
\t\t\t\tGCC_NO_COMMON_BLOCKS = YES;
\t\t\t\tGCC_OPTIMIZATION_LEVEL = 0;
\t\t\t\tGCC_PREPROCESSOR_DEFINITIONS = (
\t\t\t\t\t"DEBUG=1",
\t\t\t\t\t"$(inherited)",
\t\t\t\t);
\t\t\t\tGCC_WARN_UNDECLARED_SELECTOR = YES;
\t\t\t\tGCC_WARN_UNINITIALIZED_AUTOS = YES;
\t\t\t\tGCC_WARN_UNUSED_FUNCTION = YES;
\t\t\t\tGCC_WARN_UNUSED_VARIABLE = YES;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 16.0;
\t\t\t\tMTL_ENABLE_DEBUG_INFO = INCLUDE_SOURCE;
\t\t\t\tMTL_FAST_MATH = YES;
\t\t\t\tONLY_ACTIVE_ARCH = YES;
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = "DEBUG $(inherited)";
\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-Onone";"""

PROJECT_RELEASE = """\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tCLANG_ANALYZER_NONNULL = YES;
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\t\tCLANG_WARN_BOOL_CONVERSION = YES;
\t\t\t\tCLANG_WARN_DOCUMENTATION_COMMENTS = YES;
\t\t\t\tCLANG_WARN_EMPTY_BODY = YES;
\t\t\t\tCLANG_WARN_ENUM_CONVERSION = YES;
\t\t\t\tCLANG_WARN_INFINITE_RECURSION = YES;
\t\t\t\tCLANG_WARN_INT_CONVERSION = YES;
\t\t\t\tCLANG_WARN_UNREACHABLE_CODE = YES;
\t\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\t\tDEBUG_INFORMATION_FORMAT = "dwarf-with-dsym";
\t\t\t\tENABLE_NS_ASSERTIONS = NO;
\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\t\tGCC_C_LANGUAGE_STANDARD = gnu17;
\t\t\t\tGCC_NO_COMMON_BLOCKS = YES;
\t\t\t\tGCC_WARN_UNDECLARED_SELECTOR = YES;
\t\t\t\tGCC_WARN_UNINITIALIZED_AUTOS = YES;
\t\t\t\tGCC_WARN_UNUSED_FUNCTION = YES;
\t\t\t\tGCC_WARN_UNUSED_VARIABLE = YES;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 16.0;
\t\t\t\tMTL_ENABLE_DEBUG_INFO = NO;
\t\t\t\tMTL_FAST_MATH = YES;
\t\t\t\tSDKROOT = iphoneos;
\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;
\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-O";
\t\t\t\tVALIDATE_PRODUCT = YES;"""

TARGET_DEBUG = f"""\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = {BUILD_NUMBER};
\t\t\t\tENABLE_PREVIEWS = YES;
\t\t\t\tGENERATE_INFOPLIST_FILE = NO;
\t\t\t\tINFOPLIST_FILE = ValenFrench/Info.plist;
\t\t\t\tINFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents = YES;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (
\t\t\t\t\t"$(inherited)",
\t\t\t\t\t"@executable_path/Frameworks",
\t\t\t\t);
\t\t\t\tMARKETING_VERSION = {MARKETING_VERSION};
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = {BUNDLE_ID};
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = "DEBUG $(inherited)";
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\t\tSWIFT_STRICT_CONCURRENCY = minimal;
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";"""

TARGET_RELEASE = f"""\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = {BUILD_NUMBER};
\t\t\t\tENABLE_PREVIEWS = YES;
\t\t\t\tGENERATE_INFOPLIST_FILE = NO;
\t\t\t\tINFOPLIST_FILE = ValenFrench/Info.plist;
\t\t\t\tINFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents = YES;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (
\t\t\t\t\t"$(inherited)",
\t\t\t\t\t"@executable_path/Frameworks",
\t\t\t\t);
\t\t\t\tMARKETING_VERSION = {MARKETING_VERSION};
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = {BUNDLE_ID};
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\t\tSWIFT_STRICT_CONCURRENCY = minimal;
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tTARGETED_DEVICE_FAMILY = "1,2";"""

lines.append("/* Begin XCBuildConfiguration section */")
for name, settings in [("Debug", PROJECT_DEBUG), ("Release", PROJECT_RELEASE)]:
    lines.append(
        f"\t\t{oid('config', 'project', name)} /* {name} */ = {{\n"
        "\t\t\tisa = XCBuildConfiguration;\n"
        "\t\t\tbuildSettings = {\n"
        f"{settings}\n"
        "\t\t\t};\n"
        f"\t\t\tname = {name};\n"
        "\t\t};"
    )
for name, settings in [("Debug", TARGET_DEBUG), ("Release", TARGET_RELEASE)]:
    lines.append(
        f"\t\t{oid('config', 'target', name)} /* {name} */ = {{\n"
        "\t\t\tisa = XCBuildConfiguration;\n"
        "\t\t\tbuildSettings = {\n"
        f"{settings}\n"
        "\t\t\t};\n"
        f"\t\t\tname = {name};\n"
        "\t\t};"
    )
lines.append("/* End XCBuildConfiguration section */")
lines.append("")

lines.append("/* Begin XCConfigurationList section */")
lines.append(
    f"\t\t{oid('configlist', 'project')} /* Build configuration list for PBXProject \"ValenFrench\" */ = {{\n"
    "\t\t\tisa = XCConfigurationList;\n"
    "\t\t\tbuildConfigurations = (\n"
    f"\t\t\t\t{oid('config', 'project', 'Debug')} /* Debug */,\n"
    f"\t\t\t\t{oid('config', 'project', 'Release')} /* Release */,\n"
    "\t\t\t);\n"
    "\t\t\tdefaultConfigurationIsVisible = 0;\n"
    "\t\t\tdefaultConfigurationName = Release;\n"
    "\t\t};"
)
lines.append(
    f"\t\t{oid('configlist', 'target')} /* Build configuration list for PBXNativeTarget \"ValenFrench\" */ = {{\n"
    "\t\t\tisa = XCConfigurationList;\n"
    "\t\t\tbuildConfigurations = (\n"
    f"\t\t\t\t{oid('config', 'target', 'Debug')} /* Debug */,\n"
    f"\t\t\t\t{oid('config', 'target', 'Release')} /* Release */,\n"
    "\t\t\t);\n"
    "\t\t\tdefaultConfigurationIsVisible = 0;\n"
    "\t\t\tdefaultConfigurationName = Release;\n"
    "\t\t};"
)
lines.append("/* End XCConfigurationList section */")
lines.append("\t};")
lines.append(f"\trootObject = {oid('project')} /* Project object */;")
lines.append("}")
lines.append("")

target = IOS / "ValenFrench.xcodeproj" / "project.pbxproj"
target.write_text("\n".join(lines))
print(f"写入 {target.relative_to(ROOT)}：{len(sources)} 个 Swift，{len(resources)} 个资源")
