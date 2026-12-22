// PercentualeReale.kext: makes macOS show the real battery percentage.
// X86PlatformPlugin publishes IOPMBatteryPercentageFactors = 0x5F14 (20, 95) on IOPMrootDomain and powerd
// stretches 20-95% to 20-100%. This replaces it with 0x6400 (0, 100), which makes powerd's formula an identity.
// No Lilu, no code patching, no hardware access: one registry property only.
#include <IOKit/IOService.h>
#include <IOKit/IOLib.h>

static constexpr UInt32 kApple = 0x5F14, kReal = 0x6400;
static const char *kFactors = "IOPMBatteryPercentageFactors";

class PercentualeReale : public IOService {
	OSDeclareDefaultStructors(PercentualeReale)
public:
	bool start(IOService *provider) override;
	void stop(IOService *provider) override;
private:
	static bool published(void *target, void *ref, IOService *service, IONotifier *notifier);
	void removeNotifiers();
	IONotifier *notifiers[3] = {};
};
OSDefineMetaClassAndStructors(PercentualeReale, IOService)

bool PercentualeReale::published(void *target, void *, IOService *, IONotifier *) {
	auto root = reinterpret_cast<IOService *>(IOService::getPMRootDomain());
	if (!root) return true;
	OSObject *object = root->copyProperty(kFactors);
	auto number = OSDynamicCast(OSNumber, object);
	// Only the known value is replaced: anything else is left alone.
	if (number && number->unsigned32BitValue() == kApple) {
		const bool ok = root->setProperty(kFactors, kReal, 32);
		static_cast<PercentualeReale *>(target)->setProperty("Applied", ok);
		IOLog("PercentualeReale: 20-95 -> 0-100, %s\n", ok ? "ok" : "failed");
	}
	OSSafeReleaseNULL(object);
	return true;
}

bool PercentualeReale::start(IOService *provider) {
	if (!IOService::start(provider)) return false;
	setProperty("Applied", false);
	auto matching = serviceMatching("IOPlatformPluginFamily");
	if (!matching) return false;
	// powerd reads the value when this same service is first published: the high priority puts us before it.
	const OSSymbol *types[3] = {gIOFirstPublishNotification, gIOPublishNotification, gIOMatchedNotification};
	bool all = true;
	for (int i = 0; i < 3; i++) {
		notifiers[i] = addMatchingNotification(types[i], matching, published, this, nullptr, 10000);
		all = all && notifiers[i];
	}
	matching->release();
	if (!all) { removeNotifiers(); return false; }
	registerService();
	return true;
}

void PercentualeReale::removeNotifiers() {
	for (auto &n : notifiers) if (n) { n->remove(); n = nullptr; }
}

void PercentualeReale::stop(IOService *provider) {
	removeNotifiers();
	IOService::stop(provider);
}
