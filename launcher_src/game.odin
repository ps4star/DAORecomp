// Finding the player's Dragon Age: Origins (a Steam install) and checking that its DAOrigins.exe is the version the
// bundled code was translated from: the same check the game makes when it starts (src/runtime/xrc_rt.c), a FNV-1a 64
// over the data sections, with the ranges and the hash read from the bundled dispatch table (gen/xrc_table.c).
package launcher

import "core:crypto/sha2"
import "core:fmt"
import "core:os"
import "core:path/filepath"
import "core:slice"
import "core:strconv"
import "core:strings"

GAME_FOLDER :: "Dragon Age Ultimate Edition" // (Steam's folder; GOG: "Dragon Age Origins - Ultimate Edition", any folder with bin_ship/DAOrigins.exe works)

game_exe :: proc(dir: string) -> string {return pjoin({dir, "bin_ship", "DAOrigins.exe"}, context.temp_allocator)}
movie_dir :: proc(dir: string) -> string {return pjoin({dir, "weiss_data", "movie"}, context.temp_allocator)}

is_game_dir :: proc(dir: string) -> bool {return dir != "" && file_exists(game_exe(dir))}

// Steam's install folders (each with steamapps/)
steam_roots :: proc() -> [dynamic]string {
	r := make([dynamic]string, context.temp_allocator)
	home := os.get_env("HOME", context.temp_allocator)
	when ODIN_OS == .Windows {
		if p := steam_path_from_registry(); p != "" {append(&r, p)}
		for env in ([]string{"ProgramFiles(x86)", "ProgramFiles"}) {
			if v := os.get_env(env, context.temp_allocator); v != "" {append(&r, pjoin({v, "Steam"}, context.temp_allocator))}
		}
	} else when ODIN_OS == .Darwin {
		append(&r, pjoin({home, "Library", "Application Support", "Steam"}, context.temp_allocator))
	} else {
		append(&r, pjoin({home, ".steam", "steam"}, context.temp_allocator))
		append(&r, pjoin({home, ".local", "share", "Steam"}, context.temp_allocator))
		append(&r, pjoin({home, ".var", "app", "com.valvesoftware.Steam", ".local", "share", "Steam"}, context.temp_allocator))
	}
	return r
}

