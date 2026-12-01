package com.shneitzdadim.app;

import com.android.billingclient.api.BillingClient;
import com.android.billingclient.api.BillingClientStateListener;
import com.android.billingclient.api.BillingFlowParams;
import com.android.billingclient.api.BillingResult;
import com.android.billingclient.api.ConsumeParams;
import com.android.billingclient.api.PendingPurchasesParams;
import com.android.billingclient.api.ProductDetails;
import com.android.billingclient.api.Purchase;
import com.android.billingclient.api.QueryProductDetailsParams;
import com.android.billingclient.api.QueryPurchasesParams;
import com.getcapacitor.JSArray;
import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

/**
 * Google Play Billing, with the same JS interface as the iOS Store plugin:
 * window.Capacitor.Plugins.Store.{products, purchase, finish, unfinished}
 *
 * Purchases are never consumed here on purchase: the web app sends the purchase token to the
 * pay-google edge function, which verifies it with Google, delivers it to the wedding and consumes it.
 * finish() consumes it again from the device (harmless if the server already did), and unfinished()
 * returns paid purchases that were not consumed yet, so they are delivered on the next start.
 */
@CapacitorPlugin(name = "Store")
public class StorePlugin extends Plugin {
    private BillingClient billing;
    private PluginCall pendingPurchase;

    @Override
    public void load() {
        billing = BillingClient.newBuilder(getContext())
            .setListener((result, purchases) -> onPurchases(result, purchases))
            .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
            .enableAutoServiceReconnection()
            .build();
    }

    private interface Ready { void run(); }

    private void whenReady(PluginCall call, Ready r) {
        if (billing.isReady()) { r.run(); return; }
        billing.startConnection(new BillingClientStateListener() {
            @Override public void onBillingSetupFinished(BillingResult res) {
                if (res.getResponseCode() == BillingClient.BillingResponseCode.OK) r.run();
                else call.reject("billing unavailable: " + res.getDebugMessage());
            }
            @Override public void onBillingServiceDisconnected() { /* reconnects automatically */ }
        });
    }

    private void queryDetails(List<String> ids, PluginCall call, java.util.function.Consumer<List<ProductDetails>> done) {
        List<QueryProductDetailsParams.Product> list = new ArrayList<>();
        for (String id : ids) {
            list.add(QueryProductDetailsParams.Product.newBuilder().setProductId(id).setProductType(BillingClient.ProductType.INAPP).build());
        }
        billing.queryProductDetailsAsync(QueryProductDetailsParams.newBuilder().setProductList(list).build(), (res, details) -> {
            if (res.getResponseCode() != BillingClient.BillingResponseCode.OK) {
                call.reject("could not load products: " + res.getDebugMessage());
                return;
            }
            done.accept(details.getProductDetailsList());
        });
    }

    @PluginMethod
    public void products(PluginCall call) {
        List<String> ids = new ArrayList<>();
        try {
            JSArray arr = call.getArray("ids");
            if (arr != null) for (Object o : arr.toList()) if (o instanceof String) ids.add((String) o);
        } catch (Exception ignored) { }
        if (ids.isEmpty()) { call.reject("ids must be a non-empty array of product ids"); return; }
        whenReady(call, () -> queryDetails(ids, call, details -> {
            JSArray out = new JSArray();
            for (ProductDetails p : details) {
                ProductDetails.OneTimePurchaseOfferDetails o = p.getOneTimePurchaseOfferDetails();
                JSObject j = new JSObject();
                j.put("id", p.getProductId());
                j.put("title", p.getName());
                j.put("description", p.getDescription());
                if (o != null) {
                    j.put("price", o.getFormattedPrice());
                    j.put("priceValue", o.getPriceAmountMicros() / 1_000_000.0);
                }
                out.put(j);
            }
            JSObject r = new JSObject();
            r.put("products", out);
            call.resolve(r);
        }));
    }

