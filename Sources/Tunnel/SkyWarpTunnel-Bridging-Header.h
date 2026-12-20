//
// Bridging header for the SkyWarp packet tunnel extension.
//
// The vendored WireGuardKit Swift sources are compiled directly into the
// extension target (SWIFT_PACKAGE is not defined), so the C symbols from
// WireGuardKitC (via <sys/types.h> for u_int*_t / u_char) and the Go backend
// (libwg-go.a) are exposed through this header.
//

#include <sys/types.h>
#include "../../Vendor/WireGuardKitC/WireGuardKitC.h"
#include "../../Vendor/WireGuardGo/wireguard.h"
