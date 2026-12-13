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
    if (acpi->evaluateInteger("TMOD", &t) != kIOReturnSuccess) { IOLog("TabletSwitch: TMOD failed (%s)\n", why); return; }
    acpi->evaluateInteger("RAWS", &raw);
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
    OSSafeReleaseNULL(acpi);
    IOService::stop(provider);
}

IOReturn TabletSwitch::message(UInt32 type, IOService *provider, void *arg) {
    if (type == kIOACPIMessageDeviceNotification) {
        events++;
        update("notify");
        return kIOReturnSuccess;
    }
    return IOService::message(type, provider, arg);
}
