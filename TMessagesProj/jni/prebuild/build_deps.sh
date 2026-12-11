#!/usr/bin/env bash

set -o errexit

unset http_proxy https_proxy all_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY

declare -r api='21'
declare -r ndk="${ANDROID_NDK_HOME:-${ANDROID_SDK_ROOT:-${HOME}/Android/Sdk}/ndk/27.2.12479018}"
declare -r toolchain_directory="${TOOLCHAIN_DIRECTORY:-/var/tmp/tg-toolchain}"
declare -r work_directory="${WORK_DIRECTORY:-/var/tmp/tg-deps-build}"
declare -r abis="${ABIS:-arm64-v8a armeabi-v7a x86 x86_64}"
declare -r jobs="${JOBS:-$(nproc)}"
declare -r build="$(cc -dumpmachine)"
declare -r script_directory="$(dirname "$(realpath --canonicalize-existing "${BASH_SOURCE[0]}")")"
declare -r jni_directory="$(dirname "${script_directory}")"
declare -r webrtc_patch="${script_directory}/patches/webrtc-gcc.patch"
declare -r webrtc_directory="${jni_directory}/voip/webrtc"

git -C "${webrtc_directory}" apply "${webrtc_patch}"

case "$(uname --kernel-name)-$(uname --machine)" in
	Linux-x86_64)
		host_tag='linux-x86_64'
		;;
	Linux-aarch64|Linux-arm64)
		host_tag='linux-aarch64'
		;;
	Darwin-arm64)
		host_tag='darwin-arm64'
		;;
	Darwin-x86_64)
		host_tag='darwin-x86_64'
		;;
esac

declare -r toolchain="${ndk}/toolchains/llvm/prebuilt/${host_tag}"
declare -r lib_directory="${LIB_DIR:-${toolchain_directory}/lib}"
declare -r include_directory="${INCLUDE_DIR:-${toolchain_directory}/include}"
declare -r install_prefix="${INSTALL_PREFIX:-$(dirname "${lib_directory}")}"

export PATH="${toolchain_directory}/bin:${PATH}"

declare -r yasm_tarball='/var/tmp/yasm.tar.gz'
declare -r yasm_directory='/var/tmp/yasm-master'
declare -r ogg_tarball='/var/tmp/ogg.tar.gz'
declare -r ogg_directory='/var/tmp/ogg-master'
declare -r opus_tarball='/var/tmp/opus.tar.gz'
declare -r opus_directory='/var/tmp/opus-main'
declare -r opusfile_tarball='/var/tmp/opusfile.tar.gz'
declare -r opusfile_directory='/var/tmp/opusfile-master'
declare -r rnnoise_tarball='/var/tmp/rnnoise.tar.gz'
declare -r rnnoise_directory='/var/tmp/rnnoise-master'
declare -r boringssl_tarball='/var/tmp/boringssl.tar.gz'
declare -r boringssl_directory='/var/tmp/boringssl-main'
declare -r openh264_tarball='/var/tmp/openh264.tar.gz'
declare -r openh264_directory='/var/tmp/openh264-master'
declare -r libvpx_tarball='/var/tmp/libvpx.tar.gz'
declare -r libvpx_directory='/var/tmp/libvpx-main'
declare -r dav1d_tarball='/var/tmp/dav1d.tar.gz'
declare -r dav1d_directory='/var/tmp/dav1d-master'
declare -r ffmpeg_tarball='/var/tmp/ffmpeg.tar.gz'
declare -r ffmpeg_directory='/var/tmp/FFmpeg-master'
declare -r sqlite_tarball='/var/tmp/sqlite.tar.gz'
declare -r sqlite_directory='/var/tmp/sqlite-master'
declare -r td_tarball='/var/tmp/td.tar.gz'
declare -r td_directory='/var/tmp/td-master'
declare -r nova_tarball='/var/tmp/nova.tar.gz'
declare -r nova_directory='/var/tmp/nova-safe-main'

