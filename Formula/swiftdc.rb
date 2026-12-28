class Swiftdc < Formula
  desc "Swift and Objective-C metadata reader and ARM64 Mach-O decompiler"
  homepage "https://github.com/CamdenBopp/swiftdc"
  url "https://github.com/CamdenBopp/swiftdc/archive/94e50dfd472078832fcfae9a866c2444467c0ad0.tar.gz"
  version "0.0.0-20261214"
  sha256 "9c1723a807e1c3199fb1171d7a8b1cdc85688be9d40555ee15aaf862496408cd"
  license "MIT"
  revision 1

  livecheck do
    skip "Upstream publishes untagged stable snapshots on master"
  end

  bottle do
    root_url "https://github.com/0xsct/homebrew-tap/releases/download/swiftdc-0.0.0-20261214_1"
    sha256 cellar: :any, arm64_golden_gate: "607fff8f5ae60780f7c58da7d95e1fe8624851911b31c97ba666908f30e081a1"
  end

  depends_on "pkgconf" => :build
  depends_on "openssl@3"
  uses_from_macos "swift" => :build

  on_arm do
    depends_on macos: :golden_gate
  end
  on_intel do
    depends_on macos: :tahoe

    # Intel's Swift 6.3 toolchain lacks Float16 and gives the resolver a private memberwise initializer.
    patch :DATA
  end

  def install
    system "swift", "build", *std_swift_args, "--product", "swiftdc", "--only-use-versions-from-resolved-file"
    bin.install ".build/release/swiftdc"
  end

  test do
    (testpath/"Point.swift").write "public struct Point { public var coordinate: Int }"
    system "swiftc", "-emit-library", "Point.swift", "-o", "libPoint.dylib"
    output = shell_output("#{bin}/swiftdc dump libPoint.dylib --sections types --demangle simplified")
    assert_match "struct Point", output
    assert_match "coordinate", output
  end
end

__END__
diff --git a/Package.swift b/Package.swift
--- a/Package.swift
+++ b/Package.swift
@@ -220,6 +220,7 @@
         ),
     ],
     targets: [
+        .target(name: "CHalf"),
         // Homebrew-installed OpenSSL (`brew install openssl@3`), surfaced via its
         // pkg-config file.
         //
@@ -245,6 +246,7 @@
         .target(
             name: "SwiftDecompilerCore",
             dependencies: [
+                "CHalf",
                 .product(name: "Ccapstone", package: "capstone"),
                 .product(name: "MachOKit", package: "MachOKit"),
                 .product(name: "MachOKitExtensions", package: "MachOKitExtensions"),
diff --git a/Sources/CHalf/include/CHalf.h b/Sources/CHalf/include/CHalf.h
new file mode 100644
--- /dev/null
+++ b/Sources/CHalf/include/CHalf.h
@@ -0,0 +1,9 @@
+#include <stdint.h>
+
+static inline uint16_t halfBits(double value) {
+    return __builtin_bit_cast(uint16_t, (_Float16)value);
+}
+
+static inline float halfValue(uint16_t bits) {
+    return __builtin_bit_cast(_Float16, bits);
+}
diff --git a/Sources/SwiftDecompilerCore/Disassembler.swift b/Sources/SwiftDecompilerCore/Disassembler.swift
--- a/Sources/SwiftDecompilerCore/Disassembler.swift
+++ b/Sources/SwiftDecompilerCore/Disassembler.swift
@@ -1,3 +1,4 @@
+import CHalf
 import Foundation
 import MachOKit
 import MachOSwiftSection
@@ -6489,6 +6490,6 @@
         var boxedExistentialProjectionBodies: Set<UInt64> = []
-        private var swiftErrorPreservingBodies: Set<UInt64> = []
+        fileprivate var swiftErrorPreservingBodies: Set<UInt64> = []
         /// Entry addresses whose body never returns to its caller
         /// (`CalleeRegisterFacts.bodyNeverReturns`).
-        private var neverReturningBodies: Set<UInt64> = []
+        fileprivate var neverReturningBodies: Set<UInt64> = []
         /// What the image's own symbols say of each address a symbol
@@ -11833,3 +11834,3 @@
         case 32: String(Float(bitPattern: UInt32(format.pattern)))
-        default: String(Float(Float16(bitPattern: UInt16(format.pattern))))
+        default: String(halfValue(UInt16(format.pattern)))
         }
diff --git a/Sources/SwiftDecompilerCore/ValueTracking.swift b/Sources/SwiftDecompilerCore/ValueTracking.swift
--- a/Sources/SwiftDecompilerCore/ValueTracking.swift
+++ b/Sources/SwiftDecompilerCore/ValueTracking.swift
@@ -1,3 +1,4 @@
+import CHalf
 import Ccapstone
 import Foundation
 import Synchronization
@@ -5706,3 +5707,3 @@
                 let bits: UInt64 = switch dest.widthBits {
-                case 16: UInt64(Float16(fp).bitPattern)
+                case 16: UInt64(halfBits(fp))
                 case 32: UInt64(Float(fp).bitPattern)