// Every Steam library: the roots, and the "path" entries of their steamapps/libraryfolders.vdf.
steam_libraries :: proc() -> [dynamic]string {
	libs := make([dynamic]string, context.temp_allocator)
	for root in steam_roots() {
		append(&libs, root)
		d, err := os.read_entire_file(pjoin({root, "steamapps", "libraryfolders.vdf"}, context.temp_allocator), context.temp_allocator)
		if err != nil {continue}
		for line in strings.split_lines(string(d), context.temp_allocator) {
			l := strings.trim_space(line)
			if !strings.has_prefix(l, "\"path\"") {continue}
			v := strings.trim_space(l[6:])
			if len(v) < 2 || v[0] != '"' {continue}
			p, _ := strings.replace_all(v[1:len(v) - 1], `\\`, `\`, context.temp_allocator)
			append(&libs, p)
		}
	}
	return libs
}

find_game :: proc() -> string {
	for lib in steam_libraries() {
		d := pjoin({lib, "steamapps", "common", GAME_FOLDER}, context.temp_allocator)
		if is_game_dir(d) {return strings.clone(d)}
	}
	// (a regional edition installed under another folder name: any folder of a library that holds the game)
	for lib in steam_libraries() {
		list, err := os.read_all_directory_by_path(pjoin({lib, "steamapps", "common"}, context.temp_allocator), context.temp_allocator)
		if err != nil {continue}
		for e in list {if is_game_dir(e.fullpath) {return strings.clone(e.fullpath)}}
	}
	for d in gog_dirs() {if is_game_dir(d) {return strings.clone(d)}}
	return ""
}

// Where a GOG copy is (2026-12-20; every GOG build from 2016 on runs, game.odin OTHER_EDITIONS): Windows -- the folder GOG
// recorded in the registry (GOG Galaxy and the offline installer), then their default folders (Galaxy: Program
// Files\GOG Galaxy\Games\Dragon Age Origins; the installer: C:\GOG Games\Dragon Age Origins); Linux and macOS -- the
// Heroic Games Launcher's GOG installs (gog_store/installed.json "install_path") and its default folder ~/Games/Heroic.
gog_dirs :: proc() -> [dynamic]string {
	r := make([dynamic]string, context.temp_allocator)
	names := []string{"Dragon Age Origins", "Dragon Age Origins - Ultimate Edition"}
	when ODIN_OS == .Windows {
		if p := registry_gog_path(); p != "" {append(&r, p)}
		for env in ([]string{"ProgramFiles(x86)", "ProgramFiles"}) {
			if v := os.get_env(env, context.temp_allocator); v != "" {for n in names {append(&r, pjoin({v, "GOG Galaxy", "Games", n}, context.temp_allocator))}}
		}
		sd := os.get_env("SystemDrive", context.temp_allocator)
		if sd == "" {sd = "C:"}
		for n in names {append(&r, pjoin({strings.concatenate({sd, `\`}, context.temp_allocator), "GOG Games", n}, context.temp_allocator))}
	} else {
		home := os.get_env("HOME", context.temp_allocator)
		cfgs: []string
		when ODIN_OS == .Darwin {
			cfgs = {pjoin({home, "Library", "Application Support", "heroic"}, context.temp_allocator)}
		} else {
			cfgs = {pjoin({home, ".config", "heroic"}, context.temp_allocator), pjoin({home, ".var", "app", "com.heroicgameslauncher.hgl", "config", "heroic"}, context.temp_allocator)}
		}
		for cfg in cfgs {
			d, err := os.read_entire_file(pjoin({cfg, "gog_store", "installed.json"}, context.temp_allocator), context.temp_allocator)
			if err != nil {continue}
			rest := string(d)
			for {
				at := strings.index(rest, `"install_path"`)
				if at < 0 {break}
				rest = rest[at + 14:]
				q := strings.index(rest, `"`)
				if q < 0 {break}
				rest = rest[q + 1:]
				e := strings.index(rest, `"`)
				if e < 0 {break}
				p, _ := strings.replace_all(rest[:e], `\/`, "/", context.temp_allocator)
				append(&r, p)
				rest = rest[e + 1:]
			}
		}
		for n in names {append(&r, pjoin({home, "Games", "Heroic", n}, context.temp_allocator))}
	}
	return r
}

// Steam's record of an install: steamapps/appmanifest_<app>.acf (two folders above it) whose "installdir" is the
// install's folder name -- the regional editions are told apart there. The runtime does the same
// (src/runtime/host_steam.c host_steam_manifest). Its path (temp), or "".
steam_manifest :: proc(game: string) -> string {
	name := filepath.base(game)
	context.allocator = context.temp_allocator // (filepath.dir allocates)
	steamapps := filepath.dir(filepath.dir(game))
	installdir :: proc(acf: string) -> string {
		d, err := os.read_entire_file(acf, context.temp_allocator)
		if err != nil {return ""}
		for line in strings.split_lines(string(d), context.temp_allocator) {
			l := strings.trim_space(line)
			if !strings.has_prefix(l, "\"installdir\"") {continue}
			v := strings.trim_space(l[12:])
			if len(v) >= 2 && v[0] == '"' && v[len(v) - 1] == '"' {return v[1:len(v) - 1]}
		}
		return ""
	}
	na := pjoin({steamapps, "appmanifest_47810.acf"}, context.temp_allocator)
	if strings.equal_fold(installdir(na), name) {return na}
	list, err := os.read_all_directory_by_path(steamapps, context.temp_allocator)
	if err != nil {return ""}
	for e in list {
		if strings.has_prefix(e.name, "appmanifest_") && strings.has_suffix(e.name, ".acf") && strings.equal_fold(installdir(e.fullpath), name) {return e.fullpath}
	}
	return ""
}

// What a Dragon Age: Origins folder must hold (any edition, any store: the names only, no bytes compared): the exe,
// the core package and the single-player module. Matched without case (a copy from Windows onto a case-sensitive disk).
GAME_REQUIRED :: [?]string{"bin_ship/DAOrigins.exe", "packages/core", "modules/single player"}

// the first of the required names the folder lacks ("" when it has them all)
game_missing :: proc(dir: string) -> string {
	for rel in GAME_REQUIRED {
		at := dir
		for part in strings.split(rel, "/", context.temp_allocator) {
			found := ""
			if list, err := os.read_all_directory_by_path(at, context.temp_allocator); err == nil {
				for e in list {if strings.equal_fold(e.name, part) {found = e.fullpath; break}}
			}
			if found == "" {return rel}
			at = found
		}
	}
	return ""
}