for dep in yasm ogg opus opusfile rnnoise boringssl openh264 libvpx dav1d ffmpeg sqlite td nova; do
	case "${dep}" in
		yasm)
			url='https://github.com/yasm/yasm/archive/master.tar.gz'
			tarball="${yasm_tarball}"
			directory="${yasm_directory}"
			;;
		ogg)
			url='https://github.com/xiph/ogg/archive/master.tar.gz'
			tarball="${ogg_tarball}"
			directory="${ogg_directory}"
			;;
		opus)
			url='https://github.com/xiph/opus/archive/main.tar.gz'
			tarball="${opus_tarball}"
			directory="${opus_directory}"
			;;
		opusfile)
			url='https://github.com/xiph/opusfile/archive/master.tar.gz'
			tarball="${opusfile_tarball}"
			directory="${opusfile_directory}"
			;;
		rnnoise)
			url='https://github.com/xiph/rnnoise/archive/master.tar.gz'
			tarball="${rnnoise_tarball}"
			directory="${rnnoise_directory}"
			;;
		boringssl)
			url='https://github.com/google/boringssl/archive/refs/heads/main.tar.gz'
			tarball="${boringssl_tarball}"
			directory="${boringssl_directory}"
			;;
		openh264)
			url='https://github.com/cisco/openh264/archive/refs/heads/master.tar.gz'
			tarball="${openh264_tarball}"
			directory="${openh264_directory}"
			;;
		libvpx)
			url='https://github.com/webmproject/libvpx/archive/refs/heads/main.tar.gz'
			tarball="${libvpx_tarball}"
			directory="${libvpx_directory}"
			;;
		dav1d)
			url='https://github.com/videolan/dav1d/archive/refs/heads/master.tar.gz'
			tarball="${dav1d_tarball}"
			directory="${dav1d_directory}"
			;;
		ffmpeg)
			url='https://github.com/FFmpeg/FFmpeg/archive/refs/heads/master.tar.gz'
			tarball="${ffmpeg_tarball}"
			directory="${ffmpeg_directory}"
			;;
		sqlite)
			url='https://github.com/sqlite/sqlite/archive/refs/heads/master.tar.gz'
			tarball="${sqlite_tarball}"
			directory="${sqlite_directory}"
			;;
		td)
			url='https://github.com/tdlib/td/archive/refs/heads/master.tar.gz'
			tarball="${td_tarball}"
			directory="${td_directory}"
			;;
		nova)
			url='https://github.com/TelegramMessenger/nova-safe/archive/refs/heads/main.tar.gz'
			tarball="${nova_tarball}"
			directory="${nova_directory}"
			;;
	esac

	if ! [ -f "${tarball}" ]; then
		curl \
			--url "${url}" \
			--retry '30' \
			--retry-delay '0' \
			--retry-all-errors \
			--retry-max-time '0' \
			--location \
			--silent \
			--output "${tarball}"
	fi

	if ! [ -d "${directory}" ]; then
		tar \
			--directory="$(dirname "${directory}")" \
			--extract \
			--file="${tarball}"
	fi
done

mkdir \
	--parents \
	"${lib_directory}" \
	"${include_directory}" \
	"${work_directory}"

cd \
	"${work_directory}"

for dep in yasm ogg opusfile rnnoise; do
	case "${dep}" in
		yasm)
			directory="${yasm_directory}"
			;;
		ogg)
			directory="${ogg_directory}"
			;;
		opusfile)
			directory="${opusfile_directory}"
			;;
		rnnoise)
			directory="${rnnoise_directory}"
			;;
	esac

	if ! [ -f "${directory}/configure" ]; then
		cd \
			"${directory}"
		autoreconf \
			--force \
			--install
		cd \
			"${work_directory}"
	fi
done

if ! [ -f "${opus_directory}/configure" ]; then
	cd \
		"${opus_directory}"
	./autogen.sh
	cd \
		"${work_directory}"
fi

[ -d "${yasm_directory}/build" ] || mkdir \
	--parents \
	"${yasm_directory}/build"

cd \
	"${yasm_directory}/build"

../configure \
	--build="${build}" \
	--host="${build}" \
	--prefix="${toolchain_directory}" \
	--enable-shared \
	--disable-static

make \
	--jobs='1' \
	all
make \
	install

cd \
	"${work_directory}"

