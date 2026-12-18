#!/usr/bin/env python3
"""Writes FlagGlass.xcodeproj from the files in Sources, Tests, Config and Resources.

Xcode is what builds the App Store version. Run this again after adding, removing
or renaming a Swift file or a localization:

    python3 scripts/generate_xcodeproj.py

The project has three targets, mirroring Package.swift: the FlagGlass app, the
FlagGlassKit static library it links, and the FlagGlassKitTests unit tests.
Object IDs are derived from file paths, so running it twice gives the same file.
"""
import hashlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PROJECT_NAME = "FlagGlass"
BUNDLE_ID = "io.github.kakuhiro.FlagGlass"
OBJECTS: dict[str, tuple[str, dict]] = {}


def uid(key: str) -> str:
    return hashlib.sha256(key.encode()).hexdigest()[:24].upper()


def add(key: str, isa: str, comment: str = "", **fields) -> str:
    OBJECTS[uid(key)] = (comment or isa, {"isa": isa, **fields})
    return uid(key)


def quote(text: str) -> str:
    if text and all(c.isascii() and (c.isalnum() or c in "._/") for c in text):
        return text
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


def render(value, depth: int) -> str:
    pad = "\t" * depth
    if isinstance(value, dict):
        body = "".join(f"{pad}\t{quote(k)} = {render(v, depth + 1)};\n" for k, v in value.items())
        return "{\n" + body + pad + "}"
    if isinstance(value, list):
        return "(\n" + "".join(f"{pad}\t{render(v, depth + 1)},\n" for v in value) + pad + ")"
    text = quote(str(value))
    return f"{text} /* {OBJECTS[value][0]} */" if value in OBJECTS else text


FILE_TYPES = {
    ".swift": "sourcecode.swift",
    ".plist": "text.plist.xml",
    ".entitlements": "text.plist.entitlements",
}


def file_reference(path: Path, file_type: str) -> str:
    relative = path.relative_to(ROOT).as_posix()
    return add(f"file:{relative}", "PBXFileReference", path.name,
               lastKnownFileType=file_type, path=path.name, sourceTree="<group>")


def add_tree(directory: Path) -> tuple[str, list[Path]]:
    """Adds a folder as a group, with the files of known types inside it."""
    children, files = [], []
    for entry in sorted(directory.iterdir()):
        if entry.is_dir():
            group, nested = add_tree(entry)
            children.append(group)
            files += nested
        elif entry.suffix in FILE_TYPES:
            children.append(file_reference(entry, FILE_TYPES[entry.suffix]))
            files.append(entry)
    relative = directory.relative_to(ROOT).as_posix()
    group = add(f"group:{relative}", "PBXGroup", directory.name,
                children=children, path=directory.name, sourceTree="<group>")
    return group, files


def add_resources() -> tuple[str, list[tuple[str, str]]]:
    """The Resources group: the asset catalog, Localizable.strings in every language, and
    the sandbox migration list. Returns the group and the (reference, name) pairs to copy."""
    directory = ROOT / "Resources"
    assets = add("file:Resources/Assets.xcassets", "PBXFileReference", "Assets.xcassets",
                 lastKnownFileType="folder.assetcatalog", path="Assets.xcassets", sourceTree="<group>")
    regions = sorted(p.parent.stem for p in directory.glob("*.lproj/Localizable.strings"))
    variants = [
        add(f"file:Resources/{region}.lproj/Localizable.strings", "PBXFileReference", region,
            lastKnownFileType="text.plist.strings", name=region,
            path=f"{region}.lproj/Localizable.strings", sourceTree="<group>")
        for region in regions
    ]
    strings = add("variant:Resources/Localizable.strings", "PBXVariantGroup", "Localizable.strings",
                  children=variants, name="Localizable.strings", sourceTree="<group>")
    migration = file_reference(directory / "container-migration.plist", "text.plist.xml")
    group = add("group:Resources", "PBXGroup", "Resources",
                children=[assets, strings, migration], path="Resources", sourceTree="<group>")
    copied = [(assets, "Assets.xcassets"), (strings, "Localizable.strings"),
              (migration, "container-migration.plist")]
    return group, copied


def build_file(target: str, reference: str, name: str, phase: str) -> str:
    return add(f"build:{target}:{reference}", "PBXBuildFile", f"{name} in {phase}", fileRef=reference)


def phase(target: str, kind: str, entries: list[str]) -> str:
    return add(f"phase:{target}:{kind}", f"PBX{kind}BuildPhase", kind,
               buildActionMask="2147483647", files=entries, runOnlyForDeploymentPostprocessing="0")


