# Get started with Checkout

Create and finalize an Order on your backend, hand its public ID to React
Native, and present Inttegro's native payment sheet.

Follow the [native installation steps](https://github.com/inttegro/inttegro-sdk-react-native/blob/v0.7.1/README.md#install) before building the app.

## Choose an entry point

Use responsibility-based imports for new integrations:

```ts
import {
  initializePaymentSheet,
  presentPaymentSheet,
} from '@inttegro/react-native/payment-sheet';
import type { PaymentSheetConfiguration } from '@inttegro/react-native/types';
```

The root `@inttegro/react-native` import remains supported. Focused entry points
organize the generated reference and application imports; they delegate to the
same native module and do not create competing payment implementations.

## Create configuration

Your backend owns merchant authentication and Order creation. The application
supplies only the public Order ID and client-owned presentation options.
Merchant identity, amount, currency, line items, saved methods, and shipping
details come from Checkout.

```ts
const configuration: PaymentSheetConfiguration = {
  orderId: checkout.orderId,
  returnURL: 'merchant-app://inttegro-return',
  appearance: { primaryColor: '#0C4A3E' },
  features: {
    showLineItems: true,
    showInvoiceDownload: true,
    showReceiptDownload: true,
  },
};

await initializePaymentSheet(configuration);
```

Initialization validates the bridge payload without retrieving Checkout or
starting payment. Call it again when the Order ID or presentation options
change. Never place an Inttegro merchant API key in a mobile application.

### Start from a Buy link

If your backend returns a Buy link, pass its public Purchase Intent ID instead:

```ts
await initializePaymentSheet({
  purchaseIntentId: buyLink.purchaseIntentId,
  returnURL: 'merchant-app://inttegro-return',
});
```

Supply exactly one reference. On **Continue**, the SDK prepares a finalized
Order from the payer's product, quantity, customer details and any selected
amount. The price sets the allowed range. Suggested amounts are shortcuts.
The Order can remain unpaid if the customer leaves before **Pay**.

## Choose a payment method

The native sheet shows a ready device wallet
first, then the preferred and local methods. If they match, the second slot
shows the next eligible method. In Ghana, Mobile Money precedes Card.
**More payment methods** reveals the remaining choices.

For a foreign invoice, the customer reviews the GHS debit before approving
Mobile Money. The invoice keeps its original currency. Customers enter card
details in the sheet or use the native form for another eligible method.
Their bank may require 3D Secure or a redirect. The SDK checks the Order
when the customer returns. Keep payment details and authentication data
inside the native SDK.

See the [payment sheet screenshots](../README.md#native-payment-sheet-preview)
and [wallet and return setup](../README.md#native-checkout-setup).

Enabling `showLineItems` offers an Order summary without opening it for the
payer. If they choose to view the items, the native sheet expands to its
full-height detent as the summary is revealed.

## Present and interpret the result

```ts
const result = await presentPaymentSheet();

switch (result.type) {
  case 'completed':
    await merchantBackend.verifyAndFulfillOrder(result.order.id);
    break;
  case 'canceled':
    restoreCheckoutControls();
    if (result.order) preserveCheckoutContext(result.order.id);
    break;
  case 'failed':
    recordTerminalFailure(result.failure.code);
    showPaymentUnavailable();
    break;
}
```

Recoverable collection failures remain inside the native sheet and do not
resolve the promise. Even a completed result is client experience state: the
merchant backend must retrieve the owner-scoped Order and verify successful
payment before fulfillment.

## Rebuild the native application

The package contains native iOS and Android modules. Rebuild after installation
so React Native Codegen and autolinking can run. Expo applications need a
development build; Expo Go cannot load the custom native module.