for abi in ${abis}; do
	case "${abi}" in
		arm64-v8a)
			host='aarch64-linux-android'
			;;
		armeabi-v7a)
			host='armv7a-linux-androideabi'
			;;
		x86)
			host='i686-linux-android'
			;;
		x86_64)
			host='x86_64-linux-android'
			;;
	esac

	CC="${toolchain}/bin/${host}${api}-clang"
	CXX="${toolchain}/bin/${host}${api}-clang++"
	AR="${toolchain}/bin/llvm-ar"
	RANLIB="${toolchain}/bin/llvm-ranlib"
	STRIP="${toolchain}/bin/llvm-strip"
	NM="${toolchain}/bin/llvm-nm"
	LD="${toolchain}/bin/ld.lld"

	libdir="${lib_directory}/${abi}"
	includedir="${include_directory}/${abi}"

	configure_env=(
		"CC=${CC}"
		"CXX=${CXX}"
		"AR=${AR}"
		"RANLIB=${RANLIB}"
		"STRIP=${STRIP}"
		"NM=${NM}"
		"LD=${LD}"
	)

	[ -d "${ogg_directory}/build-${abi}" ] || mkdir \
		--parents \
		"${ogg_directory}/build-${abi}"

	cd \
		"${ogg_directory}/build-${abi}"

	env "${configure_env[@]}" \
		../configure \
		--build="${build}" \
		--host="${host}" \
		--prefix="${install_prefix}" \
		--libdir="${libdir}" \
		--includedir="${includedir}" \
		--disable-shared \
		--enable-static

	make \
		--jobs='1' \
		all
	make \
		install

	cd \
		"${work_directory}"

	[ -d "${opus_directory}/build-${abi}" ] || mkdir \
		--parents \
		"${opus_directory}/build-${abi}"

	cd \
		"${opus_directory}/build-${abi}"

	env "${configure_env[@]}" \
		../configure \
		--build="${build}" \
		--host="${host}" \
		--prefix="${install_prefix}" \
		--libdir="${libdir}" \
		--includedir="${includedir}" \
		--disable-shared \
		--enable-static \
		--disable-doc \
		--disable-extra-programs \
		--enable-dred

	make \
		--jobs='1' \
		all
	make \
		install

	cd \
		"${work_directory}"

	[ -d "${opusfile_directory}/build-${abi}" ] || mkdir \
		--parents \
		"${opusfile_directory}/build-${abi}"

	cd \
		"${opusfile_directory}/build-${abi}"

	env "${configure_env[@]}" \
		DEPS_CFLAGS="-I${includedir} -I${includedir}/opus" \
		DEPS_LIBS="-L${libdir} -lopus -logg" \
		../configure \
		--build="${build}" \
		--host="${host}" \
		--prefix="${install_prefix}" \
		--libdir="${libdir}" \
		--includedir="${includedir}" \
		--disable-shared \
		--enable-static \
		--disable-http \
		--disable-examples \
		--disable-doc

	make \
		--jobs='1' \
		all
	make \
		install

	cd \
		"${work_directory}"

	[ -d "${rnnoise_directory}/build-${abi}" ] || mkdir \
		--parents \
		"${rnnoise_directory}/build-${abi}"

	cd \
		"${rnnoise_directory}/build-${abi}"

	env "${configure_env[@]}" \
		../configure \
		--build="${build}" \
		--host="${host}" \
		--prefix="${install_prefix}" \
		--libdir="${libdir}" \
		--includedir="${includedir}" \
		--disable-shared \
		--enable-static \
		--disable-examples

	make \
		--jobs='1' \
		all
	make \
		install

	cd \
		"${work_directory}"
done

for abi in ${abis}; do
	rm \
		--recursive \
		--force \
		"${work_directory}/boringssl/${abi}"
	mkdir \
		--parents \
		"${work_directory}/boringssl/${abi}"

	cd \
		"${work_directory}/boringssl/${abi}"

	env CMAKE_GENERATOR=Ninja cmake \
		"${boringssl_directory}" \
		-DCMAKE_TOOLCHAIN_FILE="${ndk}/build/cmake/android.toolchain.cmake" \
		-DANDROID_ABI="${abi}" \
		-DANDROID_PLATFORM="android-${api}" \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_INSTALL_PREFIX="${install_prefix}" \
		-DCMAKE_INSTALL_LIBDIR="${lib_directory}/${abi}" \
		-DCMAKE_INSTALL_INCLUDEDIR="${include_directory}/${abi}" \
		-DCMAKE_INSTALL_BINDIR="${work_directory}/boringssl/${abi}/bin" \
		-DBUILD_SHARED_LIBS=OFF

	cmake \
		--build . \
		--target crypto ssl bssl \
		--parallel "${jobs}"
	cmake \
		--install .

	cd \
		"${work_directory}"
done

for abi in ${abis}; do
	case "${abi}" in
		arm64-v8a)
			arch='arm64'
			;;
		armeabi-v7a)
			arch='arm'
			;;
		x86)
			arch='x86'
			;;
		x86_64)
			arch='x86_64'
			;;
	esac

	rm \
		--recursive \
		--force \
		"${work_directory}/openh264/${abi}"
	mkdir \
		--parents \
		"${work_directory}/openh264/${abi}"
	tar \
		--directory="${work_directory}/openh264/${abi}" \
		--extract \
		--file="${openh264_tarball}" \
		--strip-components='1'
	sed \
		--in-place \
		's/-fpic/-fPIC/' \
		"${work_directory}/openh264/${abi}/build/platform-android.mk"

	make \
		--directory="${work_directory}/openh264/${abi}" \
		--jobs="${jobs}" \
		V=No \
		OS=android \
		ARCH="${arch}" \
		NDKROOT="${ndk}" \
		TARGET="android-${api}" \
		NDKLEVEL="${api}" \
		BUILDTYPE=Release \
		ENABLEPIC=Yes \
		PREFIX="${install_prefix}" \
		LIBDIR_NAME="lib/${abi}" \
		install-static-lib
