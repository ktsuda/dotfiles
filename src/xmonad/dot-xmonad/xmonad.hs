--
-- xmonad example config file.
--
-- A template showing all available configuration hooks,
-- and how to override the defaults in your own xmonad.hs conf file.
--
-- Normally, you'd only override those defaults you care about.
--

import XMonad
import Data.Monoid
import Control.Monad (filterM)
import System.Exit
import XMonad.Util.SpawnOnce
import XMonad.Util.Run
import XMonad.Hooks.ManageDocks
import XMonad.Hooks.ManageHelpers (doFloatDep)
import System.IO (hPutStrLn)
import XMonad.Hooks.DynamicLog
import XMonad.Layout.IndependentScreens (countScreens, marshallPP, marshall, onCurrentScreen, unmarshallS)
import XMonad.Layout.Spacing
import XMonad.Hooks.ServerMode (serverModeEventHookF)
import System.Environment (getArgs)

import qualified XMonad.StackSet as W
import qualified Data.Map        as M

-- The preferred terminal program, which is used in a binding below and by
-- certain contrib modules.
--
myTerminal      = "~/.cargo/bin/alacritty"

-- Whether focus follows the mouse pointer.
myFocusFollowsMouse :: Bool
myFocusFollowsMouse = True

-- Whether clicking on a window to focus also passes the click to the window
myClickJustFocuses :: Bool
myClickJustFocuses = False

-- Width of the window border in pixels.
--
myBorderWidth   = 1

-- modMask lets you specify which modkey you want to use. The default
-- is mod1Mask ("left alt").  You may also consider using mod3Mask
-- ("right alt"), which does not conflict with emacs keybindings. The
-- "windows key" is usually mod4Mask.
--
myModMask       = mod1Mask

-- The default number of workspaces (virtual screens) and their names.
-- By default we use numeric strings, but any string may be used as a
-- workspace name. The number of workspaces is determined by the length
-- of this list.
--
-- A tagging example:
--
-- > workspaces = ["web", "irc", "code" ] ++ map show [4..9]
--
myWorkspaces    = ["1","2","3","4","5","6","7","8","9"]

-- withScreens groups physical workspace tags by screen (0_1..0_9,1_1..1_9),
-- but XMonad.StackSet.new assigns the first N tags to the N physical screens
-- in order, so screen 1 would start on "0_2" instead of its own "1_1".
-- Interleave by workspace instead so each screen's "1" comes first.
myPhysicalWorkspaces n = [marshall s w | w <- myWorkspaces, s <- [0 .. n - 1]]

-- Border colors for unfocused and focused windows, respectively.
--
myNormalBorderColor  = "#6c7086" -- overlay_0
myFocusedBorderColor = "#cba6f7" -- mauve

