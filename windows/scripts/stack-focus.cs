// Focus the next/previous window in the focused window's stack (the windows
// sharing its FancyZones zone). Replaces FancyZones' own window switching,
// which loses track of windows after changing virtual desktops.
//   stack-focus.exe next           the window below: towards the last one added
//   stack-focus.exe prev           the window above: towards the first one added
//   stack-focus.exe list | more    print the stack in order, change nothing
// It stops at both ends rather than wrapping around.
//
// Compiled by compile-stack-focus.ps1. An .exe rather than a PowerShell script
// because PowerShell alone takes ~0.3s to start, on every keypress.
//
// A stack is worked out from where windows are on screen, not from FancyZones:
// two windows are in the same one when they overlap by at least 60% of the
// larger. Maximized and minimized windows are skipped.
//
// Windows doesn't record when a window joined a stack, so the order is kept in
// %LOCALAPPDATA%\dotfiles\stack-focus.txt and brought up to date on each run:
// windows that are new, or have moved to another place, go at the end. If there
// are several since the last run, the most recently used goes last.
//
// (Written in C# 5, the newest the compiler that comes with Windows supports.)
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

public class Win {
    public long H; public uint Pid; public int L, T, R, B;
    public Win(long h, uint pid, int l, int t, int r, int b) { H = h; Pid = pid; L = l; T = t; R = r; B = b; }
    public bool Is(Win o) { return H == o.H && Pid == o.Pid; }
    public double Area { get { return (double)(R - L) * (B - T); } }
    public bool SamePlace(Win o) {
        double w = Math.Min(R, o.R) - Math.Max(L, o.L), h = Math.Min(B, o.B) - Math.Max(T, o.T);
        return w > 0 && h > 0 && w * h >= 0.6 * Math.Max(Area, o.Area);
    }
}

public static class StackFocus {
    // --- ordering (no Windows calls, so it can be tested with made-up windows) ---

    // saved: the order so far. now: windows on screen, topmost first.
    // alive: whether a saved window that isn't on screen still exists (it may be
    // minimized, maximized or on another desktop, and keeps its place).
    public static List<Win> Merge(List<Win> saved, List<Win> now, Predicate<Win> alive) {
        var order = new List<Win>();
        foreach (Win s in saved) {
            Win n = now.Find(s.Is);
            if (n == null) { if (alive(s)) order.Add(s); }
            else if (n.SamePlace(s)) order.Add(n);
        }
        for (int i = now.Count - 1; i >= 0; i--)
            if (!order.Exists(now[i].Is)) order.Add(now[i]);
        return order;
    }

    public static List<Win> Stack(List<Win> order, List<Win> now, Win focused) {
        return order.FindAll(w => now.Exists(w.Is) && w.SamePlace(focused));
    }

    // null at the end of the stack
    public static Win Neighbour(List<Win> stack, Win focused, int step) {
        int i = stack.FindIndex(focused.Is);
        if (i < 0 || i + step < 0 || i + step >= stack.Count) return null;
        return stack[i + step];
    }

    // --- saved order ---------------------------------------------------------