done

for abi in ${abis}; do
	case "${abi}" in
		arm64-v8a)
			target='arm64-android-gcc'
			cc_target='aarch64-linux-android'
			runtime_cpu_detect='--disable-runtime-cpu-detect'
			assembler=''
			neon_asm='--disable-neon-asm'
			;;
		armeabi-v7a)
			target='armv7-android-gcc'
			cc_target='armv7a-linux-androideabi'
			runtime_cpu_detect='--disable-runtime-cpu-detect'
			assembler=''
			neon_asm='--disable-neon-asm'
			;;
		x86)
			target='x86-android-gcc'
			cc_target='i686-linux-android'
			runtime_cpu_detect='--enable-runtime-cpu-detect'
			assembler='--as=nasm'
			neon_asm=''
			;;
		x86_64)
			target='x86_64-android-gcc'
			cc_target='x86_64-linux-android'
			runtime_cpu_detect='--enable-runtime-cpu-detect'
			assembler='--as=nasm'
			neon_asm=''
			;;
	esac

	CC="${toolchain}/bin/${cc_target}${api}-clang"
	CXX="${toolchain}/bin/${cc_target}${api}-clang++"
	LD="${toolchain}/bin/${cc_target}${api}-clang"
	AR="${toolchain}/bin/llvm-ar"
	NM="${toolchain}/bin/llvm-nm"
	STRIP="${toolchain}/bin/llvm-strip"
	READELF="${toolchain}/bin/llvm-readelf"

	libvpx_env=(
		"CC=${CC}"
		"CXX=${CXX}"
		"LD=${LD}"
		"AR=${AR}"
		"ARFLAGS=crsD"
		"NM=${NM}"
		"STRIP=${STRIP}"
		"READELF=${READELF}"
	)

	if [ "${abi}" = 'arm64-v8a' ] || [ "${abi}" = 'armeabi-v7a' ]; then
		libvpx_env+=("AS=${CC}")
	fi

	rm \
		--recursive \
		--force \
		"${work_directory}/libvpx/${abi}"
	mkdir \
		--parents \
		"${work_directory}/libvpx/${abi}/build"

	cd \
		"${work_directory}/libvpx/${abi}/build"

	env "${libvpx_env[@]}" \
		"${libvpx_directory}/configure" \
		--target="${target}" \
		--prefix="${install_prefix}" \
		--libdir="${lib_directory}/${abi}" \
		--disable-shared \
		--enable-static \
		--enable-optimizations \
		--enable-multithread \
		--disable-examples \
		--disable-tools \
		--disable-docs \
		--disable-unit-tests \
		--disable-install-bins \
		--disable-install-docs \
		--disable-debug \
		--enable-vp8 \
		--enable-vp9 \
		--enable-vp8-decoder \
		--enable-vp8-encoder \
		--enable-vp9-decoder \
		--enable-vp9-encoder \
		"${runtime_cpu_detect}" \
		--enable-realtime-only \
		--enable-small \
		--enable-better-hw-compatibility \
		--disable-webm-io \
		--size-limit=4096x4096 \
		--log="${work_directory}/libvpx/${abi}/config.log" \
		--enable-pic \
		${assembler} \
		${neon_asm}

	make \
		--jobs="${jobs}"
	make \
		install

	cd \
		"${work_directory}"
done

for abi in ${abis}; do
	case "${abi}" in
		arm64-v8a)
			cc_target='aarch64-linux-android'
			cpu_family='aarch64'
			cpu='armv8-a'
			;;
		armeabi-v7a)
			cc_target='armv7a-linux-androideabi'
			cpu_family='arm'
			cpu='armv7-a'
			;;
		x86)
			cc_target='i686-linux-android'
			cpu_family='x86'
			cpu='i686'
			;;
		x86_64)
			cc_target='x86_64-linux-android'
			cpu_family='x86_64'
			cpu='x86_64'
			;;
	esac

	rm \
		--recursive \
		--force \
		"${work_directory}/dav1d/${abi}"
	mkdir \
		--parents \
		"${work_directory}/dav1d/${abi}"

	cat > "${work_directory}/dav1d/${abi}/cross.ini" <<CROSS
[binaries]
c = '${toolchain}/bin/${cc_target}${api}-clang'
ar = '${toolchain}/bin/llvm-ar'
strip = '${toolchain}/bin/llvm-strip'
ranlib = '${toolchain}/bin/llvm-ranlib'
nm = '${toolchain}/bin/llvm-nm'
pkg-config = 'pkg-config'

