#include "badge_icon.h"

#include <gdiplus.h>

// В заголовках GDI+ (Windows SDK и mingw) типы и перечисления лежат в
// пространстве имён Gdiplus, плоский API — в Gdiplus::DllExports.
using namespace Gdiplus;
using namespace Gdiplus::DllExports;

#include <string>

namespace {

// Цвет круга — системный красный бейджа (#FF3B30), число — белое: как в Dock.
constexpr ARGB kCircleColor = 0xFFFF3B30;
constexpr ARGB kTextColor = 0xFFFFFFFF;

// Заголовок с палитрой: у 1-битной маски после заголовка система ждёт два
// цвета — одного заголовка ей мало, таблица читалась бы за концом структуры.
struct DibInfo {
  BITMAPINFOHEADER header;
  RGBQUAD colors[2];
};

// Сторона сверху вниз, [bits] на пиксель; содержимое обнулено (32 бита —
// прозрачный фон, 1 бит — маска «рисовать везде»).
HBITMAP CreateDib(int size, int bits, HDC dc, void** pixels) {
  DibInfo info{};
  info.header.biSize = sizeof(info.header);
  info.header.biWidth = size;
  info.header.biHeight = -size;
  info.header.biPlanes = 1;
  info.header.biBitCount = static_cast<WORD>(bits);
  info.header.biCompression = BI_RGB;
  return CreateDIBSection(dc, reinterpret_cast<BITMAPINFO*>(&info),
                          DIB_RGB_COLORS, pixels, nullptr, 0);
}

std::wstring BadgeText(int count) {
  if (count > 99) {
    return L"99+";
  }
  return std::to_wstring(count);
}

// Одна цифра — крупно, две — меньше, «99+» — ещё меньше, чтобы влезло в круг.
float FontSize(const std::wstring& text, int size) {
  if (text.size() == 1) {
    return size * 0.8f;
  }
  if (text.size() == 2) {
    return size * 0.6f;
  }
  return size * 0.44f;
}

}  // namespace

GdiplusSession::GdiplusSession() {
  GdiplusStartupInput input;
  GdiplusStartup(&token_, &input, nullptr);
}

GdiplusSession::~GdiplusSession() { GdiplusShutdown(token_); }

HICON MakeBadgeIcon(int count, int size) {
  if (count <= 0 || size <= 0) {
    return nullptr;
  }
  HDC screen = GetDC(nullptr);
  HDC dc = CreateCompatibleDC(screen);
  ReleaseDC(nullptr, screen);
  if (dc == nullptr) {
    return nullptr;
  }
  void* pixels = nullptr;
  HBITMAP color = CreateDib(size, 32, dc, &pixels);
  HBITMAP mask = CreateDib(size, 1, dc, &pixels);
  if (color == nullptr || mask == nullptr) {
    if (color != nullptr) {
      DeleteObject(color);
    }
    if (mask != nullptr) {
      DeleteObject(mask);
    }
    DeleteDC(dc);
    return nullptr;
  }
  HGDIOBJ previous = SelectObject(dc, color);

  GpGraphics* graphics = nullptr;
  GpSolidFill* brush = nullptr;
  GpFontFamily* family = nullptr;
  GpFont* font = nullptr;
  GpStringFormat* format = nullptr;
  if (GdipCreateFromHDC(dc, &graphics) == Ok) {
    // Круг ложится на прозрачный фон копированием: при обычном смешивании
    // сглаженные края подмешивают прозрачный чёрный, и по кругу идёт тёмная
    // кайма. Число рисуется поверх непрозрачного круга — там смешивание
    // обычное.
    GdipSetCompositingMode(graphics, CompositingModeSourceCopy);
    GdipSetSmoothingMode(graphics, SmoothingModeAntiAlias);
    GdipCreateSolidFill(kCircleColor, &brush);
    GdipFillEllipseI(graphics, brush, 0, 0, size, size);
    GdipSetCompositingMode(graphics, CompositingModeSourceOver);
    GdipSetTextRenderingHint(graphics, TextRenderingHintAntiAlias);
    if (GdipCreateFontFamilyFromName(L"Segoe UI", nullptr, &family) != Ok) {
      GdipGetGenericFontFamilySansSerif(&family);
    }
    const std::wstring text = BadgeText(count);
    GdipCreateFont(family, FontSize(text, size), FontStyleBold, UnitPixel,
                   &font);
    GdipCreateStringFormat(0, 0, &format);
    GdipSetStringFormatAlign(format, StringAlignmentCenter);
    GdipSetStringFormatLineAlign(format, StringAlignmentCenter);
    // «99+» не переносится строкой вниз.
    GdipSetStringFormatFlags(format, StringFormatFlagsNoWrap);
    // Отступ сверху: строка центрируется по высоте строки, а не цифр — без
    // него число стоит ниже середины.
    RectF layout{0.0f, -size * 0.08f, static_cast<float>(size),
                 static_cast<float>(size)};
    GdipSetSolidFillColor(brush, kTextColor);
    GdipDrawString(graphics, text.c_str(), -1, font, &layout, format, brush);
  }
  if (format != nullptr) {
    GdipDeleteStringFormat(format);
  }
  if (font != nullptr) {
    GdipDeleteFont(font);
  }
  if (family != nullptr) {
    GdipDeleteFontFamily(family);
  }
  if (brush != nullptr) {
    GdipDeleteBrush(brush);
  }
  if (graphics != nullptr) {
    GdipDeleteGraphics(graphics);
  }

  SelectObject(dc, previous);
  // Значок с альфа-каналом: видимость пикселя задаёт альфа цвета, маска
  // (все нули) разрешает рисовать везде.
  ICONINFO icon_info{};
  icon_info.fIcon = TRUE;
  icon_info.hbmMask = mask;
  icon_info.hbmColor = color;
  HICON icon = CreateIconIndirect(&icon_info);
  DeleteObject(mask);
  DeleteObject(color);
  DeleteDC(dc);
  return icon;
}
