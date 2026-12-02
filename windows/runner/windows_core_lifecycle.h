#ifndef RUNNER_WINDOWS_CORE_LIFECYCLE_H_
#define RUNNER_WINDOWS_CORE_LIFECYCLE_H_

#include <windows.h>

// job object и реестр pid: ядра умирают вместе с приложением, даже при падении
void EtesaLInitCoreProcessGuard();
// живое ядро держит свой exe, и удаление не смогло бы стереть папку
void EtesaLKillOrphanCores();
void EtesaLAttachCoreProcess(DWORD pid);
void EtesaLRegisterSessionCoreProcesses(DWORD xray_pid, DWORD singbox_pid);
void EtesaLClearSessionCoreProcesses();

#endif  // RUNNER_WINDOWS_CORE_LIFECYCLE_H_
