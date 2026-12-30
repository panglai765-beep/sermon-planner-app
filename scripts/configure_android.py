#!/usr/bin/env python3
"""Configures AndroidManifest.xml and Gradle desugaring for notifications & alarms."""
from pathlib import Path
import re

manifest_path = Path("android/app/src/main/AndroidManifest.xml")
if manifest_path.exists():
    m = manifest_path.read_text(encoding="utf-8")
    permissions = [
        '<uses-permission android:name="android.permission.INTERNET"/>',
        '<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>',
        '<uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM"/>',
        '<uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>',
        '<uses-permission android:name="android.permission.VIBRATE"/>',
        '<uses-permission android:name="android.permission.WAKE_LOCK"/>',
    ]
    missing_perms = [p for p in permissions if p not in m]
    if missing_perms:
        m = m.replace("<application", "\n    ".join(missing_perms) + "\n    <application", 1)

    m = re.sub(r'android:label="[^"]*"', 'android:label="ဒေသနာမှတ်စု"', m, count=1)

    receivers = '''
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
    '''
    if "ScheduledNotificationBootReceiver" not in m:
        m = m.replace("</application>", receivers + "\n    </application>", 1)

    manifest_path.write_text(m, encoding="utf-8")
    print("Patched AndroidManifest.xml")

gradle_groovy = Path("android/app/build.gradle")
gradle_kts = Path("android/app/build.gradle.kts")

if gradle_groovy.exists():
    g = gradle_groovy.read_text(encoding="utf-8")
    if "coreLibraryDesugaringEnabled" not in g:
        g = g.replace(
            "compileOptions {",
            "compileOptions {\n        coreLibraryDesugaringEnabled true",
            1,
        )
    if "multiDexEnabled" not in g:
        g = g.replace(
            "defaultConfig {",
            "defaultConfig {\n        multiDexEnabled true",
            1,
        )
    if "desugar_jdk_libs" not in g:
        if "dependencies {" in g:
            g = g.replace(
                "dependencies {",
                "dependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'",
                1,
            )
        else:
            g += "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'\n}\n"
    gradle_groovy.write_text(g, encoding="utf-8")
    print("Patched android/app/build.gradle")

if gradle_kts.exists():
    g = gradle_kts.read_text(encoding="utf-8")
    if "isCoreLibraryDesugaringEnabled" not in g:
        g = g.replace(
            "compileOptions {",
            "compileOptions {\n        isCoreLibraryDesugaringEnabled = true",
            1,
        )
    if "multiDexEnabled" not in g:
        g = g.replace(
            "defaultConfig {",
            "defaultConfig {\n        multiDexEnabled = true",
            1,
        )
    if "desugar_jdk_libs" not in g:
        if "dependencies {" in g:
            g = g.replace(
                "dependencies {",
                'dependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")',
                1,
            )
        else:
            g += '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
    gradle_kts.write_text(g, encoding="utf-8")
    print("Patched android/app/build.gradle.kts")