def configurations(owner: str, common: dict, debug: dict | None = None, release: dict | None = None) -> str:
    ids = [
        add(f"config:{owner}:{name}", "XCBuildConfiguration", name,
            buildSettings=dict(sorted({**common, **(extra or {})}.items())), name=name)
        for name, extra in (("Debug", debug), ("Release", release))
    ]
    return add(f"configs:{owner}", "XCConfigurationList", f"Build configuration list for {owner}",
               buildConfigurations=ids, defaultConfigurationIsVisible="0", defaultConfigurationName="Release")


PROJECT = uid("project")


def target(name: str, product_type: str, product: str, product_file_type: str, sources: list[Path],
           settings: dict, libraries: list[str] = (), resources: list[tuple[str, str]] = (),
           depends_on: list[str] = ()) -> str:
    product_ref = add(f"product:{name}", "PBXFileReference", product,
                      explicitFileType=product_file_type, includeInIndex="0", path=product,
                      sourceTree="BUILT_PRODUCTS_DIR")
    dependencies = []
    for other in depends_on:
        proxy = add(f"proxy:{name}:{other}", "PBXContainerItemProxy",
                    containerPortal=PROJECT, proxyType="1",
                    remoteGlobalIDString=uid(f"target:{other}"), remoteInfo=other)
        dependencies.append(add(f"dependency:{name}:{other}", "PBXTargetDependency",
                                target=uid(f"target:{other}"), targetProxy=proxy))
    swift = [p for p in sources if p.suffix == ".swift"]
    phases = [
        phase(name, "Sources", [
            build_file(name, uid(f"file:{p.relative_to(ROOT).as_posix()}"), p.name, "Sources") for p in swift]),
        phase(name, "Frameworks", [
            build_file(name, uid(f"product:{lib}"), f"lib{lib}.a", "Frameworks") for lib in libraries]),
    ]
    if resources:
        phases.append(phase(name, "Resources", [
            build_file(name, reference, file_name, "Resources") for reference, file_name in resources]))
    add(f"target:{name}", "PBXNativeTarget", name,
        buildConfigurationList=configurations(name, settings), buildPhases=phases, buildRules=[],
        dependencies=dependencies, name=name, productName=name, productReference=product_ref,
        productType=product_type)
    return uid(f"target:{name}")


