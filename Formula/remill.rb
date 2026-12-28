class Remill < Formula
  desc "Library for translating machine instructions into LLVM bitcode"
  homepage "https://github.com/lifting-bits/remill"
  url "https://github.com/lifting-bits/remill/archive/refs/tags/v6.0.1.tar.gz"
  sha256 "83116c7f45a70df523c0c0a228665a0bb6473e5bab7996e3656a54565605cdf1"
  license "Apache-2.0"
  revision 1

  bottle do
    root_url "https://github.com/0xsct/homebrew-tap/releases/download/remill-6.0.1_1"
    sha256 arm64_golden_gate: "6b5579d858e370a5bdb9eb9ba7b63d75c3b46975ba80adbf05100414a469b066"
  end

  depends_on "cmake" => [:build, :test]
  depends_on "ninja" => :build
  depends_on "python@3.15" => :build
  depends_on "gflags"
  depends_on "glog"
  depends_on "llvm@22"

  on_arm do
    depends_on macos: :golden_gate
  end
  on_intel do
    depends_on macos: :tahoe
  end

  # Match dependencies/xed.cmake and the SLEIGH revision in CMakeLists.txt.
  resource "mbuild" do
    url "https://github.com/intelxed/mbuild/archive/refs/tags/v2024.11.04.tar.gz"
    sha256 "866d17a3aa3b3f4d8d7157d747d54b13b4300c9fd5bf15ad9289b1b3309e0b71"
  end

  resource "xed" do
    url "https://github.com/intelxed/xed/archive/refs/tags/v2025.06.08.tar.gz"
    sha256 "ef1d8662519d1d65051f933a849e9701b7f4a1d869cfdbc46eefa2d44a8c98de"
  end

  resource "sleigh" do
    url "https://github.com/lifting-bits/sleigh/archive/7c6b7424467d0382a1303c278633e99b0d094d5b.tar.gz"
    sha256 "70a141c8d2a46560ab8b4b4cd4059d6f9e63f69f0c7eb24c5043cd35e1658b7b"
  end

  resource "ghidra" do
    url "https://github.com/NationalSecurityAgency/ghidra/archive/80ccdadeba79cd42fb0b85796b55952e0f79f323.tar.gz"
    sha256 "7cc7e5fbf89f0b2f1050d54245b97edcb9a20feaec35d382e682621cdd952c2f"
  end

  def install
    resources.each { |r| r.stage buildpath/r.name }
    cd "xed" do
      system "python3.15", "mfile.py", "install", "--compiler=clang", "--no-werror", "--opt=2",
             "--jobs=#{ENV.make_jobs}", "--install-dir=kit"
      include.install "kit/include/xed"
      lib.install Dir["kit/lib/*.a"]
    end
    inreplace "dependencies/XEDConfig.cmake.in" do |s|
      s.gsub!(<<~CMAKE, <<~CMAKE)
        add_library(XED::ILD STATIC IMPORTED)
        set_target_properties(XED::ILD PROPERTIES
            IMPORTED_CONFIGURATIONS "NOCONFIG"
            IMPORTED_LOCATION_NOCONFIG "${XED_LIBRARY}"
            INTERFACE_INCLUDE_DIRECTORIES "${PACKAGE_PREFIX_DIR}/include"
        )
      CMAKE
        add_library(XED::ILD STATIC IMPORTED)
        set_target_properties(XED::ILD PROPERTIES
            IMPORTED_CONFIGURATIONS "NOCONFIG"
            IMPORTED_LOCATION_NOCONFIG "${ILD_LIBRARY}"
            INTERFACE_INCLUDE_DIRECTORIES "${PACKAGE_PREFIX_DIR}/include"
        )
      CMAKE
    end
    (lib/"cmake/XED").install "dependencies/XEDConfig.cmake.in" => "XEDConfig.cmake"

    # Local FetchContent sources skip its patch step. Apply both patch sets in upstream order.
    patches = Dir["sleigh/src/patches/HEAD/*.patch"] + Dir["dependencies/sleigh_patches/*.patch"]
    patches.each { |patch| system "patch", "-d", "ghidra", "-p1", "-i", buildpath/patch }

    # Release archives have no Git checkout for the build-time version watcher.
    inreplace "lib/Version/CMakeLists.txt" do |s|
      s.gsub!(/^include\(.*git_watcher\.cmake"\)$/, <<~CMAKE)
        set(GIT_RETRIEVED_STATE false)
        set(GIT_IS_DIRTY false)
        set(GIT_DESCRIBE "v#{version}")
        configure_file("${PRE_CONFIGURE_FILE}" "${POST_CONFIGURE_FILE}" @ONLY)
      CMAKE
      s.gsub!(/^add_dependencies\(remill_version .*\)$/, "")
    end

    # Use installed semantics, not transient build directories, in the library and CMake exports.
    inreplace "CMakeLists.txt" do |s|
      s.gsub!(/^set\((REMILL_BUILD_SEMANTICS_DIR_\w+) .*\)$/, 'set(\1 "${REMILL_INSTALL_SEMANTICS_DIR}")')
      # Upstream builds this GoogleTest helper even with testing disabled.
      s.gsub! "add_subdirectory(test_runner_lib)", "add_subdirectory(test_runner_lib EXCLUDE_FROM_ALL)"
      # Link to the LLVM tools instead of copying them into the bottle.
      s.gsub!(/^InstallExternalTarget\(.*\)$/, "")
    end
    # glog exports an unqualified gflags target. Load it before enabling the namespace, as in the build.
    inreplace "cmake/remillConfig.cmake.in" do |s|
      s.gsub! "set(GFLAGS_USE_TARGET_NAMESPACE ON)", ""
      s.gsub! "find_dependency(gflags)", "set(GFLAGS_USE_TARGET_NAMESPACE ON)\nfind_dependency(gflags)"
    end

    llvm = formula_opt_prefix("llvm@22")
    args = %W[
      -DCMAKE_PREFIX_PATH=#{llvm};#{prefix}
      -DCMAKE_INSTALL_RPATH_USE_LINK_PATH=ON
      -DFETCHCONTENT_SOURCE_DIR_SLEIGH=#{buildpath}/sleigh
      -DFETCHCONTENT_SOURCE_DIR_GHIDRASOURCE=#{buildpath}/ghidra
      -DGIT_FAIL_IF_NONZERO_EXIT=OFF
      -DREMILL_ENABLE_TESTING=OFF
    ]
    system "cmake", "-S", ".", "-B", "build", "-G", "Ninja", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
    bin.install_symlink llvm/"bin/clang++" => "remill-clang-22", llvm/"bin/llvm-link" => "remill-llvm-link-22"
    bin.install_symlink "remill-lift-22" => "remill-lift"
  end

  test do
    (testpath/"CMakeLists.txt").write <<~CMAKE
      cmake_minimum_required(VERSION 3.21)
      project(consumer LANGUAGES C CXX)
      find_package(remill CONFIG REQUIRED)
      find_package(XED CONFIG REQUIRED)
      add_executable(consumer main.cpp)
      add_executable(xed-consumer xed.c)
      target_include_directories(consumer PRIVATE ${LLVM_INCLUDE_DIRS})
      target_link_libraries(consumer PRIVATE remill)
      target_link_libraries(xed-consumer PRIVATE XED::ILD)
    CMAKE
    (testpath/"main.cpp").write <<~CPP
      #include <remill/Arch/Name.h>
      int main() {
        return remill::GetArchName("amd64") != remill::kArchAMD64 ||
               remill::GetArchName("aarch64") != remill::kArchAArch64LittleEndian;
      }
    CPP
    (testpath/"xed.c").write <<~C
      #include <xed/xed-interface.h>
      #include <xed/xed-init.h>
      int main(void) {
        xed_tables_init();
        return 0;
      }
    C
    system "cmake", "-S", ".", "-B", "build", "-DCMAKE_PREFIX_PATH=#{prefix};#{formula_opt_prefix("llvm@22")}"
    system "cmake", "--build", "build"
    system "./build/consumer"
    system "./build/xed-consumer"

    # Return instructions exercise both installed semantics modules and the LLVM backend.
    { "amd64" => "c3", "aarch64" => "c0035fd6" }.each do |arch, bytes|
      ir = testpath/"#{arch}.ll"
      system bin/"remill-lift", "--arch", arch, "--bytes", bytes, "--ir_out", ir
      assert_match "@__remill_function_return", ir.read
    end
  end
end