------------------------------------------------------------------------
-- Key bindings. Add, modify or remove key bindings here.
--
myKeys conf@(XConfig {XMonad.modMask = modm}) = M.fromList $

    -- launch a terminal
    [ ((modm .|. shiftMask, xK_Return), spawn $ XMonad.terminal conf)
    , ((modm .|. shiftMask, xK_x     ), spawn $ XMonad.terminal conf)
    , ((modm .|. shiftMask, xK_f     ), spawn "brave-browser")

    -- launch dmenu
    , ((modm,               xK_p     ), spawn "dmenu_run")

    -- launch gmrun
    , ((modm .|. shiftMask, xK_p     ), spawn "rofi -show drun")

    -- close focused window
    , ((modm .|. shiftMask, xK_c     ), kill)

     -- Rotate through the available layout algorithms
    , ((modm,               xK_space ), sendMessage NextLayout)

    --  Reset the layouts on the current workspace to default
    , ((modm .|. shiftMask, xK_space ), setLayout $ XMonad.layoutHook conf)

    -- Resize viewed windows to the correct size
    , ((modm,               xK_n     ), refresh)

    -- Move focus to the next window
    , ((modm,               xK_Tab   ), windows W.focusDown)

    -- Move focus to the next window
    , ((modm,               xK_j     ), windows W.focusDown)

    -- Move focus to the previous window
    , ((modm,               xK_k     ), windows W.focusUp  )

    -- Move focus to the master window
    , ((modm,               xK_m     ), windows W.focusMaster  )

    -- Swap the focused window and the master window
    , ((modm,               xK_Return), windows W.swapMaster)

    -- Swap the focused window with the next window
    , ((modm .|. shiftMask, xK_j     ), windows W.swapDown  )

    -- Swap the focused window with the previous window
    , ((modm .|. shiftMask, xK_k     ), windows W.swapUp    )

    -- Shrink the master area
    , ((modm,               xK_h     ), sendMessage Shrink)

    -- Expand the master area
    , ((modm,               xK_l     ), sendMessage Expand)

    -- Push window back into tiling
    , ((modm,               xK_t     ), withFocused $ windows . W.sink)

    -- Increment the number of windows in the master area
    , ((modm              , xK_comma ), sendMessage (IncMasterN 1))

    -- Deincrement the number of windows in the master area
    , ((modm              , xK_period), sendMessage (IncMasterN (-1)))

    -- Toggle the status bar gap
    -- Use this binding with avoidStruts from Hooks.ManageDocks.
    -- See also the statusBar function from Hooks.DynamicLog.
    --
    -- , ((modm              , xK_b     ), sendMessage ToggleStruts)

    -- Quit xmonad
    , ((modm .|. shiftMask, xK_q     ), io (exitWith ExitSuccess))

    -- Restart xmonad
    , ((modm              , xK_q     ), spawn "xmonad --recompile; xmonad --restart")

    -- Run xmessage with a summary of the default keybindings (useful for beginners)
    , ((modm .|. shiftMask, xK_slash ), spawn ("echo \"" ++ help ++ "\" | xmessage -file -"))
    ]
    ++

    --
    -- mod-[1..9], Switch to workspace N
    -- mod-shift-[1..9], Move client to workspace N
    --
    [((m .|. modm, k), windows $ onCurrentScreen f i)
        | (i, k) <- zip myWorkspaces [xK_1 .. xK_9]
        , (f, m) <- [(W.greedyView, 0), (W.shift, shiftMask)]]
    ++

    --
    -- mod-{w,e,r}, Switch to physical/Xinerama screens 1, 2, or 3
    -- mod-shift-{w,e,r}, Move client to screen 1, 2, or 3
    --
    [((m .|. modm, key), screenWorkspace sc >>= flip whenJust (windows . f))
        | (key, sc) <- zip [xK_w, xK_e, xK_r] [0..]
        , (f, m) <- [(W.view, 0), (W.shift, shiftMask)]]


------------------------------------------------------------------------
-- Mouse bindings: default actions bound to mouse events
--
myMouseBindings (XConfig {XMonad.modMask = modm}) = M.fromList $

    -- mod-button1, Set the window to floating mode and move by dragging
    [ ((modm, button1), (\w -> focus w >> mouseMoveWindow w
                                       >> windows W.shiftMaster))

    -- mod-button2, Raise the window to the top of the stack
    , ((modm, button2), (\w -> focus w >> windows W.shiftMaster))

    -- mod-button3, Set the window to floating mode and resize by dragging
    , ((modm, button3), (\w -> focus w >> mouseResizeWindow w
                                       >> windows W.shiftMaster))

    -- you may also bind events to the mouse scroll wheel (button4 and button5)
    ]

------------------------------------------------------------------------
-- Layouts:

-- You can specify and transform your layouts by modifying these values.
-- If you change layout bindings be sure to use 'mod-shift-space' after
-- restarting (with 'mod-q') to reset your layout state to the new
-- defaults, as xmonad preserves your old layout settings by default.
--
-- The available layouts.  Note that each layout is separated by |||,
-- which denotes layout choice.
--
myLayout = avoidStruts $ spacingRaw False (Border 2 1 1 1) True (Border 2 1 1 1) True
  $ (tiled ||| Mirror tiled ||| Full)
  where
     -- default tiling algorithm partitions the screen into two panes
     tiled   = Tall nmaster delta ratio

     -- The default number of windows in the master pane
     nmaster = 1

     -- Default proportion of screen occupied by master pane
     ratio   = 1/2

     -- Percent of screen to increment by when resizing panes
     delta   = 3/100

------------------------------------------------------------------------
-- Window rules:

-- Execute arbitrary actions and WindowSet manipulations when managing
-- a new window. You can use this to, for example, always float a
-- particular program, or have a client always appear on a particular
-- workspace.
--
-- To find the property name associated with a program, use
-- > xprop | grep WM_CLASS
-- and click on the client you're interested in.
--
-- To match on the WM_NAME, you can use 'title' in the same way that
-- 'className' and 'resource' are used below.
--
myManageHook = composeAll
    [ className =? "MPlayer"        --> doFloat
    , className =? "Gimp"           --> doFloat
    , className =? "Deskflow"       --> doFloat
    , className =? "Rofi"           --> doFloat
    , className =? "Clock"          --> doFloatDep (\(W.RationalRect _ _ w h) -> W.RationalRect (1 - w - 0.005) 0.05 w h)
    , className =? "XClock"         --> doIgnore
    , resource  =? "desktop_window" --> doIgnore
    , resource  =? "kdesktop"       --> doIgnore ]

