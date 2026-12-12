package com.personal.steadfast;

import android.app.PendingIntent;
import android.content.Intent;
import android.net.VpnService;
import android.os.ParcelFileDescriptor;

import java.io.ByteArrayOutputStream;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.net.DatagramPacket;
import java.net.DatagramSocket;
import java.net.InetAddress;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Random;
import java.util.Set;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * Local DNS filter. Only DNS traffic goes through this VPN; nothing else is touched or logged.
 * Blocked names get NXDOMAIN; everything else goes to a family-safe resolver.
 * SafeSearch is forced by answering search domains with their "safe" IPs.
 */
public class BlockerVpnService extends VpnService implements Runnable {
    static final String ACTION_STOP = "com.personal.steadfast.STOP";
    static final String ACTION_RELOAD = "com.personal.steadfast.RELOAD";
    static volatile boolean running;

    static final String[] KEYWORDS = {"porn", "xxx", "hentai", "nsfw", "xvideo", "xnxx", "xhamster", "redtube",
            "youporn", "onlyfans", "chaturbate", "stripchat", "camgirl", "nudes", "fapello", "rule34", "brazzers",
            "spankbang", "erome", "milf", "livejasmin", "bongacams"};
    static final String[] DOMAINS = {"pornhub.com", "xvideos.com", "xnxx.com", "xhamster.com", "redtube.com",
            "youporn.com", "spankbang.com", "onlyfans.com", "chaturbate.com", "stripchat.com", "bongacams.com",
            "livejasmin.com", "cam4.com", "eporner.com", "tnaflix.com", "motherless.com", "rule34.xxx",
            "e-hentai.org", "nhentai.net", "hanime.tv", "fapello.com", "erome.com", "brazzers.com", "beeg.com",
            "txxx.com", "hqporner.com", "porntrex.com", "tube8.com", "youjizz.com", "fansly.com", "manyvids.com",
            "clips4sale.com", "f95zone.to", "literotica.com", "thisvid.com", "heavy-r.com", "sxyprn.com",
            "daftsex.com", "porn.com", "4tube.com", "drtuber.com", "sunporno.com", "noodlemagazine.com",
            "pornpics.com", "imagefap.com", "sex.com", "xhamsterlive.com", "camsoda.com", "myfreecams.com",
            "flirt4free.com", "fetlife.com", "redgifs.com", "scrolller.com", "gelbooru.com", "danbooru.donmai.us"};

    private ParcelFileDescriptor tun;
    private FileOutputStream out;
    private ExecutorService pool;
    private volatile Set<String> blocked = new HashSet<>();
    private volatile boolean safeSearch, ytRestrict;
    private volatile String[] upstream = {"1.1.1.3", "1.0.0.3"};
    private final Random rnd = new Random();

    @Override public int onStartCommand(Intent intent, int flags, int startId) {
        String a = intent == null ? null : intent.getAction();
        if (ACTION_STOP.equals(a)) {
            shutdown();
            stopSelf();
            return START_NOT_STICKY;
        }
        loadConfig();
        if (!running) start();
        return START_STICKY;
    }

    void loadConfig() {
        Prefs st = new Prefs(this);
        Set<String> s = new HashSet<>(Arrays.asList(DOMAINS));
        for (String d : st.list("customBlocked")) s.add(d);
        blocked = s;
        safeSearch = st.bool("safeSearch", true);
        ytRestrict = st.bool("ytRestrict", false);
        upstream = st.bool("familyDns", true)
                ? new String[]{"1.1.1.3", "1.0.0.3"} : new String[]{"1.1.1.1", "8.8.8.8"};
    }

    void start() {
        try {
            Builder b = new Builder();
            b.setSession("Steadfast blocker");
            b.addAddress("10.111.222.1", 32);
            b.addDnsServer("10.111.222.2");
            b.addRoute("10.111.222.2", 32);
            try { b.addDisallowedApplication(getPackageName()); } catch (Exception ignored) { }
            b.setBlocking(true);
            b.setConfigureIntent(PendingIntent.getActivity(this, 0, new Intent(this, MainActivity.class),
                    PendingIntent.FLAG_IMMUTABLE));
            tun = b.establish();
            if (tun == null) { stopSelf(); return; }
            out = new FileOutputStream(tun.getFileDescriptor());
            pool = Executors.newFixedThreadPool(6);
            running = true;
            new Thread(this, "steadfast-dns").start();
        } catch (Exception e) {
            shutdown();
            stopSelf();
        }
    }

