#ifndef RUNNER_TUNNEL_CHANNEL_HANDLER_H_
#define RUNNER_TUNNEL_CHANNEL_HANDLER_H_

#include <flutter/flutter_engine.h>

#include <functional>
#include <string>

void RegisterEtesaLTunnelChannel(flutter::FlutterEngine* engine);

// для своих потоков из других файлов раннера: канал Flutter отвечает только на потоке платформы
void EtesaLPostToPlatformThread(std::function<void()> task);

bool EtesaLProcessIsAdmin();

// второй экземпляр с --autostart пересылает подключение
void EtesaLRequestAutostartConnect();

// до движка, Dart заберёт через getPendingDeepLink
void EtesaLSetPendingDeepLink(const std::string& url);

void EtesaLRequestDeepLink(const std::string& url);

void EtesaLNotifyHotkeyPressed(const std::string& action);

// Dart по нему ставит на паузу анимацию и опрос трафика: жизненный цикл Flutter отдаёт SW_HIDE как inactive, не hidden
void EtesaLNotifyWindowVisibility(bool visible);

// чтобы после перезагрузки интернет был до запуска etesaL
void EtesaLClearSystemProxyOnSessionEnd();

// после удаления приложение больше не стартует и свой зависший прокси уже не снимет
void EtesaLClearStaleSystemProxy();

#endif  // RUNNER_TUNNEL_CHANNEL_HANDLER_H_