[host_machine]
system = 'android'
cpu_family = '${cpu_family}'
cpu = '${cpu}'
endian = 'little'

[properties]
needs_exe_wrapper = true

[built-in options]
c_link_args = ['-Wl,--gc-sections']
CROSS

	meson setup \
		"${work_directory}/dav1d/${abi}/build" \
		"${dav1d_directory}" \
		--cross-file "${work_directory}/dav1d/${abi}/cross.ini" \
		--prefix "${install_prefix}" \
		--libdir "${lib_directory}/${abi}" \
		--includedir "${include_directory}/${abi}" \
		--buildtype release \
		--default-library static \
		-Db_ndebug=true \
		-Db_lto=false \
		-Denable_tools=false \
		-Denable_examples=false \
		-Denable_tests=false \
		-Denable_docs=false \
		-Denable_asm=true

	cd \
		"${work_directory}/dav1d/${abi}/build"

	ninja
	ninja \
		install

	cd \
		"${work_directory}"
done

for abi in ${abis}; do
	case "${abi}" in
		arm64-v8a)
			arch='aarch64'
			cc_target='aarch64-linux-android'
			ffmpeg_extra=''
			;;
		armeabi-v7a)
			arch='arm'
			cc_target='armv7a-linux-androideabi'
			ffmpeg_extra='--enable-neon'
			;;
		x86)
			arch='x86'
			cc_target='i686-linux-android'
			ffmpeg_extra='--enable-runtime-cpudetect --disable-avx --disable-mmx --disable-inline-asm --disable-x86asm'
			;;
		x86_64)
			arch='x86_64'
			cc_target='x86_64-linux-android'
			ffmpeg_extra='--enable-runtime-cpudetect --disable-avx --disable-mmx --disable-inline-asm'
			;;
	esac

	rm \
		--recursive \
		--force \
		"${work_directory}/ffmpeg/${abi}"
	mkdir \
		--parents \
		"${work_directory}/ffmpeg/${abi}/build"

	cd \
		"${work_directory}/ffmpeg/${abi}/build"

	env PKG_CONFIG_PATH="${lib_directory}/${abi}/pkgconfig" \
		PKG_CONFIG_LIBDIR="${lib_directory}/${abi}/pkgconfig" \
		"${ffmpeg_directory}/configure" \
		--prefix="${install_prefix}/${abi}" \
		--libdir="${lib_directory}/${abi}" \
		--incdir="${include_directory}/${abi}" \
		--target-os=android \
		--arch="${arch}" \
		--enable-cross-compile \
		--cc="${toolchain}/bin/${cc_target}${api}-clang" \
		--cxx="${toolchain}/bin/${cc_target}${api}-clang++" \
		--ar="${toolchain}/bin/llvm-ar" \
		--nm="${toolchain}/bin/llvm-nm" \
		--ranlib="${toolchain}/bin/llvm-ranlib" \
		--strip="${toolchain}/bin/llvm-strip" \
		--sysroot="${toolchain}/sysroot" \
		--enable-static \
		--disable-shared \
		--enable-optimizations \
		--enable-pthreads \
		--disable-doc \
		--disable-debug \
		--disable-programs \
		--disable-avdevice \
		--disable-avfilter \
		--disable-network \
		--disable-autodetect \
		--disable-everything \
		--enable-avcodec \
		--enable-avformat \
		--enable-avutil \
		--enable-swscale \
		--enable-swresample \
		--enable-protocol=file \
		--enable-decoder=h264 \
		--enable-decoder=hevc \
		--enable-decoder=mpeg4 \
		--enable-decoder=mjpeg \
		--enable-decoder=gif \
		--enable-decoder=alac \
		--enable-decoder=libopus \
		--enable-decoder=mp3 \
		--enable-decoder=aac \
		--enable-decoder=flac \
		--enable-demuxer=mov \
		--enable-demuxer=gif \
		--enable-demuxer=ogg \
		--enable-demuxer=matroska \
		--enable-demuxer=mp3 \
		--enable-demuxer=aac \
		--enable-muxer=matroska \
		--enable-bsf=vp9_superframe \
		--enable-bsf=vp9_raw_reorder \
		--enable-libvpx \
		--enable-libdav1d \
		--enable-libopus \
		--enable-decoder=libdav1d \
		--enable-decoder=libvpx_vp9 \
		--enable-encoder=libvpx_vp9 \
		--enable-decoder=libvpx_vp8 \
		--enable-encoder=libvpx_vp8 \
		--enable-parser=h264 \
		--enable-parser=hevc \
		--enable-parser=mpeg4video \
		--enable-parser=mpegaudio \
		--enable-parser=aac \
		--enable-parser=opus \
		--enable-parser=av1 \
		--enable-parser=gif \
		--pkg-config-flags=--static \
		--disable-zlib \
		--enable-small \
		${ffmpeg_extra} \
		--extra-cflags="-I${include_directory}/${abi} -I${install_prefix}/include" \
		--extra-ldflags="-Wl,-Bsymbolic -L${lib_directory}/${abi}" \
		--extra-libs="-ldav1d -lvpx -lopus -lm -ldl"

	make \
		--jobs="${jobs}"
	make \
		install

	cd \
		"${work_directory}"
