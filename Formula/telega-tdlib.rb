class TelegaTdlib < Formula
  desc "TDLib JSON library pinned to the commit Telega builds"
  homepage "https://github.com/cat-emacs/telega-tdlib"
  version "1.8.70"
  license "BSL-1.0"
  depends_on "openssl@4"

  # url, version, and checksums are written from cat-emacs/telega-tdlib releases.
  # The archive is official tdlib/td at the commit from telega's etc/Dockerfile.
  # commit 03220f6b3043c6fd7785fbf0901d63f19ad19974
  on_macos do
    on_arm do
      url "https://github.com/cat-emacs/telega-tdlib/releases/download/v1.8.70-03220f6b3/telega-tdlib-1.8.70-03220f6b3-macos-arm64.tar.gz"
      sha256 "b02ecdf97453e4726f309ec519e42360bb5dea331c72717c4f7839c7559cfec3"
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/cat-emacs/telega-tdlib/releases/download/v1.8.70-03220f6b3/telega-tdlib-1.8.70-03220f6b3-linux-x86_64.tar.gz"
      sha256 "b3ab9bb395ccebf74f7fa23dfda878d307284215e94ac06f2012861cb6153ee2"
    end

    depends_on "zlib"
  end

  def install
    prefix.install Dir["*"]
    # The prebuilt library loads these at runtime.
    formula_opt_lib("openssl@4")
    formula_opt_lib("zlib") if OS.linux?

    Dir[lib/"pkgconfig/*.pc"].each do |pc|
      inreplace pc, "@@PREFIX@@", prefix
    end
    inreplace lib/"pkgconfig/tdjson.pc",
              /^Libs: .*$/,
              "Libs: -L${prefix}/lib -Wl,-rpath,${prefix}/lib -ltdjson"

    dylibs = lib.glob("libtdjson.*.dylib").reject(&:symlink?)
    return if dylibs.empty?

    odie "expected one tdjson dylib" if dylibs.length != 1
    change_dylib_id dylibs.fetch(0), dylibs.fetch(0).to_s
  end

  test do
    (testpath/"check.cpp").write <<~CPP
      #include "td/telegram/td_json_client.h"
      #include <iostream>

      int main() {
        void* client = td_json_client_create();
        if (!client) return 1;
        std::cout << "Client created";
        return 0;
      }
    CPP
    system ENV.cxx, "check.cpp", "-std=c++17", "-I#{include}", "-L#{lib}",
           "-Wl,-rpath,#{lib}", "-ltdjson", "-o", "check"
    assert_match "Client created", shell_output("./check")
  end
end