    @Override public void run() {
        try {
            FileInputStream in = new FileInputStream(tun.getFileDescriptor());
            byte[] buf = new byte[32767];
            while (running) {
                int n = in.read(buf);
                if (n < 0) break;
                if (n == 0) continue;
                try { handle(Arrays.copyOf(buf, n)); } catch (Exception ignored) { }
            }
        } catch (Exception ignored) { }
    }

    private void handle(final byte[] p) {
        if (p.length < 40 || ((p[0] >> 4) & 0xF) != 4 || p[9] != 17) return;
        final int ihl = (p[0] & 0xF) * 4;
        if (u16(p, ihl + 2) != 53) return;
        int end = Math.min(p.length, u16(p, 2));
        if (end < ihl + 8 + 12) return;
        final byte[] q = Arrays.copyOfRange(p, ihl + 8, end);
        pool.execute(() -> {
            byte[] r = resolve(q);
            if (r != null) sendBack(p, ihl, r);
        });
    }

    private byte[] resolve(byte[] q) {
        try {
            if (u16(q, 4) < 1) return forward(q);
            int o = 12;
            StringBuilder sb = new StringBuilder();
            while (o < q.length) {
                int l = q[o] & 0xFF;
                if (l == 0) { o++; break; }
                if ((l & 0xC0) != 0 || o + 1 + l > q.length) return forward(q);
                if (sb.length() > 0) sb.append('.');
                sb.append(new String(q, o + 1, l, "ISO-8859-1"));
                o += l + 1;
            }
            if (o + 4 > q.length) return forward(q);
            int type = u16(q, o), end = o + 4;
            String name = sb.toString().toLowerCase(Locale.US);
            if (isBlocked(name)) return dns(q, end, 3, null);
            String safe = safeTarget(name);
            if (safe != null) {
                if (type == 1) return dns(q, end, 0, aRecords(forward(query(safe))));
                return dns(q, end, 0, null); // no AAAA/HTTPS answers -> client uses the safe A record
            }
            return forward(q);
        } catch (Exception e) {
            return null;
        }
    }

    private boolean isBlocked(String n) {
        String d = n;
        while (true) {
            if (blocked.contains(d)) return true;
            int i = d.indexOf('.');
            if (i < 0) break;
            d = d.substring(i + 1);
        }
        for (String k : KEYWORDS) if (n.contains(k)) return true;
        return false;
    }

    private String safeTarget(String n) {
        if (safeSearch) {
            if (n.matches("(www\\.)?google\\.[a-z]{2,3}(\\.[a-z]{2})?")) return "forcesafesearch.google.com";
            if (n.equals("bing.com") || n.equals("www.bing.com")) return "strict.bing.com";
            if (n.equals("duckduckgo.com") || n.equals("www.duckduckgo.com") || n.equals("start.duckduckgo.com"))
                return "safe.duckduckgo.com";
        }
        if (ytRestrict && (n.equals("www.youtube.com") || n.equals("m.youtube.com") || n.equals("youtube.com")
                || n.equals("youtubei.googleapis.com") || n.equals("youtube.googleapis.com")
                || n.equals("www.youtube-nocookie.com"))) return "restrict.youtube.com";
        return null;
    }

    private byte[] forward(byte[] q) {
        for (String host : upstream) {
            DatagramSocket s = null;
            try {
                s = new DatagramSocket();
                protect(s);
                s.setSoTimeout(3000);
                s.send(new DatagramPacket(q, q.length, InetAddress.getByName(host), 53));
                byte[] buf = new byte[4096];
                DatagramPacket rp = new DatagramPacket(buf, buf.length);
                s.receive(rp);
                return Arrays.copyOf(buf, rp.getLength());
            } catch (Exception ignored) {
            } finally {
                if (s != null) s.close();
            }
        }
        return null;
    }

