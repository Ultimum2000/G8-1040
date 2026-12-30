//
//  ChatoTunes - Lilu plugin
//  Apple Music streams on Intel iGPUs whose FairPlay hardware key exchange (AppleGVA "ke1"
//  via the iGPU VA driver + Intel ME) fails (b00t0x/WhateverXe#48, err -15842).
//
//  Only for the process named "Music": reads of `board-id` on the IODeviceTree root return a
//  board-id that is not in AppleGVA's support table, so AppleGVA reports "KE not supported" and
//  FairPlay uses Apple's own software key path (DRM stays intact; same path as Macs without the
//  hardware). Every other process sees the real board-id, so hardware video decode, Metal,
//  Safari/WebKit etc. are untouched. Nothing on disk is modified.
//
//  Kill switch: -chatotunesoff     Debug log: -chatotunesdbg (DEBUG build)
//
//  Known as MusicSoftKE up to 0.1.0. The old boot-args (-musicsoftkeoff, -musicsoftkedbg,
//  -musicsoftkebeta) still work. Never load both kexts: they hook the same functions.
//  License: BSD-3-Clause (same as Lilu/WhateverGreen).
//

#include <Headers/plugin_start.hpp>
#include <Headers/kern_api.hpp>
#include <Headers/kern_util.hpp>
#include <Headers/kern_patcher.hpp>
#include <IOKit/IORegistryEntry.h>
#include <IOKit/IOLib.h>
#include <IOKit/IODeviceTreeSupport.h>
#include <libkern/OSAtomic.h>
#include <libkern/c++/OSData.h>
#include <libkern/c++/OSSymbol.h>
#include <sys/proc.h>
#include <mach/kmod.h>

static const char kSpoofBoardId[] = "Mac-0000000000000000";   // not in AppleGVA's table
static const char kTargetProc[]   = "Music";

static IORegistryEntry *gDTRoot = nullptr;
static mach_vm_address_t orgCopyPropChar = 0, orgCopyPropSym = 0, orgCopyPropPlaneChar = 0, orgCopyPropPlaneSym = 0;
#ifdef DEBUG
static volatile SInt32 gServed = 0;
#endif

static bool shouldSpoof(const IORegistryEntry *that, const char *key) {
	if (that == nullptr || that != gDTRoot || key == nullptr || strcmp(key, "board-id") != 0)
		return false;
	char name[32] = {0};
	proc_selfname(name, sizeof(name));
	if (strcmp(name, kTargetProc) != 0) {
		DBGLOG("chatotunes", "board-id read by %s (pid %d), passed through", name, proc_selfpid());
		return false;
	}
#ifdef DEBUG
	if (OSIncrementAtomic(&gServed) < 3)
		IOLog("ChatoTunes: board-id spoofed for %s (pid %d)\n", name, proc_selfpid());
	DBGLOG("chatotunes", "board-id spoofed for %s (pid %d), count %d", name, proc_selfpid(), (int)gServed);
#endif
	return true;
}

static OSObject *spoofValue() {
	return OSData::withBytes(kSpoofBoardId, sizeof(kSpoofBoardId));
}

static OSObject *wrapCopyPropChar(const IORegistryEntry *that, const char *key) {
	if (shouldSpoof(that, key)) return spoofValue();
	return FunctionCast(wrapCopyPropChar, orgCopyPropChar)(that, key);
}

static OSObject *wrapCopyPropSym(const IORegistryEntry *that, const OSSymbol *key) {
	if (key && shouldSpoof(that, key->getCStringNoCopy())) return spoofValue();
	return FunctionCast(wrapCopyPropSym, orgCopyPropSym)(that, key);
}

static OSObject *wrapCopyPropPlaneChar(const IORegistryEntry *that, const char *key, const IORegistryPlane *plane, IOOptionBits opts) {
	if (shouldSpoof(that, key)) return spoofValue();
	return FunctionCast(wrapCopyPropPlaneChar, orgCopyPropPlaneChar)(that, key, plane, opts);
}

static OSObject *wrapCopyPropPlaneSym(const IORegistryEntry *that, const OSSymbol *key, const IORegistryPlane *plane, IOOptionBits opts) {
	if (key && shouldSpoof(that, key->getCStringNoCopy())) return spoofValue();
	return FunctionCast(wrapCopyPropPlaneSym, orgCopyPropPlaneSym)(that, key, plane, opts);
}

static void patchKernel(void *, KernelPatcher &patcher) {
	gDTRoot = IORegistryEntry::fromPath("/", gIODTPlane);   // keep the reference for the boot
	if (gDTRoot == nullptr) {
		IOLog("ChatoTunes: no IODeviceTree root, doing nothing\n");
		return;
	}
	KernelPatcher::RouteRequest requests[] = {
		{"__ZNK15IORegistryEntry12copyPropertyEPKc", wrapCopyPropChar, orgCopyPropChar},
		{"__ZNK15IORegistryEntry12copyPropertyEPK8OSSymbol", wrapCopyPropSym, orgCopyPropSym},
		{"__ZNK15IORegistryEntry12copyPropertyEPKcPK15IORegistryPlanej", wrapCopyPropPlaneChar, orgCopyPropPlaneChar},
		{"__ZNK15IORegistryEntry12copyPropertyEPK8OSSymbolPK15IORegistryPlanej", wrapCopyPropPlaneSym, orgCopyPropPlaneSym},
	};
	if (!patcher.routeMultiple(KernelPatcher::KernelID, requests)) {
		IOLog("ChatoTunes: route failed (error %d), inactive\n", patcher.getError());
		patcher.clearError();
		return;
	}
	gDTRoot->setProperty("chatotunes-active", kOSBooleanTrue);
	DBGLOG("chatotunes", "routed copyProperty: %llx %llx %llx %llx", orgCopyPropChar, orgCopyPropSym, orgCopyPropPlaneChar, orgCopyPropPlaneSym);
#ifdef DEBUG
	IOLog("ChatoTunes: active, board-id for '%s' -> %s\n", kTargetProc, kSpoofBoardId);
#endif
}

// The -musicsoftke* names are the pre-0.1.1 spellings, kept so existing configs still work.
static const char *bootargOff[]   {"-chatotunesoff", "-musicsoftkeoff"};
static const char *bootargDebug[] {"-chatotunesdbg", "-musicsoftkedbg"};
static const char *bootargBeta[]  {"-chatotunesbeta", "-musicsoftkebeta"};

extern "C" kern_return_t ADDPR(kern_start)(kmod_info_t *, void *);
extern "C" kern_return_t ADDPR(kern_stop)(kmod_info_t *, void *);
KMOD_EXPLICIT_DECL(org.g8hackintosh.ChatoTunes, "0.1.1", ADDPR(kern_start), ADDPR(kern_stop))
__private_extern__ kmod_start_func_t *_realmain = 0;
__private_extern__ kmod_stop_func_t *_antimain = 0;
__private_extern__ int _kext_apple_cc = __APPLE_CC__;

PluginConfiguration ADDPR(config) {
	xStringify(PRODUCT_NAME),
	parseModuleVersion(xStringify(MODULE_VERSION)),
	LiluAPI::AllowNormal,
	bootargOff, arrsize(bootargOff),
	bootargDebug, arrsize(bootargDebug),
	bootargBeta, arrsize(bootargBeta),
	KernelVersion::BigSur,
	KernelVersion::Tahoe,
	[]() { lilu.onPatcherLoadForce(patchKernel); }
};
