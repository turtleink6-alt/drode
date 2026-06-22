package com.example.screencapdemo;

import android.app.Activity;
import android.graphics.Color;
import android.os.Bundle;
import android.view.Gravity;
import android.view.WindowManager;
import android.widget.LinearLayout;
import android.widget.TextView;

/**
 * A screen that displays "sensitive" data WITH FLAG_SECURE.
 * This is the remediated case: screenshots/screen recording are blocked by the
 * system and the recents/overview thumbnail is redacted.
 */
public class SecureActivity extends Activity {
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        // The single line that fixes the screen-capture exposure finding:
        getWindow().setFlags(
                WindowManager.LayoutParams.FLAG_SECURE,
                WindowManager.LayoutParams.FLAG_SECURE);

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setGravity(Gravity.CENTER);
        root.setBackgroundColor(Color.parseColor("#E8F5E9"));
        root.setPadding(48, 48, 48, 48);

        TextView title = new TextView(this);
        title.setText("SECURE SCREEN (FLAG_SECURE set)");
        title.setTextSize(20f);
        title.setTextColor(Color.parseColor("#1B5E20"));
        title.setGravity(Gravity.CENTER);

        TextView secret = new TextView(this);
        secret.setText("Sensitive data: SSN 123-45-6789\nOTP: 884211");
        secret.setTextSize(18f);
        secret.setTextColor(Color.parseColor("#212121"));
        secret.setGravity(Gravity.CENTER);
        secret.setPadding(0, 48, 0, 48);

        root.addView(title);
        root.addView(secret);
        setContentView(root);
    }
}
