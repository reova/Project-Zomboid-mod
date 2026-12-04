using System;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

namespace AutoFullscreenWindow.Helper
{
    internal static class Program
    {
        private const int GwlStyle = -16;
        private const long WsCaption = 0x00C00000L;
        private const int SwRestore = 9;
        private const int SwMaximize = 3;
        private const string MutexName = "Local\\ProjectZomboid.AutoFullscreenWindow.Helper";

        private static IntPtr managedWindow = IntPtr.Zero;

        [STAThread]
        private static int Main(string[] args)
        {
            bool createdNew;
            using (var singleInstance = new Mutex(true, MutexName, out createdNew))
            {
                if (!createdNew)
                {
                    return 0;
                }

                string zomboidDirectory = GetZomboidDirectory(args);
                string luaDirectory = Path.Combine(zomboidDirectory, "Lua");
                string modConfigPath = Path.Combine(luaDirectory, "AutoFullscreenWindow.ini");
                string gameOptionsPath = Path.Combine(zomboidDirectory, "options.ini");
                string statusPath = Path.Combine(luaDirectory, "AutoFullscreenWindow.status");
                bool runOnce = HasArgument(args, "--once");

                TryWriteStatus(statusPath);

                do
                {
                    UpdateWindow(modConfigPath, gameOptionsPath);
                    if (!runOnce)
                    {
                        Thread.Sleep(350);
                    }
                }
                while (!runOnce);

                return 0;
            }
        }

        private static void UpdateWindow(string modConfigPath, string gameOptionsPath)
        {
            IntPtr window = FindProjectZomboidWindow();
            if (window == IntPtr.Zero)
            {
                managedWindow = IntPtr.Zero;
                return;
            }

            bool enabled = ReadBoolean(modConfigPath, "enabled", false);
            bool fullscreen = ReadBoolean(gameOptionsPath, "fullScreen", false);
            bool borderless = ReadBoolean(gameOptionsPath, "borderless", false);
            bool hasTitleBar = (GetWindowStyle(window) & WsCaption) == WsCaption;
            bool isOrdinaryWindow = !fullscreen && !borderless && hasTitleBar;

            if (enabled && isOrdinaryWindow)
            {
                if (!IsZoomed(window))
                {
                    ShowWindowAsync(window, SwMaximize);
                }

                managedWindow = window;
                return;
            }

            if (!enabled && managedWindow == window && IsZoomed(window))
            {
                ShowWindowAsync(window, SwRestore);
            }

            managedWindow = IntPtr.Zero;
        }

        private static string GetZomboidDirectory(string[] args)
        {
            for (int i = 0; i + 1 < args.Length; i++)
            {
                if (string.Equals(args[i], "--zomboid-dir", StringComparison.OrdinalIgnoreCase))
                {
                    return Path.GetFullPath(Environment.ExpandEnvironmentVariables(args[i + 1]));
                }
            }

            return Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.UserProfile),
                "Zomboid");
        }

        private static bool HasArgument(string[] args, string expected)
        {
            foreach (string argument in args)
            {
                if (string.Equals(argument, expected, StringComparison.OrdinalIgnoreCase))
                {
                    return true;
                }
            }

            return false;
        }

        private static bool ReadBoolean(string path, string key, bool fallback)
        {
            try
            {
                if (!File.Exists(path))
                {
                    return fallback;
                }

                foreach (string line in File.ReadLines(path))
                {
                    int separator = line.IndexOf('=');
                    if (separator <= 0)
                    {
                        continue;
                    }

                    string candidate = line.Substring(0, separator).Trim();
                    if (!string.Equals(candidate, key, StringComparison.OrdinalIgnoreCase))
                    {
                        continue;
                    }

                    bool value;
                    return bool.TryParse(line.Substring(separator + 1).Trim(), out value)
                        ? value
                        : fallback;
                }
            }
            catch (IOException)
            {
            }
            catch (UnauthorizedAccessException)
            {
            }

            return fallback;
        }

        private static void TryWriteStatus(string statusPath)
        {
            try
            {
                Directory.CreateDirectory(Path.GetDirectoryName(statusPath));
                File.WriteAllText(
                    statusPath,
                    "running=true\r\nprocessId=" + Process.GetCurrentProcess().Id + "\r\n",
                    new UTF8Encoding(false));
            }
            catch (IOException)
            {
            }
            catch (UnauthorizedAccessException)
            {
            }
        }

        private static IntPtr FindProjectZomboidWindow()
        {
            IntPtr found = IntPtr.Zero;
            EnumWindows(delegate(IntPtr window, IntPtr parameter)
            {
                if (!IsWindowVisible(window))
                {
                    return true;
                }

                var title = new StringBuilder(512);
                GetWindowText(window, title, title.Capacity);
                if (title.ToString().IndexOf("Project Zomboid", StringComparison.OrdinalIgnoreCase) < 0)
                {
                    return true;
                }

                uint processId;
                GetWindowThreadProcessId(window, out processId);
                try
                {
                    using (Process process = Process.GetProcessById((int)processId))
                    {
                        if (!IsGameProcessName(process.ProcessName))
                        {
                            return true;
                        }
                    }
                }
                catch (ArgumentException)
                {
                    return true;
                }

                found = window;
                return false;
            }, IntPtr.Zero);

            return found;
        }

        private static bool IsGameProcessName(string processName)
        {
            return processName.IndexOf("ProjectZomboid", StringComparison.OrdinalIgnoreCase) >= 0
                || string.Equals(processName, "java", StringComparison.OrdinalIgnoreCase)
                || string.Equals(processName, "javaw", StringComparison.OrdinalIgnoreCase);
        }

        private static long GetWindowStyle(IntPtr window)
        {
            return IntPtr.Size == 8
                ? GetWindowLongPtr64(window, GwlStyle).ToInt64()
                : GetWindowLong32(window, GwlStyle);
        }

        private delegate bool EnumWindowsProc(IntPtr window, IntPtr parameter);

        [DllImport("user32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        private static extern bool EnumWindows(EnumWindowsProc callback, IntPtr parameter);

        [DllImport("user32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        private static extern bool IsWindowVisible(IntPtr window);

        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        private static extern int GetWindowText(IntPtr window, StringBuilder text, int maximumCount);

        [DllImport("user32.dll")]
        private static extern uint GetWindowThreadProcessId(IntPtr window, out uint processId);

        [DllImport("user32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        private static extern bool IsZoomed(IntPtr window);

        [DllImport("user32.dll")]
        [return: MarshalAs(UnmanagedType.Bool)]
        private static extern bool ShowWindowAsync(IntPtr window, int command);

        [DllImport("user32.dll", EntryPoint = "GetWindowLong")]
        private static extern int GetWindowLong32(IntPtr window, int index);

        [DllImport("user32.dll", EntryPoint = "GetWindowLongPtr")]
        private static extern IntPtr GetWindowLongPtr64(IntPtr window, int index);
    }
}