done

mkdir \
	--parents \
	"${work_directory}/sqlite/amalgamation"

cd \
	"${work_directory}/sqlite/amalgamation"

"${sqlite_directory}/configure" \
	--prefix="${install_prefix}" \
	--disable-tcl
make \
	sqlite3.c

cd \
	"${work_directory}"

for abi in ${abis}; do
	case "${abi}" in
		arm64-v8a)
			cc_target='aarch64-linux-android'
			;;
		armeabi-v7a)
			cc_target='armv7a-linux-androideabi'
			;;
		x86)
			cc_target='i686-linux-android'
			;;
		x86_64)
			cc_target='x86_64-linux-android'
			;;
	esac

	rm \
		--force \
		"${work_directory}/sqlite/${abi}.o"

	"${toolchain}/bin/${cc_target}${api}-clang" \
		-c "${work_directory}/sqlite/amalgamation/sqlite3.c" \
		-o "${work_directory}/sqlite/${abi}.o" \
		-ffunction-sections \
		-fdata-sections \
		-fvisibility=hidden \
		-fno-strict-aliasing \
		-w \
		-std=c11 \
		-DHAVE_STRCHRNUL=0 \
		-DANDROID \
		-D_LARGEFILE_SOURCE=1 \
		-DNULL=0 \
		-DSOCKLEN_T=socklen_t \
		-DLOCALE_NOT_USED \
		-DANDROID_NDK \
		-DDISABLE_IMPORTGL \
		-DAVOID_TABLES \
		-DANDROID_TILE_BASED_DECODE \
		-DANDROID_ARMV6_IDCT

	"${toolchain}/bin/llvm-ar" \
		rcs \
		"${lib_directory}/${abi}/libsqlite.a" \
		"${work_directory}/sqlite/${abi}.o"
done

mkdir \
	--parents \
	"${include_directory}/sqlite"
make \
	--directory="${work_directory}/sqlite/amalgamation" \
	install-headers \
	includedir="${include_directory}/sqlite"

rm \
	--recursive \
	--force \
	"${work_directory}/tdlib/native"
mkdir \
	--parents \
	"${work_directory}/tdlib/native"

cd \
	"${work_directory}/tdlib/native"

env CMAKE_GENERATOR=Ninja cmake \
	"${td_directory}" \
	-DCMAKE_BUILD_TYPE=Release \
	-DTD_GENERATE_SOURCE_FILES=ON

cmake \
	--build . \
	--parallel "${jobs}"

cd \
	"${work_directory}"

for abi in ${abis}; do
	rm \
		--recursive \
		--force \
		"${work_directory}/tdlib/${abi}"
	mkdir \
		--parents \
		"${work_directory}/tdlib/${abi}"

	cd \
		"${work_directory}/tdlib/${abi}"

	env CMAKE_GENERATOR=Ninja cmake \
		"${td_directory}" \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_TOOLCHAIN_FILE="${ndk}/build/cmake/android.toolchain.cmake" \
		-DANDROID_ABI="${abi}" \
		-DANDROID_PLATFORM="android-${api}" \
		-DANDROID_STL=c++_static \
		-DCMAKE_INSTALL_PREFIX="${install_prefix}" \
		-DCMAKE_INSTALL_LIBDIR="${lib_directory}/${abi}" \
		-DCMAKE_INSTALL_INCLUDEDIR="${include_directory}/${abi}" \
		-DTD_INSTALL_SHARED_LIBRARIES=OFF \
		-DOPENSSL_INCLUDE_DIR="${boringssl_directory}/include" \
		-DOPENSSL_SSL_LIBRARY="${lib_directory}/${abi}/libssl.a" \
		-DOPENSSL_CRYPTO_LIBRARY="${lib_directory}/${abi}/libcrypto.a"

	cmake \
		--build . \
		--target tde2e tdutils \
		--parallel "${jobs}"

	cmake \
		-P "${work_directory}/tdlib/${abi}/tdutils/cmake_install.cmake"
	cmake \
		-P "${work_directory}/tdlib/${abi}/tde2e/cmake_install.cmake"

	cd \
		"${work_directory}"
done

cd \
	"${nova_directory}"

