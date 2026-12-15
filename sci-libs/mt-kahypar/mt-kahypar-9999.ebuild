# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake flag-o-matic git-r3

DESCRIPTION="Multi-threaded hypergraph and graph partitioner (shared library, C interface)"
HOMEPAGE="https://github.com/kahypar/mt-kahypar"
EGIT_REPO_URI="https://github.com/kahypar/mt-kahypar.git"

# Mt-KaHyPar, WHFC, parlaylib, kahypar-shared-resources: MIT; CLI11: BSD
LICENSE="MIT BSD"
SLOT="0"
IUSE="+hwloc"

DEPEND="
	>=dev-cpp/tbb-2021.5:=
	hwloc? ( sys-apps/hwloc:= )
"
RDEPEND="${DEPEND}"
BDEPEND="
	>=dev-build/cmake-3.26
	hwloc? ( virtual/pkgconfig )
"

DOCS=( README.md )

CMAKE_BUILD_TYPE="Release"

# Upstream downloads these with FetchContent while configuring, which the network
# sandbox forbids: fetch them in src_unpack, at the revisions pinned in CMakeLists.txt.
MTK_DEPS_DIR="${WORKDIR}/external_tools"

# Value of a set(<name> <value>) line of the top-level CMakeLists.txt.
_mtk_pinned() {
	sed -n "s/^[[:space:]]*set(${1}[[:space:]]\{1,\}\([^)[:space:]]*\)[[:space:]]*)/\1/p" "${S}/CMakeLists.txt"
}

_mtk_fetch() {
	local uri=${1} ref=${2} dir=${3}
	[[ -n ${ref} ]] || die "no pinned revision for ${uri} in CMakeLists.txt"
	git-r3_fetch "${uri}" "${ref}" "${CATEGORY}/${PN}/${dir##*/}"
	git-r3_checkout "${uri}" "${dir}" "${CATEGORY}/${PN}/${dir##*/}"
}

src_unpack() {
	git-r3_src_unpack

	_mtk_fetch https://github.com/kahypar/kahypar-shared-resources.git \
		"$(_mtk_pinned KAHYPAR_SHARED_RESOURCES_TAG)" "${MTK_DEPS_DIR}/kahypar-shared-resources"
	_mtk_fetch https://github.com/larsgottesbueren/WHFC.git \
		"$(_mtk_pinned KAHYPAR_WHFC_TAG)" "${MTK_DEPS_DIR}/WHFC"
	_mtk_fetch https://github.com/cmuparlay/parlaylib.git \
		"$(_mtk_pinned KAHYPAR_PARLAY_TAG)" "${MTK_DEPS_DIR}/parlay"
	_mtk_fetch https://github.com/CLIUtils/CLI11.git \
		"refs/tags/$(_mtk_pinned KAHYPAR_CLI11_VERSION)" "${MTK_DEPS_DIR}/CLI11"
}

src_prepare() {
	# Drop the FetchContent_Populate() blocks (kahypar-shared-resources, WHFC, parlay)
	# and point their include directories at the sources fetched in src_unpack.
	sed -i \
		-e '/^[[:space:]]*FetchContent_Populate(/,/^[[:space:]]*)/d' \
		-e "s|\${CMAKE_CURRENT_BINARY_DIR}/external_tools|${MTK_DEPS_DIR}|g" \
		CMakeLists.txt || die
	grep -q 'FetchContent_Populate' CMakeLists.txt && die "FetchContent_Populate left in CMakeLists.txt"
	grep -q "${MTK_DEPS_DIR}/kahypar-shared-resources" CMakeLists.txt \
		|| die "external_tools include directories not found in CMakeLists.txt"
	# coarsening_commons.h uses the definitions without including them.
	local header="${S}/mt-kahypar/partition/coarsening/coarsening_commons.h"
	sed -i \
		'/#include "mt-kahypar\/partition\/context.h"/i #include "mt-kahypar/definitions.h"' \
		"${header}" || die "Impossibile correggere coarsening_commons.h"
	grep -q '#include "mt-kahypar/definitions.h"' "${header}" \
		|| die "definitions.h include not added to coarsening_commons.h"

	cmake_src_prepare
}

src_configure() {
	append-cxxflags -DNDEBUG

	local mycmakeargs=(
		-DKAHYPAR_ENABLE_THP=ON
		-DBUILD_SHARED_LIBS=ON
		-DKAHYPAR_DOWNLOAD_TBB=OFF
		-DKAHYPAR_DISABLE_HWLOC=$(usex !hwloc)
		-DKAHYPAR_DISABLE_PARLAY=OFF
		-DKAHYPAR_ENABLE_TESTING=OFF
		-DKAHYPAR_PYTHON=OFF
		-DKAHYPAR_INSTALL_CLI=OFF
		-DKAHYPAR_BUILD_DEBIAN_PACKAGE=OFF
		# no -march=native: the system CFLAGS decide
		-DKAHYPAR_ENABLE_ARCH_COMPILE_OPTIMIZATIONS=OFF
		# CLI11 is the only FetchContent_Declare() left: use the local checkout
		-DFETCHCONTENT_FULLY_DISCONNECTED=ON
		-DFETCHCONTENT_SOURCE_DIR_CLI11="${MTK_DEPS_DIR}/CLI11"
	)
	cmake_src_configure
}

src_compile() {
	# Only the library: the default target also builds the command line partitioner
	# and 18 conversion and benchmark tools, none of them installed.
	cmake_src_compile mtkahypar
}

src_install() {
	# Library, headers (mtkahypar.h, mtkahypartypes.h), pkg-config file and the CMake
	# package (find_package(MtKaHyPar)); a plain install would build the whole tree.
	DESTDIR="${D}" cmake --install "${BUILD_DIR}" --component MtKaHyPar_Lib || die
	einstalldocs
}
