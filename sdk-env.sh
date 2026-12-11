# Sourced by run.sh and build_release.sh.
# Command Line Tools without Xcode ship no SwiftUI macro plugin, so building against
# the newest SDK fails. The macOS 26 SDK builds fine without it.
CLT="/Library/Developer/CommandLineTools"
if [ -z "$SDKROOT" ] && [ "$(xcode-select -p)" = "$CLT" ] \
   && [ ! -e "$CLT/usr/lib/swift/host/plugins/libSwiftUIMacros.dylib" ] \
   && [ -d "$CLT/SDKs/MacOSX26.sdk" ]; then
    export SDKROOT="$CLT/SDKs/MacOSX26.sdk"
fi
