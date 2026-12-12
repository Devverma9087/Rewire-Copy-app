package com.personal.steadfast;

import android.app.AlarmManager;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.net.VpnService;
import android.os.Build;

import java.util.Calendar;

/** Daily check-in reminder + restore things after reboot. */
public class ReminderReceiver extends BroadcastReceiver {
    @Override public void onReceive(Context c, Intent i) {
        String a = i.getAction();
        if (Intent.ACTION_BOOT_COMPLETED.equals(a) || Intent.ACTION_MY_PACKAGE_REPLACED.equals(a)) {
            schedule(c);
            StreakWidget.refresh(c);
            Prefs st = new Prefs(c);
            if (st.bool("blockerOn", false) && VpnService.prepare(c) == null) {
                try { c.startService(new Intent(c, BlockerVpnService.class)); } catch (Exception ignored) { }
            }
            return;
        }
        notify(c);
        schedule(c);
        StreakWidget.refresh(c);
    }

    static void schedule(Context c) {
        Prefs st = new Prefs(c);
        AlarmManager am = (AlarmManager) c.getSystemService(Context.ALARM_SERVICE);
        PendingIntent pi = PendingIntent.getBroadcast(c, 1, new Intent(c, ReminderReceiver.class),
                PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
        am.cancel(pi);
        if (!st.bool("remOn", false)) return;
        Calendar k = Calendar.getInstance();
        k.set(Calendar.HOUR_OF_DAY, (int) st.lng("remH", 21));
        k.set(Calendar.MINUTE, (int) st.lng("remM", 0));
        k.set(Calendar.SECOND, 0);
        if (k.getTimeInMillis() <= System.currentTimeMillis() + 5000) k.add(Calendar.DAY_OF_MONTH, 1);
        am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, k.getTimeInMillis(), pi);
    }

    static void notify(Context c) {
        if (Build.VERSION.SDK_INT >= 33
                && c.checkSelfPermission("android.permission.POST_NOTIFICATIONS") != PackageManager.PERMISSION_GRANTED)
            return;
        NotificationManager nm = (NotificationManager) c.getSystemService(Context.NOTIFICATION_SERVICE);
        nm.createNotificationChannel(new NotificationChannel("daily", "Daily check-in", NotificationManager.IMPORTANCE_DEFAULT));
        int days = new Prefs(c).streakDays();
        Intent open = new Intent(c, MainActivity.class).putExtra("checkin", true)
                .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        Notification n = new Notification.Builder(c, "daily")
                .setSmallIcon(R.drawable.ic_stat)
                .setContentTitle("Time for your daily check-in")
                .setContentText(days + (days == 1 ? " day" : " days") + " strong. How did today go?")
                .setAutoCancel(true)
                .setContentIntent(PendingIntent.getActivity(c, 2, open,
                        PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT))
                .build();
        nm.notify(1, n);
    }
}
