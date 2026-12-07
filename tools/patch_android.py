#!/usr/bin/env python3
"""Patches the generated android/app/build.gradle(.kts) for Bellora.

 * release signing from environment variables (GitHub Secrets) - nothing secret is ever written to disk
 * lint must not fail release builds
 * unit-test dependencies for the Kotlin tests

Works for both the Kotlin DSL and Groovy templates. If signing is requested
(BELLORA_SIGNING=1) and the template cannot be patched, it exits non-zero so a
debug-signed build can never be shipped by mistake.
"""
import os
import re
import sys

need_sign = os.environ.get("BELLORA_SIGNING") == "1"
kts_path = "android/app/build.gradle.kts"
groovy_path = "android/app/build.gradle"
path = kts_path if os.path.exists(kts_path) else groovy_path
if not os.path.exists(path):
    print("ERROR: no android/app/build.gradle(.kts) found")
    sys.exit(1)
kts = path.endswith(".kts")
src = open(path, encoding="utf-8").read()

if "bellora-patch" in src:
    print("already patched")
    sys.exit(0)

# 1) lint
m = re.search(r"android\s*\{", src)
if not m:
    print("ERROR: android block not found")
    sys.exit(1)
lint = ("\n    // bellora-patch: lint\n    lint {\n        abortOnError = false\n        checkReleaseBuilds = false\n    }\n"
        if kts else
        "\n    // bellora-patch: lint\n    lint {\n        abortOnError false\n        checkReleaseBuilds false\n    }\n")
src = src[:m.end()] + lint + src[m.end():]

# 2) signing
if kts:
    signing_block = '''    // bellora-patch: signing from environment (GitHub Secrets)
    signingConfigs {
        create("belloraRelease") {
            val ks = System.getenv("BELLORA_KEYSTORE")
            if (ks != null && ks.isNotEmpty()) {
                storeFile = file(ks)
                storeType = "pkcs12"
                storePassword = System.getenv("BELLORA_STORE_PASSWORD")
                keyAlias = System.getenv("BELLORA_KEY_ALIAS")
                keyPassword = System.getenv("BELLORA_KEY_PASSWORD")
            } else if (System.getenv("BELLORA_SIGNING") == "1") {
                throw GradleException("Release signing requested but BELLORA_KEYSTORE is missing")
            }
        }
    }
'''
    release_expr = 'signingConfig = if (!System.getenv("BELLORA_KEYSTORE").isNullOrEmpty()) signingConfigs.getByName("belloraRelease") else signingConfigs.getByName("debug")'
    pat = re.compile(r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)')
else:
    signing_block = '''    // bellora-patch: signing from environment (GitHub Secrets)
    signingConfigs {
        belloraRelease {
            def ks = System.getenv("BELLORA_KEYSTORE")
            if (ks != null && !ks.isEmpty()) {
                storeFile file(ks)
                storeType "pkcs12"
                storePassword System.getenv("BELLORA_STORE_PASSWORD")
                keyAlias System.getenv("BELLORA_KEY_ALIAS")
                keyPassword System.getenv("BELLORA_KEY_PASSWORD")
            } else if (System.getenv("BELLORA_SIGNING") == "1") {
                throw new GradleException("Release signing requested but BELLORA_KEYSTORE is missing")
            }
        }
    }
'''
    release_expr = 'signingConfig (System.getenv("BELLORA_KEYSTORE") ? signingConfigs.belloraRelease : signingConfigs.debug)'
    pat = re.compile(r'signingConfig\s+signingConfigs\.debug')

bt = re.search(r"\n\s*buildTypes\s*\{", src)
if bt and pat.search(src):
    src = src[:bt.start() + 1] + signing_block + src[bt.start() + 1:]
    src = pat.sub(release_expr, src, count=1)
    print("signing patched")
else:
    print("WARNING: release signing hook not found in template")
    if need_sign:
        print("ERROR: signing was requested but the template could not be patched")
        sys.exit(1)

# 3) Disable R8 and resource shrinking for reliable release startup.
bt = re.search(r"\bbuildTypes\s*\{", src)
if not bt:
    print("ERROR: buildTypes block not found")
    sys.exit(1)

release = re.search(r"\brelease\s*\{", src[bt.end():])
if not release:
    print("ERROR: release build type not found")
    sys.exit(1)

insert_at = bt.end() + release.end()
shrink = (
    "\\n        // bellora-patch: disable release shrinking\\n"
    "        isMinifyEnabled = false\\n"
    "        isShrinkResources = false\\n"
    if kts else
    "\\n        // bellora-patch: disable release shrinking\\n"
    "        minifyEnabled false\\n"
    "        shrinkResources false\\n"
)
src = src[:insert_at] + shrink + src[insert_at:]
print("Release R8 and resource shrinking disabled")

# 4) Play Store target API level (required for new submissions from 2026-08-31) (required for new submissions from 2026-08-31)
if kts:
    src, count = re.subn(r'targetSdk\s*=\s*flutter\.targetSdkVersion', 'targetSdk = 36', src, count=1)
else:
    src, count = re.subn(r'targetSdkVersion\s+flutter\.targetSdkVersion', 'targetSdkVersion 36', src, count=1)
if count != 1:
    print("ERROR: could not set targetSdk to API 36 in generated Android Gradle file")
    sys.exit(1)

# 4) unit-test dependencies
if kts:
    src += '\n// bellora-patch: tests\ndependencies {\n    testImplementation("junit:junit:4.13.2")\n    testImplementation("org.json:json:20231013")\n}\n'
else:
    src += "\n// bellora-patch: tests\ndependencies {\n    testImplementation 'junit:junit:4.13.2'\n    testImplementation 'org.json:json:20231013'\n}\n"

open(path, "w", encoding="utf-8").write(src)
print("patched", path)