rustc_path="$(rustup which rustc)"
nova_target_directory="${work_directory}/nova/target"

rust_sysroot="$("${rustc_path}" --print sysroot)"

for abi in ${abis}; do
	case "${abi}" in
		arm64-v8a)
			rust_target='aarch64-linux-android'
			overflow_checks='false'
			;;
		armeabi-v7a)
			rust_target='armv7-linux-androideabi'
			overflow_checks='true'
			;;
		x86)
			rust_target='i686-linux-android'
			overflow_checks='true'
			;;
		x86_64)
			rust_target='x86_64-linux-android'
			overflow_checks='false'
			;;
	esac

	if ! rustup target list --installed | grep --quiet --line-regexp "${rust_target}"; then
		rustup target add \
			"${rust_target}"
	fi

	nova_rustflags="--remap-path-prefix=${nova_directory}=/nova --remap-path-prefix=${nova_target_directory}=/nova-target --remap-path-prefix=${rust_sysroot}=/rust-sysroot -Cdebuginfo=0"

	env -u CARGO_ENCODED_RUSTFLAGS \
		RUSTC="${rustc_path}" \
		CARGO_TARGET_DIR="${nova_target_directory}" \
		CARGO_INCREMENTAL=0 \
		NOVA_EMBED_COMMIT='unknown' \
		RUSTFLAGS="${nova_rustflags}" \
		CARGO_PROFILE_RELEASE_OVERFLOW_CHECKS="${overflow_checks}" \
		cargo rustc \
			--package nova_embed_ffi \
			--lib \
			--locked \
			--profile release \
			--target "${rust_target}" \
			--crate-type staticlib

	install \
		--mode='0644' \
		"${nova_target_directory}/${rust_target}/release/libnova_embed_ffi.a" \
		"${lib_directory}/${abi}/libnova_embed_ffi.a"
done

cd \
	"${work_directory}"

mkdir \
	--parents \
	"${include_directory}/nova"
install \
	--mode='0644' \
	"${nova_directory}/nova_embed_ffi/include/nova_engine.h" \
	"${include_directory}/nova/nova_engine.h"

cd \
	"${jni_directory}/rust-bundle"

rustc_path="$(rustup which rustc)"
rust_bundle_target_directory="${work_directory}/rust-bundle/target"

rust_sysroot="$("${rustc_path}" --print sysroot)"

for abi in ${abis}; do
	case "${abi}" in
		arm64-v8a)
			rust_target='aarch64-linux-android'
			clang_target='aarch64-linux-android'
			;;
		armeabi-v7a)
			rust_target='armv7-linux-androideabi'
			clang_target='armv7a-linux-androideabi'
			;;
		x86)
			rust_target='i686-linux-android'
			clang_target='i686-linux-android'
			;;
		x86_64)
			rust_target='x86_64-linux-android'
			clang_target='x86_64-linux-android'
			;;
	esac

	rustflags="--remap-path-prefix=${jni_directory}=/jni --remap-path-prefix=${rust_bundle_target_directory}=/rust-bundle-target --remap-path-prefix=${rust_sysroot}=/rust-sysroot -Cdebuginfo=0"

	if [ "${abi}" = 'arm64-v8a' ]; then
		rustflags="${rustflags} --cfg aes_armv8"
	fi

	if [ "${abi}" = 'armeabi-v7a' ]; then
		rustflags="${rustflags} -Ctarget-feature=+neon"
	fi

	target_env="$(printf '%s' "${rust_target}" | tr '-' '_')"
	target_key="$(printf '%s' "${rust_target}" | tr '[:lower:]-' '[:upper:]_')"

	env -u CARGO_ENCODED_RUSTFLAGS \
		RUSTC="${rustc_path}" \
		CARGO_TARGET_DIR="${rust_bundle_target_directory}" \
		CARGO_INCREMENTAL=0 \
		RUSTFLAGS="${rustflags}" \
		"CC_${target_env}=${toolchain}/bin/${clang_target}${api}-clang" \
		"CXX_${target_env}=${toolchain}/bin/${clang_target}${api}-clang++" \
		"AR_${target_env}=${toolchain}/bin/llvm-ar" \
		"CARGO_TARGET_${target_key}_LINKER=${toolchain}/bin/${clang_target}${api}-clang" \
		cargo build \
			--lib \
			--locked \
			--profile release \
			--target "${rust_target}"

	"${toolchain}/bin/ld.lld" \
		--relocatable \
		--whole-archive \
		"${rust_bundle_target_directory}/${rust_target}/release/libtgrust.a" \
		--output="${rust_bundle_target_directory}/${rust_target}/release/tgrust.o"
	objcopy="${toolchain}/bin/${clang_target}-objcopy"
	if ! [ -x "${objcopy}" ]; then
		objcopy="${toolchain}/bin/llvm-objcopy"
	fi
	"${objcopy}" \
		--wildcard \
		--keep-global-symbol='tlottie_*' \
		--keep-global-symbol='tinyasr_*' \
		--keep-global-symbol='tinylid_*' \
		--keep-global-symbol='mt_*' \
		--keep-global-symbol='uniffi_*' \
		--keep-global-symbol='UNIFFI_*' \
		--keep-global-symbol='ffi_wallet_*' \
		--keep-global-symbol='ffi_gram_*' \
		"${rust_bundle_target_directory}/${rust_target}/release/tgrust.o"

	rm \
		--force \
		"${lib_directory}/${abi}/libtgrust.a"
	"${toolchain}/bin/llvm-ar" \
		rcD \
		"${lib_directory}/${abi}/libtgrust.a" \
		"${rust_bundle_target_directory}/${rust_target}/release/tgrust.o"
