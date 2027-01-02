# Copyright 2027 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake toolchain-funcs

DESCRIPTION="MuJoCo physics engine: C library and headers, built from source"
HOMEPAGE="https://mujoco.org/ https://github.com/google-deepmind/mujoco"

# Third party libraries linked statically, at the commits pinned by this release
# in cmake/MujocoDependencies.cmake.
LODEPNG=7b2893e35891c0c85bee5595caafaf3c2044b409
MARCHINGCUBE=f03a1b3ec29b1d7d865691ca8aea4f1eb2c2873d
QHULL=d1c2fc0caa5f644f3a0f220290d4a868c68ed4f6
TINYXML2=e6caeae85799003f4ca74ff26ee16a789bc2af48
TINYOBJ=2945a967c5303b2c8c14174117c45f3302591150
CCD=7931e764a19ef6b21b443376c699bbc9c6d4fba8
MINIZ=77d0dce8627735138c51770d1799a1ef48f2117d

SRC_URI="
	https://github.com/google-deepmind/mujoco/archive/refs/tags/${PV}.tar.gz -> ${P}.tar.gz
	https://github.com/lvandeve/lodepng/archive/${LODEPNG}.tar.gz -> lodepng-${LODEPNG}.tar.gz
	https://github.com/aparis69/MarchingCubeCpp/archive/${MARCHINGCUBE}.tar.gz
		-> MarchingCubeCpp-${MARCHINGCUBE}.tar.gz
	https://github.com/qhull/qhull/archive/${QHULL}.tar.gz -> qhull-${QHULL}.tar.gz
	https://github.com/leethomason/tinyxml2/archive/${TINYXML2}.tar.gz -> tinyxml2-${TINYXML2}.tar.gz
	https://github.com/tinyobjloader/tinyobjloader/archive/${TINYOBJ}.tar.gz
		-> tinyobjloader-${TINYOBJ}.tar.gz
	https://github.com/danfis/libccd/archive/${CCD}.tar.gz -> libccd-${CCD}.tar.gz
	https://github.com/richgel999/miniz/archive/${MINIZ}.tar.gz -> miniz-${MINIZ}.tar.gz
"

# MuJoCo; lodepng, tinyobjloader, miniz, MarchingCubeCpp; qhull; libccd.
LICENSE="Apache-2.0 ZLIB MIT public-domain Qhull BSD"
SLOT="0"
KEYWORDS="~amd64"
IUSE="cpu_flags_x86_avx test"
RESTRICT="!test? ( test )"

src_prepare() {
	# Upstream builds with -Werror.
	sed -i -e '/^[[:space:]]*-Werror$/d' cmake/MujocoOptions.cmake || die
	cmake_src_prepare
}

src_configure() {
	local mycmakeargs=(
		-DFETCHCONTENT_FULLY_DISCONNECTED=ON
		-DFETCHCONTENT_SOURCE_DIR_LODEPNG="${WORKDIR}/lodepng-${LODEPNG}"
		-DFETCHCONTENT_SOURCE_DIR_MARCHINGCUBECPP="${WORKDIR}/MarchingCubeCpp-${MARCHINGCUBE}"
		-DFETCHCONTENT_SOURCE_DIR_QHULL="${WORKDIR}/qhull-${QHULL}"
		-DFETCHCONTENT_SOURCE_DIR_TINYXML2="${WORKDIR}/tinyxml2-${TINYXML2}"
		-DFETCHCONTENT_SOURCE_DIR_TINYOBJLOADER="${WORKDIR}/tinyobjloader-${TINYOBJ}"
		-DFETCHCONTENT_SOURCE_DIR_CCD="${WORKDIR}/libccd-${CCD}"
		-DFETCHCONTENT_SOURCE_DIR_MINIZ="${WORKDIR}/miniz-${MINIZ}"
		-DMUJOCO_BUILD_EXAMPLES=OFF
		-DMUJOCO_BUILD_SIMULATE=OFF
		-DMUJOCO_BUILD_TESTS=OFF
		-DMUJOCO_TEST_PYTHON_UTIL=OFF
		# Optimisation is left to the user's flags.
		-DMUJOCO_ENABLE_LTO=OFF
		-DMUJOCO_ENABLE_AVX=$(usex cpu_flags_x86_avx)
		-DMUJOCO_ENABLE_AVX_INTRINSICS=$(usex cpu_flags_x86_avx)
	)
	cmake_src_configure
}

src_test() {
	# Upstream tests need abseil, googletest and benchmark: only a smoke test of
	# the built library, through the public C API.
	$(tc-getCC) ${CFLAGS} -Iinclude "${FILESDIR}"/smoke.c -o "${T}"/smoke \
		${LDFLAGS} -L"${BUILD_DIR}/$(get_libdir)" -lmujoco || die
	LD_LIBRARY_PATH="${BUILD_DIR}/$(get_libdir)" "${T}"/smoke || die "smoke test failed"
}

src_install() {
	cmake_src_install
	# Sample models are not part of the library.
	rm -r "${ED}"/usr/share/mujoco || die
}