------------------------------------------------------------------------
-- Event handling

-- * EwmhDesktops users should change this to ewmhDesktopsEventHook
--
-- Defines a custom handler function for X Events. The function should
-- return (All True) if the default handler is to be run afterwards. To
-- combine event hooks use mappend or mconcat from Data.Monoid.
--
-- Handles "--view <tag>" requests sent by clicking workspaces on xmobar:
-- focus the tag's screen first, then show the tag there.
myEventHook = serverModeEventHookF "XMONAD_VIEW" $ \tag -> do
    mw <- screenWorkspace (unmarshallS tag)
    windows $ W.greedyView tag . maybe id W.view mw

-- Client side of myEventHook: send the tag to the running xmonad.
sendView :: String -> IO ()
sendView tag = do
    d  <- openDisplay ""
    rw <- rootWindow d $ defaultScreen d
    a  <- internAtom d "XMONAD_VIEW" False
    m  <- internAtom d tag False
    allocaXEvent $ \e -> do
        setEventType e clientMessage
        setClientMessageEvent e rw a 32 m currentTime
        sendEvent d rw False structureNotifyMask e
        sync d False

------------------------------------------------------------------------
-- Status bars and logging

-- Perform an arbitrary action on each internal state change or X event.
-- See the 'XMonad.Hooks.DynamicLog' extension for examples.
--
-- marshallPP has already renamed "0_1" to "1", so rebuild the physical tag.
-- ponytail: binary path hardcoded for x86_64-linux
clickable' :: ScreenId -> WorkspaceId -> String
clickable' s w = xmobarAction ("~/.xmonad/xmonad-x86_64-linux --view " ++ marshall s w) "1" w

myLogHook n h = do
    mapM_ (\s -> dynamicLogWithPP $ marshallPP s (myPP h s)) [0 .. n - 1]
    raiseXClock

-- xclock is unmanaged (doIgnore), so xmonad's restacking leaves it below
-- managed windows; re-raise it after every state change.
raiseXClock :: X ()
raiseXClock = withDisplay $ \d -> do
    (_, _, ws) <- io . queryTree d =<< asks theRoot
    xs <- filterM (runQuery (className =? "XClock")) ws
    io $ mapM_ (raiseWindow d) xs

myPP h s = xmobarPP
    { ppOutput = \str -> hPutStrLn (h !! fromIntegral s) str
    , ppCurrent = xmobarColor "#cba6f7" ""
    , ppVisible = xmobarColor "#89b4fa" ""
    , ppHidden = xmobarColor "#a6adc8" "" . clickable' s
    , ppHiddenNoWindows = xmobarColor "#45475a" "" . clickable' s
    -- show WM_CLASS (e.g. "Alacritty") instead of the window title
    , ppTitle = const ""
    , ppLayout = const ""
    , ppExtras = [withWindowSet $ traverse (runQuery className) . W.peek]
    , ppSep = "  "
    }

------------------------------------------------------------------------
-- Startup hook

-- Perform an arbitrary action each time xmonad starts or is restarted
-- with mod-q.  Used by, e.g., XMonad.Layout.PerWorkspace to initialize
-- per-workspace layout choices.
--
-- By default, do nothing.
myStartupHook = do
    spawnOnce "autocutsel -fork -selection PRIMARY" -- install autocutsel
    spawnOnce "autocutsel -fork -selection CLIPBOARD" -- install autocutsel
    spawnOnce "xss-lock -- i3lock &"
    spawnOnce "nitrogen --restore &"
    spawnOnce "picom &"
    spawnOnce "fcitx5 -dr &"
    -- spawn, not spawnOnce: restarts a dead daemon; a live one keeps the name
    -- and the new process exits.
    spawn "~/.local/share/xmobar/fcitx5-mode.py"
    spawnOnce "xclock -render \
      \-geometry 128x128-2+36 \
      \-xrm 'XClock.Clock.background: #1e1e2e' \
      \-xrm 'XClock.borderColor: #cba6f7' \
      \-xrm 'XClock.Clock.foreground: #cba6f7' \
      \-xrm 'XClock.Clock.majorColor: #6c7086' \
      \-xrm 'XClock.Clock.minorColor: #6c7086' \
      \-xrm 'XClock.Clock.hourColor: #cba6f7' \
      \-xrm 'XClock.Clock.minuteColor: #89b4fa' \
      \-xrm 'XClock.Clock.secondColor: #6c7086' &"
    -- spawnOnce "flatpak run org.deskflow.deskflow"
    -- spawnOnce "nm-applet &"
    -- spawnOnce "stalonetray &"

