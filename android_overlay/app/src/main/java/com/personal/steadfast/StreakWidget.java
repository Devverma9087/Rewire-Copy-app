package com.personal.steadfast;

import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.widget.RemoteViews;

/** Home-screen widget showing the current streak. */
public class StreakWidget extends AppWidgetProvider {
    @Override public void onUpdate(Context c, AppWidgetManager m, int[] ids) {
        for (int id : ids) m.updateAppWidget(id, views(c));
    }

    static RemoteViews views(Context c) {
        Prefs st = new Prefs(c);
        int days = st.streakDays();
        RemoteViews v = new RemoteViews(c.getPackageName(), R.layout.widget_streak);
        v.setTextViewText(R.id.w_days, String.valueOf(days));
        v.setTextViewText(R.id.w_label, days == 1 ? "day clean" : "days clean");
        v.setTextViewText(R.id.w_sub, "Best: " + (st.bestMs() / Prefs.DAY) + "d");
        v.setOnClickPendingIntent(R.id.w_root, PendingIntent.getActivity(c, 3,
                new Intent(c, MainActivity.class), PendingIntent.FLAG_IMMUTABLE));
        return v;
    }

    static void refresh(Context c) {
        try {
            AppWidgetManager m = AppWidgetManager.getInstance(c);
            int[] ids = m.getAppWidgetIds(new ComponentName(c, StreakWidget.class));
            if (ids == null || ids.length == 0) return;
            RemoteViews v = views(c);
            for (int id : ids) m.updateAppWidget(id, v);
        } catch (Exception ignored) { }
    }
}
