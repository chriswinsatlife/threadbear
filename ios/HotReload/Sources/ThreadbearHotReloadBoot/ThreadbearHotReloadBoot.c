#include <stdlib.h>
#include "ThreadbearHotReloadBoot.h"

__attribute__((constructor)) static void threadbear_hot_reload_boot(void) {
    unsetenv("DYLD_INSERT_LIBRARIES");
    threadbear_hot_reload_start();
}