    @PluginMethod
    public void purchase(PluginCall call) {
        String id = call.getString("id");
        String account = call.getString("accountToken");
        if (id == null || id.isEmpty()) { call.reject("id is required"); return; }
        if (pendingPurchase != null) { call.reject("another purchase is in progress"); return; }
        whenReady(call, () -> queryDetails(Collections.singletonList(id), call, details -> {
            if (details.isEmpty()) { call.reject("product not found: " + id); return; }
            BillingFlowParams.Builder b = BillingFlowParams.newBuilder()
                .setProductDetailsParamsList(Collections.singletonList(
                    BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(details.get(0)).build()));
            if (account != null && !account.isEmpty()) b.setObfuscatedAccountId(account);
            call.setKeepAlive(true);
            pendingPurchase = call;
            getActivity().runOnUiThread(() -> {
                BillingResult r = billing.launchBillingFlow(getActivity(), b.build());
                if (r.getResponseCode() != BillingClient.BillingResponseCode.OK) {
                    PluginCall c = pendingPurchase; pendingPurchase = null;
                    if (c != null) { c.setKeepAlive(false); c.reject("purchase failed: " + r.getDebugMessage()); }
                }
            });
        }));
    }

    private void onPurchases(BillingResult result, List<Purchase> purchases) {
        PluginCall call = pendingPurchase;
        pendingPurchase = null;
        if (call == null) return; // a late or out-of-app purchase: unfinished() picks it up on the next start
        call.setKeepAlive(false);
        int code = result.getResponseCode();
        if (code == BillingClient.BillingResponseCode.USER_CANCELED) {
            JSObject r = new JSObject(); r.put("status", "cancelled"); call.resolve(r); return;
        }
        if (code != BillingClient.BillingResponseCode.OK || purchases == null || purchases.isEmpty()) {
            call.reject("purchase failed: " + result.getDebugMessage());
            return;
        }
        Purchase p = purchases.get(0);
        JSObject r = new JSObject();
        if (p.getPurchaseState() == Purchase.PurchaseState.PENDING) { r.put("status", "pending"); call.resolve(r); return; }
        r.put("status", "purchased");
        r.put("purchaseToken", p.getPurchaseToken());
        r.put("transactionId", p.getPurchaseToken());
        r.put("productId", p.getProducts().isEmpty() ? "" : p.getProducts().get(0));
        call.resolve(r);
    }

    @PluginMethod
    public void finish(PluginCall call) {
        String token = call.getString("transactionId");
        if (token == null || token.isEmpty()) { call.reject("transactionId is required"); return; }
        whenReady(call, () -> billing.consumeAsync(ConsumeParams.newBuilder().setPurchaseToken(token).build(), (res, t) -> {
            JSObject r = new JSObject();
            r.put("finished", res.getResponseCode() == BillingClient.BillingResponseCode.OK);
            call.resolve(r);
        }));
    }

    @PluginMethod
    public void unfinished(PluginCall call) {
        whenReady(call, () -> billing.queryPurchasesAsync(
            QueryPurchasesParams.newBuilder().setProductType(BillingClient.ProductType.INAPP).build(), (res, list) -> {
                JSArray items = new JSArray();
                if (res.getResponseCode() == BillingClient.BillingResponseCode.OK && list != null) {
                    for (Purchase p : list) {
                        if (p.getPurchaseState() != Purchase.PurchaseState.PURCHASED) continue;
                        JSObject j = new JSObject();
                        j.put("purchaseToken", p.getPurchaseToken());
                        j.put("transactionId", p.getPurchaseToken());
                        j.put("productId", p.getProducts().isEmpty() ? "" : p.getProducts().get(0));
                        String acct = p.getAccountIdentifiers() != null ? p.getAccountIdentifiers().getObfuscatedAccountId() : null;
                        j.put("accountToken", acct == null ? "" : acct);
                        items.put(j);
                    }
                }
                JSObject r = new JSObject();
                r.put("items", items);
                call.resolve(r);
            }));
    }
}
