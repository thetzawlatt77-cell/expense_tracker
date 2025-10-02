# Amazon DRM Assets

This directory contains Amazon DRM-related assets for the expense tracker app.

## Important Note

**No authentication key is required for Amazon DRM!**

Unlike Google Play, Amazon DRM works differently:
- Amazon validates your app by **package name + developer account**
- The `LicensingService.verifyLicense()` talks directly with Amazon's servers
- No manual authentication key needs to be downloaded or managed

## How Amazon DRM Works

1. **Package Name Validation**: Amazon identifies your app by its package name (e.g., `com.cs.tzl.expense_tracker`)
2. **Developer Account**: Your Amazon Developer account is linked to the app
3. **Automatic Validation**: When `LicensingService.verifyLicense()` is called, Amazon automatically validates:
   - The app was installed via Amazon Appstore
   - The package name matches your developer account
   - The user has a valid license for the app

## Setup Requirements

1. **Enable DRM in Amazon Developer Console**:
   - Go to Apps & Services > My Apps
   - Select your app
   - Open App Submission tab
   - Set "Apply DRM" to ON
   - Save settings

2. **Ensure Package Name Matches**:
   - Your app's package name must match exactly in Amazon Developer Console
   - Current package name: `com.cs.tzl.expense_tracker`

## File Structure
```
assets/amazon_drm/
└── README.md (this file)
```

## Security Considerations
- No authentication keys to manage or secure
- Amazon handles all validation server-side
- Package name must match exactly between app and developer console
