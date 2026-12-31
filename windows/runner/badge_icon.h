#ifndef RUNNER_BADGE_ICON_H_
#define RUNNER_BADGE_ICON_H_

#include <windows.h>

// Сеанс GDI+ — один на поток, пока живут нарисованные им объекты (бейдж на
// кнопке панели задач, tray_icon.cpp). Запускается в конструкторе,
// останавливается в деструкторе.
class GdiplusSession {
 public:
  GdiplusSession();
  ~GdiplusSession();
  GdiplusSession(const GdiplusSession&) = delete;
  GdiplusSession& operator=(const GdiplusSession&) = delete;

 private:
  ULONG_PTR token_ = 0;
};

// Значок бейджа: красный круг с числом [count] (свыше 99 — «99+»), как бейдж
// значка в Dock на macOS; [size] — сторона в пикселях. Владелец освобождает
// через DestroyIcon; nullptr — не нарисовался.
HICON MakeBadgeIcon(int count, int size);

#endif  // RUNNER_BADGE_ICON_H_
