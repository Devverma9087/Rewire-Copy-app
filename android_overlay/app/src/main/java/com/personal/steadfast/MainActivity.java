package com.personal.steadfast;

import android.app.Activity;
import android.app.WallpaperManager;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.net.VpnService;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.provider.Settings;

import androidx.annotation.NonNull;

import io.flutter.embedding.android.FlutterFragmentActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

public class MainActivity extends FlutterFragmentActivity {
    private static final int REQ_VPN = 77;
    private MethodChannel.Result pendingVpn;
    private final Handler main = new Handler(Looper.getMainLooper());

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine engine) {
        super.configureFlutterEngine(engine);
        new MethodChannel(engine.getDartExecutor().getBinaryMessenger(), "steadfast/native")
                .setMethodCallHandler((call, result) -> {
                    try {
                        switch (call.method) {
                            case "startBlocker": startBlocker(result); break;
                            case "stopBlocker":
                                startService(new Intent(this, BlockerVpnService.class).setAction(BlockerVpnService.ACTION_STOP));
                                result.success(null);
                                break;
                            case "reloadBlocker":
                                if (BlockerVpnService.running)
                                    startService(new Intent(this, BlockerVpnService.class).setAction(BlockerVpnService.ACTION_RELOAD));
                                result.success(null);
                                break;
                            case "blockerRunning": result.success(BlockerVpnService.running); break;
                            case "openVpnSettings":
                                try {
                                    startActivity(new Intent(Settings.ACTION_VPN_SETTINGS));
                                } catch (Exception e) {
                                    startActivity(new Intent(Settings.ACTION_WIRELESS_SETTINGS));
                                }
                                result.success(null);
                                break;
                            case "refreshWidget": StreakWidget.refresh(this); result.success(null); break;
                            case "scheduleReminder": ReminderReceiver.schedule(this); result.success(null); break;
                            case "requestNotifications":
                                if (Build.VERSION.SDK_INT >= 33 && checkSelfPermission("android.permission.POST_NOTIFICATIONS")
                                        != PackageManager.PERMISSION_GRANTED) {
                                    requestPermissions(new String[]{"android.permission.POST_NOTIFICATIONS"}, 5);
                                }
                                result.success(true);
                                break;
                            case "setWallpaper": {
                                final byte[] png = call.argument("png");
                                final Integer which = call.argument("which");
                                new Thread(() -> {
                                    boolean ok;
                                    try {
                                        Bitmap b = BitmapFactory.decodeByteArray(png, 0, png.length);
                                        int w = which == null ? 1 : which;
                                        int flags = (w & 1) * WallpaperManager.FLAG_SYSTEM | ((w & 2) != 0 ? WallpaperManager.FLAG_LOCK : 0);
                                        WallpaperManager.getInstance(this).setBitmap(b, null, true, flags);
                                        ok = true;
                                    } catch (Exception e) {
                                        ok = false;
                                    }
                                    final boolean r = ok;
                                    main.post(() -> result.success(r));
                                }).start();
                                break;
                            }
                            case "share": {
                                Intent i = new Intent(Intent.ACTION_SEND).setType("text/plain")
                                        .putExtra(Intent.EXTRA_SUBJECT, "Steadfast backup")
                                        .putExtra(Intent.EXTRA_TEXT, (String) call.argument("text"));
                                startActivity(Intent.createChooser(i, "Export backup"));
                                result.success(null);
                                break;
                            }
                            default: result.notImplemented();
                        }
                    } catch (Exception e) {
                        result.error("native", e.getMessage(), null);
                    }
                });
    }

    private void startBlocker(MethodChannel.Result result) {
        Intent prep = VpnService.prepare(this);
        if (prep == null) {
            startService(new Intent(this, BlockerVpnService.class));
            result.success(true);
        } else {
            pendingVpn = result;
            startActivityForResult(prep, REQ_VPN);
        }
    }

    @Override
    protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        if (requestCode == REQ_VPN && pendingVpn != null) {
            boolean ok = resultCode == Activity.RESULT_OK;
            if (ok) startService(new Intent(this, BlockerVpnService.class));
            pendingVpn.success(ok);
            pendingVpn = null;
        }
    }
}