------------------------------------------------------------------------
-- Now run xmonad with all the defaults we set up.

-- Run xmonad with the settings you specify. No need to modify this.
--
main :: IO ()
main = getArgs >>= \args -> case args of
    ["--view", tag] -> sendView tag
    _               -> runXmonad

runXmonad :: IO ()
runXmonad = do
    -- spawn "pkill -x xmobar >/dev/null 2>&1 || true"
    nScreens <- countScreens
    xmproc <- mapM (\i -> spawnPipe (xmobarCmd i)) [0 .. fromIntegral nScreens - 1]
    xmonad $ docks (defaults nScreens xmproc)

-- A structure containing your configuration settings, overriding
-- fields in the default config. Any you don't override, will
-- use the defaults defined in xmonad/XMonad/Config.hs
--
-- No need to modify this.
--
defaults n h = def {
      -- simple stuff
        terminal           = myTerminal,
        focusFollowsMouse  = myFocusFollowsMouse,
        clickJustFocuses   = myClickJustFocuses,
        borderWidth        = myBorderWidth,
        modMask            = myModMask,
        workspaces         = myPhysicalWorkspaces n,
        normalBorderColor  = myNormalBorderColor,
        focusedBorderColor = myFocusedBorderColor,

      -- key bindings
        keys               = myKeys,
        mouseBindings      = myMouseBindings,

      -- hooks, layouts
        layoutHook         = myLayout,
        manageHook         = myManageHook,
        handleEventHook    = myEventHook,
        logHook            = myLogHook n h,
        startupHook        = myStartupHook
    }

-- xmobar command
xmobarCmd :: Int -> String
xmobarCmd i = "xmobar -x " ++ show i ++ " ~/.config/xmobar/xmobar.config"

-- | Finally, a summary of the keybindings above in simple textual tabular format.
help :: String
help = unlines ["The modifier key is 'alt'. Keybindings:",
    "",
    "-- launching and killing programs",
    "mod-Shift-Enter  Launch terminal (alacritty)",
    "mod-Shift-x      Launch terminal (alacritty)",
    "mod-Shift-f      Launch browser (brave)",
    "mod-p            Launch dmenu",
    "mod-Shift-p      Launch rofi (drun)",
    "mod-Shift-c      Close/kill the focused window",
    "mod-Space        Rotate through the available layout algorithms",
    "mod-Shift-Space  Reset the layouts on the current workspace to default",
    "mod-n            Resize/refresh viewed windows to the correct size",
    "",
    "-- move focus up or down the window stack",
    "mod-Tab  Move focus to the next window",
    "mod-j    Move focus to the next window",
    "mod-k    Move focus to the previous window",
    "mod-m    Move focus to the master window",
    "",
    "-- modifying the window order",
    "mod-Return   Swap the focused window and the master window",
    "mod-Shift-j  Swap the focused window with the next window",
    "mod-Shift-k  Swap the focused window with the previous window",
    "",
    "-- resizing the master/slave ratio",
    "mod-h  Shrink the master area",
    "mod-l  Expand the master area",
    "",
    "-- floating layer support",
    "mod-t  Push window back into tiling; unfloat and re-tile it",
    "",
    "-- increase or decrease number of windows in the master area",
    "mod-comma  (mod-,)   Increment the number of windows in the master area",
    "mod-period (mod-.)   Deincrement the number of windows in the master area",
    "",
    "-- quit, or restart",
    "mod-Shift-q  Quit xmonad",
    "mod-q        Recompile and restart xmonad",
    "mod-Shift-/  Show this help",
    "",
    "-- workspaces & screens (workspaces are per screen)",
    "mod-[1..9]         Switch to workspace N on the current screen",
    "mod-Shift-[1..9]   Move client to workspace N on the current screen",
    "mod-{w,e,r}        Switch to physical/Xinerama screens 1, 2, or 3",
    "mod-Shift-{w,e,r}  Move client to screen 1, 2, or 3",
    "",
    "-- mouse bindings",
    "mod-button1  Set the window to floating mode and move by dragging",
    "mod-button2  Raise the window to the top of the stack",
    "mod-button3  Set the window to floating mode and resize by dragging"]
