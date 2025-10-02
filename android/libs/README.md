# Amazon Appstore SDK Integration

This directory contains the Amazon Appstore SDK files for DRM integration.

## Required Files

### 1. Download Amazon Appstore SDK
- Go to [Amazon Developer Portal](https://developer.amazon.com/)
- Navigate to "Appstore SDK" section
- Download the latest Android SDK (usually a .zip file)
- Extract the SDK files

### 2. Required JAR/AAR Files
Place the following files in this directory:

```
android/libs/
├── README.md (this file)
├── amazon-appstore-sdk-3.0.8.jar (already added)
└── (other Amazon SDK dependencies if needed)
```

### 3. Amazon SDK Files
- `amazon-appstore-sdk-3.0.8.jar` - Main Appstore SDK with DRM functionality ✅ **Already Added**
- `AmazonInAppPurchasing.jar` - In-app purchasing (if needed)
- `AmazonDeviceMessaging.jar` - Device messaging (if needed)

**Note**: The main Amazon Appstore SDK already includes DRM functionality, so no separate DRM JAR is needed.

## Integration Steps

### 1. Add JAR files to build.gradle
Add the following to `android/app/build.gradle.kts`:

```kotlin
dependencies {
    // Amazon SDK files
    implementation(files("libs/amazon-appstore-sdk-3.0.8.jar"))
    // Add other Amazon SDK files as needed
}
```

**Note**: The Amazon Appstore SDK already includes DRM functionality, so only one JAR file is needed.

### 2. Add ProGuard Rules
Add ProGuard rules to `android/app/proguard-rules.pro`:

```proguard
# Amazon SDK
-keep class com.amazon.** { *; }
-dontwarn com.amazon.**
```

### 3. Update AndroidManifest.xml
Ensure the following permissions are added (already done):

```xml
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE" />
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
```

## Important Notes

1. **SDK Version**: Use the latest version of Amazon Appstore SDK
2. **Compatibility**: Ensure SDK is compatible with your target Android API level
3. **Dependencies**: Some Amazon SDK files may have additional dependencies
4. **Testing**: Test thoroughly on Amazon Appstore installations

## Troubleshooting

- If you get "Class not found" errors, ensure the JAR file is properly added
- Check that ProGuard rules are correctly configured
- Verify that Amazon Appstore is installed on test devices
- Ensure package name matches exactly in Amazon Developer Console
- Verify DRM is enabled in Amazon Developer Console App Submission settings

## Documentation

- [Amazon Appstore SDK Documentation](https://developer.amazon.com/docs/in-app-purchasing/drm-android.html)
- [DRM Sample App](https://developer.amazon.com/docs/in-app-purchasing/drm-sample-app.html)
- [Amazon Developer Console](https://developer.amazon.com/)