// DAOrigins.exe is the one file whose bytes matter: the translated code reads its data (its sections are loaded as the
// game's image), so they must be the build it was translated from. Only what the game itself checks when it starts
// (src/runtime/xrc_rt.c) is compared -- a FNV-1a 64 over the data ranges of the loaded image, the ranges and the hash
// read from the bundled dispatch table (gen/xrc_table.c) -- not the whole file: a 4GB (large address aware) patch, a
// new signature or other header bytes are fine (2026-12-20, a macOS player's GOG copy failed the whole-file SHA-256).
// Every other file of the install is used as it is, whatever its bytes (the middleware DLLs are the runtime's own C,
// src/runtime/hle_*.c -- none of the install's DLLs is loaded). The runtime ignores the exe's large-address flag
// (xrc_rt.c reserve_guest: DAO always gets the 2 GB layout), so a 4GB-patched exe runs as the original.
// The other GOG builds' DAOrigins.exe (2026-12-20, from GOG's public build manifests: the five builds GOG Galaxy offers
// hold one of two): 1.05 (hotfix) 2016-07-14, (dlc) 2016-07-19, (A) 2017-03 and the offline installer 2.0.0.3 have the
// translated one; 1.05 GOG 0.8 (2024-12) and 1.05 CompatCfg (2026-06, Galaxy's default) the same program with its load
// configuration changed -- the CPU affinity mask (cores 0 and 1) and the SafeSEH table off: Windows' loader settings,
// which the translation never reads. The same list in the runtime (src/runtime/xrc_rt.c xrc_other_editions).
OTHER_EDITIONS :: [?]struct {
	hash: u64,
	name: string,
}{{0x27ae30bf23ea4784, "GOG 1.05, 2024 and later builds (GOG 0.8, CompatCfg)"}}

check_game_exe :: proc(exe: string) -> (ok: bool, why: string, edition: string) {
	table, tok := bundle_read("gen/xrc_table.c", context.temp_allocator)
	if !tok {return false, "the launcher's sources are damaged (no dispatch table)", ""}
	t := string(table)
	at := strings.index(t, "xrc_hash_ranges[] = {")
	hat := strings.index(t, "xrc_data_hash = 0x")
	if at < 0 || hat < 0 || hat + 34 > len(t) {return false, "the launcher's sources are damaged (no exe check)", ""}
	want, _ := strconv.parse_u64_of_base(t[hat + 18:hat + 34], 16)
	Range :: struct {va, n: u32}
	ranges := make([dynamic]Range, context.temp_allocator)
	rest := t[at:]
	if e := strings.index(rest, "};"); e >= 0 {rest = rest[:e]}
	for line in strings.split_lines(rest, context.temp_allocator) {
		l := strings.trim_space(line)
		if !strings.has_prefix(l, "{0x") || len(l) < 12 {continue}
		va, _ := strconv.parse_u64_of_base(l[3:11], 16)
		comma := strings.index(l, ",")
		if comma < 0 {continue}
		n, _ := strconv.parse_u64(strings.trim(l[comma + 1:], " }"))
		append(&ranges, Range{u32(va), u32(n)})
	}
	if len(ranges) == 0 {return false, "the launcher's sources are damaged (no exe check)", ""}
	d, err := os.read_entire_file(exe, context.temp_allocator)
	if err != nil {return false, "it cannot be read", ""}
	u32le :: proc(d: []u8, o: int) -> u32 {return u32(d[o]) | u32(d[o + 1]) << 8 | u32(d[o + 2]) << 16 | u32(d[o + 3]) << 24}
	if len(d) < 0x400 || d[0] != 'M' || d[1] != 'Z' {return false, "it is not a Windows program", ""}
	pe := int(u32le(d, 0x3c))
	if pe < 0 || pe + 248 > len(d) || u32le(d, pe) != 0x4550 {return false, "it is damaged (no PE header)", ""}
	nsec := int(u32le(d, pe + 6) & 0xffff)
	base := u32le(d, pe + 24 + 28)
	sh := pe + 24 + int(u32le(d, pe + 20) & 0xffff)
	if sh + 40 * nsec > len(d) {return false, "it is damaged (its section table is cut short)", ""}
	// each range's bytes as the game loads them: a section's file bytes (its raw size, or its virtual size when that is
	// smaller), zeros past them
	h: u64 = 0xcbf29ce484222325
	for r in ranges {
		for k in 0 ..< r.n {
			a := r.va + k
			v: u8 = 0
			for i in 0 ..< nsec {
				o := sh + 40 * i
				sva := base + u32le(d, o + 12)
				vsz, rawsz, raw := u32le(d, o + 8), u32le(d, o + 16), u32le(d, o + 20)
				sz := rawsz < vsz || vsz == 0 ? rawsz : vsz
				if int(raw) + int(sz) > len(d) {sz = len(d) > int(raw) ? u32(len(d) - int(raw)) : 0}
				if a >= sva && a - sva < sz {v = d[int(raw) + int(a - sva)]}
			}
			h = (h ~ u64(v)) * 0x100000001b3
		}
	}
	for e in OTHER_EDITIONS {if h == e.hash {return true, "", "EN"}}
	if h != want {
		sum: [32]u8
		c: sha2.Context_256
		sha2.init_256(&c)
		sha2.update(&c, d)
		sha2.final(&c, sum[:])
		hex := strings.builder_make(context.temp_allocator)
		for b in sum[:8] {fmt.sbprintf(&hex, "%02x", b)}
		return false, fmt.tprintf("another build of the game than the one this was made from (data hash %016x, expected %016x; SHA-256 %s…): its program data differs, not just its header. DAORecomp is made from the GOG Ultimate Edition's DAOrigins.exe (1.05: every GOG build from 2016 on); a mod or patcher that changed more than its header needs the original exe back -- if yours is an unmodified copy from a store, please report the hashes above so that build can be supported", h, want, strings.to_string(hex)), ""
	}
	return true, "", "EN"
}

