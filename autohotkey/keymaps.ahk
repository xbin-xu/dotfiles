#Requires AutoHotkey v2.0
#SingleInstance Force

; ==============================================================================
; 0. Global
; ==============================================================================
; Turns on the detection of hidden windows
DetectHiddenWindows True

; CapsLock -> Ctrl
CapsLock::Ctrl

; ==============================================================================
; 1. im-select
; ==============================================================================
; `Ctrl+[` -> `Esc` + switch IME("EN")
^[:: {
	send "{Esc}"
	switchIME("EN")
}

; `Esc` -> `Esc` + switch IME("EN")
~Esc:: switchIME("EN")

; `LShift` -> `LShift` + switch IME
~LShift:: {
	try {
		if !isMicrosoftPinyinLayout() {
			switchIME("ZH")
		}
	} catch {
	}
}

; ------------------------------------------------------------------------------
; im-select implement
; ------------------------------------------------------------------------------
; 输入法对应的键盘布局 layout
global keyboardLayoutMap := Map(
	"微软拼音", 0x08040804,
	"美式键盘", 0x04090409,
)

; 输入法对应的中英文模式 mode
global IMEConversionModeMap := Map(
	"微软拼音", Map("EN", 0, "ZH", 1025),
	"美式键盘", Map("EN", 1025, "ZH", 1025),
)

switchIME(mode) {
	try setIMEConversionMode(mode)
}

isMicrosoftPinyinLayout() {
	return getKeyboardLayout() = keyboardLayoutMap["微软拼音"]
}

; 获取当前窗口的 IMEID
getKeyboardLayout() {
	threadID := DllCall("GetWindowThreadProcessId", "UInt", winGetID("A"), "UInt", 0)
	inputLocaleID := DllCall("GetKeyboardLayout", "UInt", threadID, "UInt")
	return inputLocaleID
}

; 切换到对应的输入法
switchKeyboardLayout(layout) {
	PostMessage(0x50, 0, layout, , WinGetID("A"))
}

; 获取当前输入法的模式
getIMEConversionMode() {
	return SendMessage(
		0x283, ; Message: WM_IME_CONTROL
		0x001, ; wParam: IMC_GETCONVERSIONMODE
		0,     ; lParam: (NoArgs)
		,      ; Control: (Window)
		"ahk_id " DllCall("imm32\ImmGetDefaultIMEWnd", "Uint", winGetId("A"), "Uint")
	)
}

; 设置当前输入法的模式
setIMEConversionMode(language, layout := "微软拼音") {
	switchKeyboardLayout(keyboardLayoutMap[layout])
	mode := IMEConversionModeMap[layout][language]
	return SendMessage(
		0x283, ; Message: WM_IME_CONTROL
		0x002, ; wParam: IMC_SETCONVERSIONMODE
		mode,  ; lParam: 0(EN), 1025(CN)
		,      ; Control: (Window)
		"ahk_id " DllCall("imm32\ImmGetDefaultIMEWnd", "Uint", winGetId("A"), "Uint")
	)
}

; ==============================================================================
; 2. Raycast Navigation Binding
; ==============================================================================

#HotIf WinActive("ahk_exe Raycast.exe")
^o::^k      ; Ctrl+o -> Ctrl+k(actions)
^h::Left    ; Ctrl+h -> Left
^j::Down    ; Ctrl+j -> Down
^k::UP      ; Ctrl+k -> Up
^l::Right   ; Ctrl+l -> Right
#HotIf

; ==============================================================================
; 3. Prefix keys (herdr and Rex): switch the IME to EN while one is pending
; ==============================================================================
; Neither mux times out waiting for the key after its prefix, and that key is
; usually bare (h, s, [, 1, and Rex's mode keys), so a Chinese IME eats it
; before the mux's keymap ever sees it. Mirror the pending state and flip the
; IME; keys are never intercepted or re-sent, and IME work is deferred ~10ms so
; it cannot race the in-flight keystroke:
;   prefix        -> record the IME state, switch to EN
;   prefix again  -> the mux sends a literal prefix to the pane, restore it
;   any other key -> only clear the flag, IME untouched, so Rex's modes
;                    (prefix+r resize, prefix+m move, prefix+[ copy) stay in EN
; Bare modifiers are invisible to terminals (CapsLock counts as one because
; section 0 remaps it to Ctrl), and Alt/Win chords other than the prefix don't
; reliably reach the mux, so both are ignored.
; win is an AHK window title; Rex's title changes with the session and
; directory, so it is matched by executable.

global pfxDelayMs := 10 ; defer IME work: deliver the in-flight key first
global pfxOwners := [
	{ name: "herdr", win: A_ComputerName ": ", prefix: "ctrl+a" },
	{ name: "rex", win: "ahk_exe rexapp.exe", prefix: "ctrl+a" },
]
for _, owner in pfxOwners {
	owner.pfx := pfxParse(owner.prefix) ; {vk, mods}, parsed once
	owner.pending := false             ; mirror of the mux's prefix state
	owner.wasZH := false               ; IME was ZH when the prefix was pressed
}

global MODIFIER_VKS := Map(
	GetKeyVK("LCtrl"), true, GetKeyVK("RCtrl"), true,
	GetKeyVK("LShift"), true, GetKeyVK("RShift"), true,
	GetKeyVK("LAlt"), true, GetKeyVK("RAlt"), true,
	GetKeyVK("LWin"), true, GetKeyVK("RWin"), true,
	GetKeyVK("CapsLock"), true, ; remapped to Ctrl in section 0
)

; "ctrl+a" in the mux's own spelling -> {vk, mods}, parsed once at startup.
; Also accepts "alt+a", "f12", "-", ... ; modifier names:
; ctrl/shift/alt/win (win also answers to super/cmd/meta).
; mods come out in pfxMods()'s canonical order regardless of input order.
pfxParse(prefix) {
	parts := StrSplit(prefix, "+")
	key := Trim(parts.Pop())
	c := false, s := false, a := false, w := false
	for _, m in parts {
		switch StrLower(Trim(m)) {
			case "ctrl", "control": c := true
			case "shift": s := true
			case "alt": a := true
			case "win", "super", "cmd", "meta": w := true
			default: throw ValueError('pfx prefix: unknown modifier "' m '"')
		}
	}
	vk := GetKeyVK(key)
	if (!vk) {
		throw ValueError('pfx prefix: unknown key "' key '"')
	}
	mods := (c ? "^" : "") (s ? "+" : "") (a ? "!" : "") (w ? "#" : "")
	return { vk: vk, mods: mods }
}

pfxMods() {
	mods := ""
	if (GetKeyState("Ctrl"))
		mods .= "^"
	if (GetKeyState("Shift"))
		mods .= "+"
	if (GetKeyState("LAlt") || GetKeyState("RAlt"))
		mods .= "!"
	if (GetKeyState("LWin") || GetKeyState("RWin"))
		mods .= "#"
	return mods
}

; the mux whose window has focus, or "" for every window this section ignores
pfxOwner() {
	for _, owner in pfxOwners {
		if (WinActive(owner.win)) {
			return owner
		}
	}
	return ""
}

pfxObserveKey(_ih, vk, _sc) {
	owner := pfxOwner()
	if (!owner) {
		return
	}

	if (MODIFIER_VKS.Has(vk)) {
		return
	}

	if (vk = owner.pfx.vk && pfxMods() = owner.pfx.mods) {
		hwnd := WinExist("A")
		if (owner.pending) {
			owner.pending := false
			SetTimer(() => pfxRestoreIME(owner, hwnd), -pfxDelayMs)
		} else {
			owner.pending := true
			SetTimer(() => pfxEnterIME(owner, hwnd), -pfxDelayMs)
		}
		return
	}

	; other Alt/Win chords are skipped: the OS/shell eats the common ones
	; (alt+tab, win+d) and the muxes' config docs call the rest unreliable
	if (GetKeyState("LAlt") || GetKeyState("RAlt") || GetKeyState("LWin") || GetKeyState("RWin")) {
		return
	}

	; the mux consumes this key and leaves its prefix state
	owner.pending := false
}

pfxEnterIME(owner, hwnd) {
	if (WinExist("A") != hwnd) {
		return ; focus already moved on: never IME-switch a foreign window
	}
	try {
		owner.wasZH := isMicrosoftPinyinLayout() && getIMEConversionMode() = 1025
		switchIME("EN")
	} catch {
	}
}

pfxRestoreIME(owner, hwnd) {
	if (WinExist("A") != hwnd) {
		return
	}
	if (owner.wasZH) {
		switchIME("ZH")
	}
	owner.wasZH := false
}

; V = pass keys through untouched
; L0 = collect no text
; I1 = ignore this script's own Send
ih := InputHook("V L0 I1")
ih.KeyOpt("{All}", "N") ; KeyOpt N = notify non-text keys too
ih.OnKeyDown := pfxObserveKey
ih.Start()
