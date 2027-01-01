# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake git-r3 linux-mod-r1

DESCRIPTION="Experimental Linux file system: kernel module, tools and optimization daemon"
HOMEPAGE="https://github.com/gcampagnoli/hyperfs"
# The repository is private: the user running the fetch needs SSH access to it,
# or can point EGIT_OVERRIDE_REPO_GIT_GITHUB_COM_GCAMPAGNOLI_HYPERFS at a local clone.
EGIT_REPO_URI="git@github.com:gcampagnoli/hyperfs.git"
EGIT_COMMIT="v${PV}"

LICENSE="GPL-2+"
SLOT="0"
KEYWORDS="~amd64"
IUSE="mtkahypar test"
RESTRICT="!test? ( test )"

COMMON_DEPEND="
	app-arch/zstd:=
	dev-libs/blake3:=
	mtkahypar? ( sci-libs/mt-kahypar:= )
"
DEPEND="${COMMON_DEPEND}"
RDEPEND="${COMMON_DEPEND}"

CMAKE_USE_DIR="${S}/user"
CMAKE_BUILD_TYPE="Release"

# Tested with 6.18.32 and 6.19.9.
MODULES_KERNEL_MIN=6.18
CONFIG_CHECK="~CRC32 ~ZSTD_DECOMPRESS"

pkg_setup() {
	linux-mod-r1_pkg_setup
}

src_prepare() {
	# The build links Mt-KaHyPar whenever its header is installed: follow the USE flag.
	if ! use mtkahypar; then
		sed -i -e 's/^if(MtKaHyPar_FOUND OR .*)$/if(FALSE)/' user/CMakeLists.txt || die
		grep -q '^if(FALSE)$' user/CMakeLists.txt || die "Mt-KaHyPar condition not found"
	fi
	cmake_src_prepare
}

src_configure() {
	local mycmakeargs=(
		# Use the system dev-libs/blake3 instead of cloning BLAKE3 during the build.
		-DFETCHCONTENT_FULLY_DISCONNECTED=ON
		-DFETCHCONTENT_TRY_FIND_PACKAGE_MODE=ALWAYS
	)
	cmake_src_configure
}

src_compile() {
	local modlist=( {hyperfs,hyperfs_codec_hex,hyperfs_codec_mp3}=fs:kmod )
	local modargs=( KDIR="${KV_OUT_DIR}" )
	linux-mod-r1_src_compile

	local targets=( hyperfs-cli hyperfs-ctl hyperfsd hyperfs-mp3 hyperfs-formats
		hyperfs-dictstat hfsfmt_headers hfsfmt_mp3 )
	use test && targets+=( hyperfd-unittest hyperfd-classifier-test )
	cmake_build "${targets[@]}"
}

src_test() {
	"${BUILD_DIR}"/hyperfd-unittest || die "hyperfd-unittest failed"
	"${BUILD_DIR}"/hyperfd-classifier-test || die "hyperfd-classifier-test failed"
}

src_install() {
	linux-mod-r1_src_install

	local bin
	for bin in hyperfs hyperfs-ctl hyperfsd hyperfs-mp3 hyperfs-formats hyperfs-dictstat; do
		dobin "${BUILD_DIR}/${bin}"
	done
	# hyperfs selects the command from the name it is called with.
	for bin in mkfs.hyperfs fsck.hyperfs hyperfs-import hyperfs-export hyperfs-dump hyperfs-rollback; do
		dosym hyperfs "/usr/bin/${bin}"
	done

	exeinto "/usr/$(get_libdir)/hyperfs/formats"
	doexe "${BUILD_DIR}"/formats/*.so

	einstalldocs
	dodoc -r docs/.
}

pkg_postinst() {
	linux-mod-r1_pkg_postinst

	ewarn "HyperFS is a research prototype: it has only been tested in virtual machines."
	ewarn "Do not use it for data you cannot lose. The on-disk format may still change."
	elog "Format plugins for 'hyperfsd --identify' are in"
	elog "${EPREFIX}/usr/$(get_libdir)/hyperfs/formats"
}