@(private = "file")
steam_path_from_registry :: proc() -> string {return registry_steam_path()}

// (Linux) the wine of each Proton Steam has: steamapps/common/Proton* in every library (the microSD card's too) and
// compatibilitytools.d/* (GE-Proton and the like) in Steam's folders. Proton 5.13 on keeps it in files/bin, older
// ones in dist/bin. Convert Movies uses it when no other Wine is installed: on a Steam Deck, SteamOS's system
// partition is read-only and too small for Wine's packages (and an update would wipe them), while any Deck that runs
// FF13 through Steam already has a Proton. Newest-looking name first.
proton_wines :: proc() -> [dynamic]string {
	dirs := make([dynamic]string, context.temp_allocator)
	add :: proc(dirs: ^[dynamic]string, parent: string, prefix: string) {
		list, err := os.read_all_directory_by_path(parent, context.temp_allocator)
		if err != nil {return}
		for e in list {if strings.has_prefix(e.name, prefix) {append(dirs, e.fullpath)}}
	}
	when ODIN_OS == .Linux {
		for lib in steam_libraries() {add(&dirs, pjoin({lib, "steamapps", "common"}, context.temp_allocator), "Proton")}
		for root in steam_roots() {add(&dirs, pjoin({root, "compatibilitytools.d"}, context.temp_allocator), "")}
	}
	slice.sort_by(dirs[:], proc(a, b: string) -> bool {return filepath.base(a) > filepath.base(b)})
	wines := make([dynamic]string, context.temp_allocator)
	for d in dirs {
		for sub in ([]string{"files", "dist"}) {
			p := pjoin({d, sub, "bin", "wine"}, context.temp_allocator)
			if file_exists(p) {append(&wines, p); break}
		}
	}
	return wines
}

// (Linux) when wine is a Proton's (files/bin/wine or dist/bin/wine beside a proton script): its files (dist) folder,
// whose libraries it needs (Steam normally gives it them through LD_LIBRARY_PATH: wine.odin wine_cmd); else ""
proton_dir :: proc(wine: string) -> string {
	up :: proc(p: string) -> string {i := strings.last_index_byte(p, '/'); return i > 0 ? p[:i] : p}
	files := up(up(wine)) // (.../files)
	if b := filepath.base(files); b != "files" && b != "dist" {return ""}
	if !file_exists(pjoin({up(files), "proton"}, context.temp_allocator)) {return ""}
	return files
}
