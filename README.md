# Inttegro React Native

[API reference](https://react-native.inttegro.dev/v0.7.1/) ·
[Studio guide](https://studio.inttegro.dev/mobile/react-native)

Typed React Native facade for Inttegro's native payment sheet. The sheet offers
eligible Mobile Money, cards, and local payment methods. Apple Pay or Google Pay
appears first when supported. Mobile Money collects GHS and shows a quote for a
foreign invoice. Customers enter card details inside the sheet. Other methods
can open a native form. A bank may require an app switch or redirect. The
SDK checks the Order before reporting success.

## Install

Run `npm install @inttegro/react-native@0.7.1` in a New Architecture app.
Rebuild the app after configuring the native dependencies.

### iOS

Use Xcode 26 or later and set the deployment target to iOS 16 or later in
Xcode and in `ios/Podfile`. Add the following line
inside the app target in the Podfile, then run `pod install` in `ios`.

```ruby
pod 'Inttegro', :git => 'https://github.com/inttegro/inttegro-sdk-ios.git', :tag => 'v0.5.1'
```

### Android

Use Android API 26 or later and compile against API 37. Extract the
[signed native Maven repository](https://github.com/inttegro/inttegro-sdk-android/releases/download/v0.5.1/inttegro-android-0.5.1-maven.zip)
into `android/` so it contains `android/inttegro-maven/com/inttegro/`.
Verify the download against the [release checksums](https://github.com/inttegro/inttegro-sdk-android/releases/download/v0.5.1/SHA256SUMS).

Add the following to `android/build.gradle`. Keep Google and Maven Central enabled.

```groovy
allprojects {
  repositories {
    maven {
      url = rootProject.file("inttegro-maven").toURI()
      content { includeGroup("com.inttegro") }
    }
  }
}
```

## Present checkout

```ts
import { addPaymentSheetEventListener } from '@inttegro/react-native/events';
import {
  initializePaymentSheet,
  presentPaymentSheet,
} from '@inttegro/react-native/payment-sheet';

// Your backend must create and finalize the Order before this handoff.
const { orderId } = await merchantBackend.createCheckoutOrder(cart);

const lifecycleSubscription = addPaymentSheetEventListener((event) => {
  switch (event.type) {
    case 'presented':
      onPaymentFlowStarted();
      break;
    case 'paymentAttemptStarted':
      onPaymentAttemptStarted();
      break;
    case 'paymentAttemptFailed':
      // Recoverable: the customer can retry without leaving the native sheet.
      onPaymentAttemptFailed({
        order: event.order,
        failure: event.failure,
      });
      break;
    case 'paymentActionRequired':
      onPaymentActionRequired({ order: event.order, action: event.action });
      break;
  }
});

await initializePaymentSheet({
  orderId,
  title: 'Complete contribution',
  returnURL: 'merchant-app://inttegro-return',
  appearance: { theme: 'system' },
  telemetry: activeTraceContext, // Optional { traceparent, tracestate }.
  features: {
    showLineItems: true,
    showInvoiceDownload: true,
    showReceiptDownload: true,
    allowPaymentMethodChange: false,
  },
});

try {
  const result = await presentPaymentSheet();

  switch (result.type) {
    case 'completed':
      onPaymentCompleted({ order: result.order });
      await merchantBackend.verifyOrderPayment(result.order.id);
      break;
    case 'canceled':
      onPaymentCanceled();
      if (result.order) preserveCheckoutContext(result.order.id);
      break;
    case 'failed':
      onPaymentSheetFailed(result.failure);
      break;
  }
} finally {
  lifecycleSubscription.remove();
}
```

For a Buy link, initialize with the client-safe Purchase Intent instead of a
finalized Order:

```ts
await initializePaymentSheet({ purchaseIntentId: buyLink.purchaseIntentId });
```

The native sheet retrieves the Buy-link choices and lets the payer choose the
product variant, quantity, customer details, and—when supported—amount. It
prepares the Order on Continue to resolve available payment methods. The
payer then chooses a method and authorizes payment. Supply
exactly one of `orderId` or `purchaseIntentId`.

The root import remains supported. Applications that prefer responsibility-based
modules can import the same APIs without pulling unrelated names into a file:

```ts
import {
  initializePaymentSheet,
  presentPaymentSheet,
} from '@inttegro/react-native/payment-sheet';
import { addPaymentSheetEventListener } from '@inttegro/react-native/events';
import {
  addPaymentSheetTelemetryListener,
} from '@inttegro/react-native/telemetry';
```

These are package entry points, not separate native implementations. They stay
on one version and delegate to the same iOS or Android state machine.

All feature flags are optional. Line items and post-payment downloads are off
by default; changing an attached payment method remains allowed by default.
When line items are enabled, the Order summary still starts collapsed. Opening
it expands the native sheet as the items are revealed.
Invoice and receipt actions appear only when Checkout returns the corresponding
document link after payment succeeds. Disabling payment-method changes does not
block collection when the Order has no attached method.

Finalizing an Order seals its amount and activates checkout; it does not mean
the payment has completed. Treat the immediate `completed` result as client UI
state. Verify the owner-scoped Order from your backend before fulfillment.

The TurboModule exchanges versioned JSON with the native iOS and Android
artifacts. The native implementations own presentation, accessibility,
authentication, payment collection, and lifecycle state; JavaScript only
validates the public input and decodes the result.

`addPaymentSheetEventListener` receives typed application-facing lifecycle
events. A failed attempt is recoverable and does not resolve the presentation;
the terminal `PaymentSheetResult` drives completion, cancellation, and
sheet-failure behavior.

Use `addPaymentSheetTelemetryListener` separately for ordered Checkout network
diagnostics. Inttegro does not install or own an exporter: the host decides
whether to translate them into spans, logs, or other signals. Events contain
bounded status and correlation metadata, never Order or Payment IDs, customer
or payer data, payment-method details, request or response bodies, redirect
URLs, or raw error messages. `flowId` and `requestId` should not be used as
metric labels. Subscribe before presenting the sheet so the first event is not
missed.

If Checkout returns `503` with a valid `Retry-After` delay, the native SDK
retries an idempotent payment request or a credentials read once. Retrying
a read never resubmits the payment. Transport-only request identifiers
and retry timing remain in diagnostic telemetry; public lifecycle failures
carry only a stable code, safe message, and recoverability flag.

The package includes a Codegen-compatible TurboModule that delegates to the
same native `Inttegro` artifacts used by the Flutter SDK. CocoaPods links the
iOS artifact through `InttegroReactNative.podspec`, while Gradle resolves
`com.inttegro:inttegro-android:0.5.1`.

## Native payment sheet preview

The iOS test payment shows card entry and a 3D Secure challenge for a direct
merchant. The Android example shows a completed Merchant of Record test payment.

<table>
  <tr>
    <td><img src="https://studio.inttegro.dev/img/sdk/mobile/payment-sheet-ios-card.png" alt="iOS card entry for a €12.50 direct payment" width="220"></td>
    <td><img src="https://studio.inttegro.dev/img/sdk/mobile/payment-sheet-ios-3ds.png" alt="iOS 3D Secure test challenge asking for a one-time code" width="220"></td>
    <td><img src="https://studio.inttegro.dev/img/sdk/mobile/payment-sheet-android-paid.png" alt="The Android sheet confirms payment of EUR 12.50 to Inttegro MoR" width="220"></td>
  </tr>
</table>

See [the chooser and Mobile Money quote](https://studio.inttegro.dev/mobile#how-customers-choose-a-payment-method)
and the [platform galleries](https://studio.inttegro.dev/mobile/react-native#native-payment-sheet).

## Native checkout setup

Rebuild the host app after installing the SDK. The native payment sheet
handles payment details and authentication for both direct and Merchant of
Record payments.

- **iOS** — Register the URL scheme `inttegro-<lowercase-bundle-id>` in URL Types.
  Forward incoming app or scene URLs to `[InttegroModule handleStripeReturn:url]` before passing them to React Native Linking.
  For Apple Pay, enable the capability, configure the merchant ID with Stripe
  and set `InttegroApplePayMerchantID` and `InttegroMerchantCountryCode` in
  `Info.plist`.
- **Android** — For Google Pay, set the application metadata
  `com.inttegro.payments.MERCHANT_COUNTRY_CODE` in AndroidManifest.xml.
  Both wallets use the merchant’s two-letter uppercase country code.
  Wallet visibility also depends on the device and the Order.

## Requirements

- React Native 0.82 or later with the New Architecture enabled
- iOS 16 or later
- Android API 26 or later

Install the package and rebuild the native application so Codegen and native
autolinking can run. Expo applications need a development build; Expo Go cannot
load this native module. If the app has not been rebuilt, calling the facade
produces a linking error without preventing the host app from starting.
