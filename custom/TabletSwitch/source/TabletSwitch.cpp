// TabletSwitch: publishes the convertible's fold state (laptop vs tablet) to macOS.
// Binds to the ACPI device GTBS0001 from SSDT-TBSW. Event-driven: HP's EC queries
// _Q30/_Q31 notify the device; we re-read TMOD and tell user-space clients.
// Later this becomes part of the ISH sensor tool.
#include <IOKit/IOService.h>
#include <IOKit/IOLib.h>
#include <IOKit/acpi/IOACPIPlatformDevice.h>
#include <IOKit/IOMessage.h>

#ifndef kIOACPIMessageDeviceNotification
#define kIOACPIMessageDeviceNotification iokit_family_msg(sub_iokit_acpi, 0x10)
#endif

// DEBUG builds (-DTBSW_DEBUG) log every ACPI message and every TMOD/RAWS read. Release builds compile this away.
#ifdef TBSW_DEBUG
#define TBSWDBG(fmt, x...) IOLog("TabletSwitch[dbg]: " fmt "\n", ##x)
#else
#define TBSWDBG(fmt, x...) do { } while (0)
#endif

class TabletSwitch : public IOService {
    OSDeclareDefaultStructors(TabletSwitch)
    IOACPIPlatformDevice *acpi = nullptr;
    int mode = -1;
    uint32_t events = 0;
    void update(const char *why);
public:
    bool start(IOService *provider) override;
    void stop(IOService *provider) override;
    IOReturn message(UInt32 type, IOService *provider, void *arg) override;
};
OSDefineMetaClassAndStructors(TabletSwitch, IOService)

void TabletSwitch::update(const char *why) {
    UInt32 t = 0, raw = 0;
    TBSWDBG("update(%s): reading TMOD, last mode %d, events %u", why, mode, (unsigned)events);
    if (acpi->evaluateInteger("TMOD", &t) != kIOReturnSuccess) { IOLog("TabletSwitch: TMOD failed (%s)\n", why); return; }
#ifdef TBSW_DEBUG
    IOReturn rawRet = acpi->evaluateInteger("RAWS", &raw);
    TBSWDBG("update(%s): TMOD=%u RAWS=0x%02x (RAWS ret 0x%08x)", why, (unsigned)t, (unsigned)raw, (unsigned)rawRet);
#else
    acpi->evaluateInteger("RAWS", &raw);
#endif
    int newMode = t ? 1 : 0;
    setProperty("TabletMode", newMode ? kOSBooleanTrue : kOSBooleanFalse);
    setProperty("ECVBPS", raw, 32);
    setProperty("Events", events, 32);
    if (newMode != mode) {
        IOLog("TabletSwitch: %s (VBPS=0x%02x, %s)\n", newMode ? "TABLET" : "LAPTOP", (unsigned)raw, why);
        mode = newMode;
        messageClients(kIOMessageServicePropertyChange);
    }
}

bool TabletSwitch::start(IOService *provider) {
    TBSWDBG("start: provider %s", provider ? provider->getName() : "(null)");
    if (!IOService::start(provider)) return false;
    acpi = OSDynamicCast(IOACPIPlatformDevice, provider);
    if (!acpi) return false;
    acpi->retain();
    update("start");
    registerService();
    IOLog("TabletSwitch: started\n");
    return true;
}

void TabletSwitch::stop(IOService *provider) {
    TBSWDBG("stop: events %u", (unsigned)events);
    OSSafeReleaseNULL(acpi);
    IOService::stop(provider);
}

IOReturn TabletSwitch::message(UInt32 type, IOService *provider, void *arg) {
#ifdef TBSW_DEBUG
    // For an ACPI notify, arg points at the notify value.
    unsigned val = (type == kIOACPIMessageDeviceNotification && arg) ? (unsigned)*(UInt32 *)arg : 0;
    TBSWDBG("message type 0x%08x%s value 0x%x from %s", (unsigned)type,
        type == kIOACPIMessageDeviceNotification ? " (ACPI notify)" : "", val, provider ? provider->getName() : "(null)");
#endif
    if (type == kIOACPIMessageDeviceNotification) {
        events++;
        update("notify");
        return kIOReturnSuccess;
    }
    return IOService::message(type, provider, arg);
}
