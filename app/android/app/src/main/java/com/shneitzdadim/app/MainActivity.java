package com.shneitzdadim.app;

import android.os.Bundle;

import com.getcapacitor.BridgeActivity;

public class MainActivity extends BridgeActivity {
    @Override
    public void onCreate(Bundle savedInstanceState) {
        // app-local plugins: Google Play Billing (same JS API as the iOS Store plugin)
        registerPlugin(StorePlugin.class);
        super.onCreate(savedInstanceState);
    }
}
