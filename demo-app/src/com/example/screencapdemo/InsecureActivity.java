package com.example.screencapdemo;

import android.app.Activity;
import android.content.Intent;
import android.graphics.Color;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.TextView;

/**
 * A screen that displays "sensitive" data WITHOUT FLAG_SECURE.
 * This represents the vulnerable case: the screen can be screenshotted, screen
 * recorded, and appears in the recents/overview thumbnail.
 */
public class InsecureActivity extends Activity {
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setGravity(Gravity.CENTER);
        root.setBackgroundColor(Color.parseColor("#FFF3E0"));
        root.setPadding(48, 48, 48, 48);

        TextView title = new TextView(this);
        title.setText("INSECURE SCREEN (no FLAG_SECURE)");
        title.setTextSize(20f);
        title.setTextColor(Color.parseColor("#B71C1C"));
        title.setGravity(Gravity.CENTER);

        TextView secret = new TextView(this);
        secret.setText("Sensitive data: SSN 123-45-6789\nOTP: 884211");
        secret.setTextSize(18f);
        secret.setTextColor(Color.parseColor("#212121"));
        secret.setGravity(Gravity.CENTER);
        secret.setPadding(0, 48, 0, 48);

        Button go = new Button(this);
        go.setText("Open secure screen");
        go.setOnClickListener(new View.OnClickListener() {
            @Override public void onClick(View v) {
                startActivity(new Intent(InsecureActivity.this, SecureActivity.class));
            }
        });

        root.addView(title);
        root.addView(secret);
        root.addView(go);
        setContentView(root);
    }
}
