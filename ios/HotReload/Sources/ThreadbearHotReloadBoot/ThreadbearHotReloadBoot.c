#include "ThreadbearHotReloadBoot.h"

__attribute__((constructor)) static void threadbear_hot_reload_boot(void) {
    threadbear_hot_reload_start();
}