    static readonly string StateFile = Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"dotfiles\stack-focus.txt");

    static List<Win> Load() {
        var list = new List<Win>();
        try {
            foreach (string line in File.ReadAllLines(StateFile)) {
                string[] p = line.Split(' ');
                list.Add(new Win(long.Parse(p[0]), uint.Parse(p[1]),
                    int.Parse(p[2]), int.Parse(p[3]), int.Parse(p[4]), int.Parse(p[5])));
            }
        } catch (Exception) { list.Clear(); }   // missing or damaged: start again
        return list;
    }

    static void Save(List<Win> order) {
        Directory.CreateDirectory(Path.GetDirectoryName(StateFile));
        File.WriteAllLines(StateFile, order.ConvertAll(w =>
            string.Join(" ", new object[] { w.H, w.Pid, w.L, w.T, w.R, w.B })));
    }

    // --- Windows -------------------------------------------------------------

    [StructLayout(LayoutKind.Sequential)] struct RECT { public int Left, Top, Right, Bottom; }
    delegate bool EnumProc(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] static extern bool SetProcessDPIAware();
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc cb, IntPtr l);
    [DllImport("user32.dll")] static extern bool IsWindow(IntPtr h);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
    [DllImport("user32.dll")] static extern bool IsZoomed(IntPtr h);
    [DllImport("user32.dll")] static extern IntPtr GetWindow(IntPtr h, uint cmd);
    [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr h, int index);
    [DllImport("user32.dll")] static extern int GetWindowTextLength(IntPtr h);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int max);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
    [DllImport("user32.dll")] static extern bool AttachThreadInput(uint a, uint b, bool attach);
    [DllImport("user32.dll")] static extern void keybd_event(byte vk, byte scan, uint flags, IntPtr extra);
    [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId();
    [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h, int attr, out int value, int size);

    static uint PidOf(IntPtr h) { uint pid; GetWindowThreadProcessId(h, out pid); return pid; }

    // Top-level windows a person would think of as "a window", topmost first
    // (the same test as focus-zone.ps1).
    static List<Win> OnScreen() {
        var list = new List<Win>();
        EnumWindows((h, l) => {
            int cloaked; RECT r;   // windows on other virtual desktops are cloaked
            if (IsWindowVisible(h) && !IsIconic(h) && !IsZoomed(h)
                && GetWindow(h, 4) == IntPtr.Zero              // GW_OWNER: no owner
                && (GetWindowLong(h, -20) & 0x80) == 0          // not WS_EX_TOOLWINDOW
                && GetWindowTextLength(h) > 0
                && !(DwmGetWindowAttribute(h, 14, out cloaked, 4) == 0 && cloaked != 0)
                && GetWindowRect(h, out r))
                list.Add(new Win(h.ToInt64(), PidOf(h), r.Left, r.Top, r.Right, r.Bottom));
            return true;
        }, IntPtr.Zero);
        return list;
    }

    // Windows only lets the foreground app hand over focus, so borrow its input
    // queue; if that's refused, a tap of Alt counts as user input and unlocks it.
    static void Focus(IntPtr target, IntPtr fg) {
        uint pid, me = GetCurrentThreadId(), other = GetWindowThreadProcessId(fg, out pid);
        AttachThreadInput(me, other, true);
        bool ok = SetForegroundWindow(target);
        AttachThreadInput(me, other, false);
        if (ok) return;
        keybd_event(0x12, 0, 0, IntPtr.Zero);   // Alt down
        keybd_event(0x12, 0, 2, IntPtr.Zero);   // Alt up
        SetForegroundWindow(target);
    }

    static void Print(List<Win> stack, Win focused) {
        foreach (Win w in stack) {
            var title = new StringBuilder(80);
            GetWindowText(new IntPtr(w.H), title, title.Capacity);
            string app = "?";
            try { app = Process.GetProcessById((int)w.Pid).ProcessName; } catch (Exception) { }
            Console.WriteLine("{0} {1}: {2}", w.Is(focused) ? ">" : " ", app, title);
        }
    }

    public static int Main(string[] args) {
        string cmd = args.Length == 1 ? args[0] : "";
        if (cmd != "next" && cmd != "prev" && cmd != "list") {
            Console.WriteLine("usage: stack-focus.exe next|prev|list");
            return 2;
        }
        SetProcessDPIAware();
        // One at a time, so fast presses each start from where the last one ended
        using (var mutex = new Mutex(false, @"Local\dotfiles-stack-focus")) {
            try { if (!mutex.WaitOne(1000)) return 1; } catch (AbandonedMutexException) { }
            try {
                IntPtr fg = GetForegroundWindow();
                List<Win> now = OnScreen();
                List<Win> order = Merge(Load(), now, w =>
                    IsWindow(new IntPtr(w.H)) && PidOf(new IntPtr(w.H)) == w.Pid);
                if (cmd != "list") Save(order);

                Win focused = now.Find(w => w.H == fg.ToInt64());
                if (focused == null) {   // maximized, the desktop, a dialog...
                    if (cmd == "list") Console.WriteLine("the focused window isn't in a stack");
                    return 0;
                }
                List<Win> stack = Stack(order, now, focused);
                if (cmd == "list") { Print(stack, focused); return 0; }
                Win target = Neighbour(stack, focused, cmd == "next" ? 1 : -1);
                if (target != null) Focus(new IntPtr(target.H), fg);
                return 0;
            } finally { mutex.ReleaseMutex(); }
        }
    }
}