done

cd \
	"${work_directory}"

mkdir \
	--parents \
	"${include_directory}/tinyasr" \
	"${include_directory}/mtproto_engine"
install \
	--mode='0644' \
	"${jni_directory}/tinyasr/include/tinyasr.h" \
	"${include_directory}/tinyasr/tinyasr.h"
install \
	--mode='0644' \
	"${jni_directory}/mtproto-engine/crates/mtproto-ffi/include/mtproto_engine.h" \
	"${include_directory}/mtproto_engine/mtproto_engine.h"

cd \
	"${jni_directory}/gram-wallet"

rustc_path="$(rustup which rustc)"
wallet_target_directory="${work_directory}/wallet"

rust_sysroot="$("${rustc_path}" --print sysroot)"
rust_cargo_home="${CARGO_HOME:-${HOME}/.cargo}"

wallet_rustflags="--remap-path-prefix=${jni_directory}/wallet-engine=/wallet-engine --remap-path-prefix=${jni_directory}/gram-wallet=/gram-wallet --remap-path-prefix=${wallet_target_directory}=/wallet-engine-target --remap-path-prefix=${rust_sysroot}=/rust-sysroot --remap-path-prefix=${rust_cargo_home}=/cargo-home -Cdebuginfo=0"

env -u CARGO_ENCODED_RUSTFLAGS \
	RUSTC="${rustc_path}" \
	CARGO_INCREMENTAL=0 \
	RUSTFLAGS="${wallet_rustflags}" \
	cargo rustc \
		--manifest-path "${jni_directory}/gram-wallet/Cargo.toml" \
		--target-dir "${wallet_target_directory}/host" \
		--locked \
		--release \
		--lib \
		--crate-type cdylib

mkdir \
	--parents \
	"${include_directory}/wallet-engine"

env -u CARGO_ENCODED_RUSTFLAGS \
	RUSTC="${rustc_path}" \
	CARGO_INCREMENTAL=0 \
	RUSTFLAGS="${wallet_rustflags}" \
	cargo run \
		--manifest-path "${jni_directory}/wallet-engine/bindgen/cpp/bindgen/Cargo.toml" \
		--target-dir "${wallet_target_directory}/bindgen" \
		--locked \
		-- \
		--library \
		--out-dir "${include_directory}/wallet-engine" \
		"${wallet_target_directory}/host/release/libgram_wallet.so"

cd \
	"${work_directory}"

mkdir \
	--parents \
	"${jni_directory}/prebuild/lib" \
	"${jni_directory}/prebuild/include"

if [[ "$(realpath --canonicalize-existing "${lib_directory}")" != "$(realpath --canonicalize-existing "${jni_directory}/prebuild/lib")" ]]; then
	for abi in ${abis}; do
		rm \
			--recursive \
			--force \
			"${jni_directory}/prebuild/lib/${abi}"
		ln \
			--symbolic \
			"${lib_directory}/${abi}" \
			"${jni_directory}/prebuild/lib/${abi}"
	done
fi

if [[ "$(realpath --canonicalize-existing "${include_directory}")" != "$(realpath --canonicalize-existing "${jni_directory}/prebuild/include")" ]]; then
	for abi in ${abis}; do
		rm \
			--recursive \
			--force \
			"${jni_directory}/prebuild/include/${abi}"
		ln \
			--symbolic \
			"${include_directory}/${abi}" \
			"${jni_directory}/prebuild/include/${abi}"
	done
	for name in mtproto_engine nova sqlite tinyasr wallet-engine; do
		rm \
			--recursive \
			--force \
			"${jni_directory}/prebuild/include/${name}"
		ln \
			--symbolic \
			"${include_directory}/${name}" \
			"${jni_directory}/prebuild/include/${name}"
	done
fi
