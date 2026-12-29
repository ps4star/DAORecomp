# launcher/bundle_sources.sh -- sourced by launcher/build.sh and launcher/publish.sh (2026-12-17). bundle_sources GEN
# prints, one per line, the SRC=DEST pairs this game's launcher bundle must hold byte for byte: the gen's pages and
# table, the runtime, xrc.h, the Vulkan and FFmpeg headers, the PGO profile, and the hand-written override routines from
# where they are edited (since 2026-12-23 DAORecomp's own xrc_dao/overrides, not xrc_work's older copy: a gen copies them when it is made, so one edited later makes that gen
# stale). ff13decomp2's tools/bundle_verify/release_check.sh checks a launcher against them (bundle_check).
PROFDATA=dao.profdata # (DAORecomp: none yet -- carried when build/pgo/dao.profdata is there)
# (DAORecomp: the exe's folder, and -- only when the bundle carries them, LAUNCHER_DLL_TRANSLATIONS=1 -- each translated
# middleware DLL's: xrc/dll_<tag>, tools/dlls.txt. Since 12-19 every DLL is hand-written C and launcher/build.sh packs
# a gen without them)
OVR_DIRS="/mnt/c/Users/psivstar/Documents/proj/DAORecomp/xrc_dao/overrides/Dragon Age Origins"
if [ -n "${LAUNCHER_DLL_TRANSLATIONS:-}" ]; then
	OVR_DIRS="$OVR_DIRS
$(for d in xrc/dll_*; do [ -d "$d" ] && printf '%s\n' "$(pwd)/$d"; done)"
fi
bundle_sources() {
	echo "$1/src=gen/src"
	echo "$1/xrc_table.c=gen/xrc_table.c"
	[ ! -d "$1/match" ] || echo "$1/match=gen/match"
	echo "src/runtime=runtime"
	echo "src/include/xrc.h=include/xrc.h"
	echo "third_party/vulkan/include=vulkan/include"
	echo "third_party/ffmpeg/include=ffmpeg/include"
	[ ! -f "build/pgo/$PROFDATA" ] || echo "build/pgo/$PROFDATA=pgo/$PROFDATA"
	echo "$OVR_DIRS" | while IFS= read -r d; do
		for f in "$d"/*.c "$d"/*.h; do [ ! -f "$f" ] || echo "$f=gen/src/overrides/${f##*/}"; done
	done
}
# bundle_check [--compile] FILE GEN: FILE (a launcher, a bundle.bin or bundle_macos.bin) against bundle_sources GEN
bundle_check() {
	c=""; [ "$1" = --compile ] && { c=--compile; shift; }
	case "$1" in
	*linux_arm64*)
		# (the Linux ARM64 launcher carries no FFmpeg program -- nothing of Convert Movies for DAO -- and release_check.sh
		# has no way to say so: its step 1 here, ff13decomp2's bundle_verify.exe with --no-ffmpeg; its compile step
		# covers the x86-64 targets, which the other launchers' checks already compile)
		BV="${FF13DECOMP:-$HOME/proj/ff13decomp2}/build/bundle_verify.exe"
		echo "release_check: $1 (Linux ARM64: no FFmpeg program)"
		bundle_sources "$2" | while IFS= read -r a; do printf '%s=%s\0' "$(wslpath -m "${a%=*}")" "${a##*=}"; done |
			xargs -0 "$BV" "$(wslpath -m "$1")" --no-ffmpeg > /tmp/daorecomp_bv_arm64.out 2>&1
		rc=$?
		grep -v '^bundle_verify: FFmpeg present$' /tmp/daorecomp_bv_arm64.out | sed 's/^/  /' | tail -40
		[ $rc = 0 ] || { echo "release_check: $1 is incomplete or does not hold the current sources (above) -- build it again"; return 1; }
		return 0 ;;
	esac
	bundle_sources "$2" | tr '\n' '\0' | xargs -0 sh "${FF13DECOMP:-$HOME/proj/ff13decomp2}/tools/bundle_verify/release_check.sh" $c "$1"
}
