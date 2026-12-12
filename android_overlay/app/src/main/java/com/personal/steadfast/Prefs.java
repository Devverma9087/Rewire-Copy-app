package com.personal.steadfast;

import android.content.Context;
import android.content.SharedPreferences;

import org.json.JSONArray;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.List;

/** Reads the data the Flutter side stores (shared_preferences: file "FlutterSharedPreferences", keys prefixed "flutter."). */
final class Prefs {
    static final long DAY = 86400000L;
    final SharedPreferences sp;

    Prefs(Context c) {
        sp = c.getApplicationContext().getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE);
    }

    private static String k(String key) { return "flutter." + key; }

    boolean bool(String key, boolean def) {
        try { return sp.getBoolean(k(key), def); } catch (Exception e) { return def; }
    }

    void putBool(String key, boolean v) { sp.edit().putBoolean(k(key), v).apply(); }

    long lng(String key, long def) {
        try { return sp.getLong(k(key), def); } catch (Exception e) {
            try { return sp.getInt(k(key), (int) def); } catch (Exception e2) { return def; }
        }
    }

    String str(String key, String def) {
        try { return sp.getString(k(key), def); } catch (Exception e) { return def; }
    }

    List<String> list(String key) {
        List<String> l = new ArrayList<>();
        try {
            JSONArray a = new JSONArray(str(key, "[]"));
            for (int i = 0; i < a.length(); i++) l.add(a.getString(i));
        } catch (Exception ignored) { }
        return l;
    }

    long streakStart() { return lng("streakStart", System.currentTimeMillis()); }

    long streakMs() { return Math.max(0, System.currentTimeMillis() - streakStart()); }

    int streakDays() { return (int) (streakMs() / DAY); }

    long bestMs() {
        long b = streakMs();
        try {
            JSONArray r = new JSONArray(str("relapses", "[]"));
            for (int i = 0; i < r.length(); i++) {
                JSONObject o = r.optJSONObject(i);
                if (o != null) b = Math.max(b, o.optLong("ms"));
            }
        } catch (Exception ignored) { }
        return b;
    }
}
