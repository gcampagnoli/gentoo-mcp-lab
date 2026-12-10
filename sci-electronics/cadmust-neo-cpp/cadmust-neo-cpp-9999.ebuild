# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake flag-o-matic git-r3

DESCRIPTION="C++20 port of the CadMust-Neo PCB component placement engine (simulated annealing)"
HOMEPAGE="https://github.com/gcampagnoli/cadMust-neo-cpp"
EGIT_REPO_URI="https://github.com/gcampagnoli/cadMust-neo-cpp.git"

LICENSE="MIT"
SLOT="0"
IUSE="test"
RESTRICT="!test? ( test )"

# No dependencies beyond a C++20 compiler: the JSON parser is internal.

# The cmake eclass clears the per-build-type flags, so the optimization level comes
# from the system CXXFLAGS; Release only names the build type (the eclass drops the hardcoded
# set(CMAKE_BUILD_TYPE Release) in CMakeLists.txt).
CMAKE_BUILD_TYPE="Release"

# README.md and PORTING.md are installed by CMake into CMAKE_INSTALL_DOCDIR.
DOCS=()

src_configure() {
	# Seeded runs are bit-exact with the Python engine only with strict IEEE double
	# arithmetic; the project already adds -ffp-contract=off, drop the flags that would
	# override it.
	replace-flags -Ofast -O3
	filter-flags -ffast-math -funsafe-math-optimizations -ffp-contract=fast

	local mycmakeargs=(
		-DCADMUST_BUILD_TESTS=$(usex test)
		-DCMAKE_INSTALL_DOCDIR="${EPREFIX}/usr/share/doc/${PF}"
	)
	cmake_src_configure
}