    private byte[] query(String name) {
        ByteArrayOutputStream b = new ByteArrayOutputStream();
        b.write(rnd.nextInt(256)); b.write(rnd.nextInt(256));
        b.write(1); b.write(0);
        b.write(0); b.write(1); for (int i = 0; i < 6; i++) b.write(0);
        for (String part : name.split("\\.")) {
            b.write(part.length());
            byte[] x = part.getBytes();
            b.write(x, 0, x.length);
        }
        b.write(0);
        b.write(0); b.write(1); b.write(0); b.write(1);
        return b.toByteArray();
    }

    private static List<byte[]> aRecords(byte[] r) {
        List<byte[]> ips = new ArrayList<>();
        if (r == null || r.length < 12) return ips;
        try {
            int qd = u16(r, 4), an = u16(r, 6), o = 12;
            for (int i = 0; i < qd; i++) o = skipName(r, o) + 4;
            for (int i = 0; i < an; i++) {
                o = skipName(r, o);
                int type = u16(r, o);
                int len = u16(r, o + 8);
                o += 10;
                if (type == 1 && len == 4) ips.add(Arrays.copyOfRange(r, o, o + 4));
                o += len;
            }
        } catch (Exception ignored) { }
        return ips;
    }

    private static int skipName(byte[] b, int o) {
        while (true) {
            int l = b[o] & 0xFF;
            if (l == 0) return o + 1;
            if ((l & 0xC0) == 0xC0) return o + 2;
            o += l + 1;
        }
    }

    /** Builds a response to query q (question ends at end) with the given rcode and A records. */
    private static byte[] dns(byte[] q, int end, int rcode, List<byte[]> ips) {
        ByteArrayOutputStream b = new ByteArrayOutputStream();
        b.write(q, 0, end);
        int n = ips == null ? 0 : ips.size();
        if (ips != null) for (byte[] ip : ips) {
            b.write(0xC0); b.write(0x0C);
            b.write(0); b.write(1); b.write(0); b.write(1);
            b.write(0); b.write(0); b.write(1); b.write(0x2C);
            b.write(0); b.write(4);
            b.write(ip, 0, 4);
        }
        byte[] r = b.toByteArray();
        r[2] = (byte) (0x80 | (q[2] & 0x79));
        r[3] = (byte) (0x80 | rcode);
        r[4] = 0; r[5] = 1;
        r[6] = (byte) (n >> 8); r[7] = (byte) n;
        r[8] = r[9] = r[10] = r[11] = 0;
        return r;
    }

    private void sendBack(byte[] req, int ihl, byte[] d) {
        int total = 28 + d.length;
        byte[] p = new byte[total];
        p[0] = 0x45;
        p[2] = (byte) (total >> 8); p[3] = (byte) total;
        p[6] = 0x40; p[8] = 64; p[9] = 17;
        System.arraycopy(req, 16, p, 12, 4);
        System.arraycopy(req, 12, p, 16, 4);
        int cs = checksum(p, 20);
        p[10] = (byte) (cs >> 8); p[11] = (byte) cs;
        p[20] = req[ihl + 2]; p[21] = req[ihl + 3];
        p[22] = req[ihl]; p[23] = req[ihl + 1];
        int ul = 8 + d.length;
        p[24] = (byte) (ul >> 8); p[25] = (byte) ul;
        System.arraycopy(d, 0, p, 28, d.length);
        try {
            synchronized (this) { if (running && out != null) out.write(p); }
        } catch (Exception ignored) { }
    }

    private static int checksum(byte[] b, int len) {
        int s = 0;
        for (int i = 0; i < len; i += 2) s += ((b[i] & 0xFF) << 8) | (b[i + 1] & 0xFF);
        while ((s >> 16) != 0) s = (s & 0xFFFF) + (s >> 16);
        return ~s & 0xFFFF;
    }

    private static int u16(byte[] b, int o) { return ((b[o] & 0xFF) << 8) | (b[o + 1] & 0xFF); }

    private synchronized void shutdown() {
        running = false;
        if (pool != null) pool.shutdownNow();
        try { if (tun != null) tun.close(); } catch (Exception ignored) { }
        tun = null;
        out = null;
    }

    @Override public void onRevoke() {
        new Prefs(this).putBool("blockerOn", false);
        shutdown();
        super.onRevoke();
    }

    @Override public void onDestroy() {
        shutdown();
        super.onDestroy();
    }
}