def main() -> None:
    kit_group, kit_files = add_tree(ROOT / "Sources/FlagGlassKit")
    app_group, app_files = add_tree(ROOT / "Sources/FlagGlass")
    test_group, test_files = add_tree(ROOT / "Tests/FlagGlassKitTests")
    config_group, _ = add_tree(ROOT / "Config")
    resources_group, resources = add_resources()

    targets = [
        target(PROJECT_NAME, "com.apple.product-type.application", "FlagGlass.app", "wrapper.application",
               app_files, {
                   "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
                   "CODE_SIGN_ENTITLEMENTS": "Config/FlagGlass.entitlements",
                   "CODE_SIGN_STYLE": "Automatic",
                   "COMBINE_HIDPI_IMAGES": "YES",
                   "CURRENT_PROJECT_VERSION": "1",
                   "DEAD_CODE_STRIPPING": "YES",
                   "ENABLE_HARDENED_RUNTIME": "YES",
                   "GENERATE_INFOPLIST_FILE": "NO",
                   "INFOPLIST_FILE": "Config/Info.plist",
                   "LD_RUNPATH_SEARCH_PATHS": ["$(inherited)", "@executable_path/../Frameworks"],
                   "MARKETING_VERSION": "1.0.0",
                   "PRODUCT_BUNDLE_IDENTIFIER": BUNDLE_ID,
                   "PRODUCT_NAME": "$(TARGET_NAME)",
               }, libraries=["FlagGlassKit"], resources=resources, depends_on=["FlagGlassKit"]),
        target("FlagGlassKit", "com.apple.product-type.library.static", "libFlagGlassKit.a", "archive.ar",
               kit_files, {
                   "CODE_SIGN_STYLE": "Automatic",
                   "EXECUTABLE_PREFIX": "lib",
                   "PRODUCT_NAME": "$(TARGET_NAME)",
                   "SKIP_INSTALL": "YES",
               }),
        target("FlagGlassKitTests", "com.apple.product-type.bundle.unit-test", "FlagGlassKitTests.xctest",
               "wrapper.cfbundle", test_files, {
                   "CODE_SIGN_STYLE": "Automatic",
                   "CURRENT_PROJECT_VERSION": "1",
                   "GENERATE_INFOPLIST_FILE": "YES",
                   "MARKETING_VERSION": "1.0",
                   "PRODUCT_BUNDLE_IDENTIFIER": f"{BUNDLE_ID}.Tests",
                   "PRODUCT_NAME": "$(TARGET_NAME)",
               }, libraries=["FlagGlassKit"], depends_on=["FlagGlassKit"]),
    ]

    products = add("group:products", "PBXGroup", "Products", name="Products", sourceTree="<group>",
                   children=[uid(f"product:{n}") for n in (PROJECT_NAME, "FlagGlassKit", "FlagGlassKitTests")])
    sources = add("group:sources", "PBXGroup", "Sources", path="Sources", sourceTree="<group>",
                  children=[app_group, kit_group])
    tests = add("group:tests", "PBXGroup", "Tests", path="Tests", sourceTree="<group>", children=[test_group])
    main_group = add("group:main", "PBXGroup", PROJECT_NAME, sourceTree="<group>",
                     children=[sources, tests, config_group, resources_group, products])

    common = {
        "ALWAYS_SEARCH_USER_PATHS": "NO",
        "CLANG_ENABLE_MODULES": "YES",
        "ENABLE_STRICT_OBJC_MSGSEND": "YES",
        "ENABLE_USER_SCRIPT_SANDBOXING": "YES",
        "MACOSX_DEPLOYMENT_TARGET": "14.0",
        "SDKROOT": "macosx",
        "SWIFT_VERSION": "6.0",
    }
    add("project", "PBXProject", "Project object",
        attributes={"BuildIndependentTargetsInParallel": "1", "LastSwiftUpdateCheck": "2600",
                    "LastUpgradeCheck": "2600"},
        buildConfigurationList=configurations(
            "Project", common,
            debug={"DEBUG_INFORMATION_FORMAT": "dwarf", "ENABLE_TESTABILITY": "YES", "ONLY_ACTIVE_ARCH": "YES",
                   "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG", "SWIFT_OPTIMIZATION_LEVEL": "-Onone"},
            release={"DEBUG_INFORMATION_FORMAT": "dwarf-with-dsym", "SWIFT_COMPILATION_MODE": "wholemodule"}),
        compatibilityVersion="Xcode 14.0", developmentRegion="en", hasScannedForEncodings="0",
        knownRegions=["en", "ja", "Base"], mainGroup=main_group, productRefGroup=products,
        projectDirPath="", projectRoot="", targets=targets)

    project_dir = ROOT / f"{PROJECT_NAME}.xcodeproj"
    schemes = project_dir / "xcshareddata/xcschemes"
    schemes.mkdir(parents=True, exist_ok=True)

    sections: dict[str, list[str]] = {}
    for key, (comment, fields) in OBJECTS.items():
        sections.setdefault(fields["isa"], []).append(f"\t\t{key} /* {comment} */ = {render(fields, 2)};\n")
    body = "".join(
        f"\n/* Begin {isa} section */\n{''.join(sorted(entries))}/* End {isa} section */\n"
        for isa, entries in sorted(sections.items()))
    (project_dir / "project.pbxproj").write_text(
        "// !$*UTF8*$!\n{\n\tarchiveVersion = 1;\n\tclasses = {\n\t};\n\tobjectVersion = 56;\n"
        f"\tobjects = {{\n{body}\t}};\n\trootObject = {PROJECT} /* Project object */;\n}}\n",
        encoding="utf-8")

    def reference(name: str, product: str) -> str:
        return (f'<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{uid(f"target:{name}")}" '
                f'BuildableName="{product}" BlueprintName="{name}" '
                f'ReferencedContainer="container:{PROJECT_NAME}.xcodeproj"/>')

    app = reference(PROJECT_NAME, "FlagGlass.app")
    (schemes / f"{PROJECT_NAME}.xcscheme").write_text(f"""<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="2600" version="1.7">
   <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES">
      <BuildActionEntries>
         <BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">
            {app}
         </BuildActionEntry>
      </BuildActionEntries>
   </BuildAction>
   <TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES">
      <Testables>
         <TestableReference skipped="NO">
            {reference("FlagGlassKitTests", "FlagGlassKitTests.xctest")}
         </TestableReference>
      </Testables>
   </TestAction>
   <LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" launchStyle="0" useCustomWorkingDirectory="NO" ignoresPersistentStateOnLaunch="NO" debugDocumentVersioning="YES" allowLocationSimulation="YES">
      <BuildableProductRunnable runnableDebuggingMode="0">
         {app}
      </BuildableProductRunnable>
   </LaunchAction>
   <ProfileAction buildConfiguration="Release" shouldUseLaunchSchemeArgsEnv="YES" useCustomWorkingDirectory="NO" debugDocumentVersioning="YES">
      <BuildableProductRunnable runnableDebuggingMode="0">
         {app}
      </BuildableProductRunnable>
   </ProfileAction>
   <AnalyzeAction buildConfiguration="Debug"/>
   <ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>
""", encoding="utf-8")
    print(f"Wrote {project_dir.name} ({len(OBJECTS)} objects)")


if __name__ == "__main__":
    main()
