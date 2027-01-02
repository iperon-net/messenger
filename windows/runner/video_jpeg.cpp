#include "video_jpeg.h"

#include <objidl.h>
#include <wincodec.h>
#include <wrl/client.h>

#include <algorithm>

namespace video_jpeg {
namespace {

using Microsoft::WRL::ComPtr;

// Размер не больше [max_side] по большей стороне, не меньше пикселя.
void ScaledSize(uint32_t width, uint32_t height, uint32_t max_side,
                uint32_t* out_width, uint32_t* out_height) {
  *out_width = width;
  *out_height = height;
  const uint32_t longest = std::max(width, height);
  if (max_side == 0 || longest <= max_side) {
    return;
  }
  const double scale = static_cast<double>(max_side) / longest;
  *out_width = std::max(1u, static_cast<uint32_t>(width * scale + 0.5));
  *out_height = std::max(1u, static_cast<uint32_t>(height * scale + 0.5));
}

}  // namespace

bool Write(const uint8_t* rgb, uint32_t width, uint32_t height,
           uint32_t max_side, float quality, const std::wstring& path) {
  ComPtr<IWICImagingFactory> factory;
  HRESULT hr = CoCreateInstance(CLSID_WICImagingFactory, nullptr,
                                CLSCTX_INPROC_SERVER, IID_PPV_ARGS(&factory));
  if (FAILED(hr)) {
    return false;
  }
  // Буфер кадра живёт до конца записи: растровый образ ссылается на память
  // вызывающего, а не копирует её.
  ComPtr<IWICBitmap> bitmap;
  if (SUCCEEDED(hr)) {
    hr = factory->CreateBitmapFromMemory(
        width, height, GUID_WICPixelFormat32bppBGR, width * 4, width * height * 4,
        const_cast<BYTE*>(rgb), &bitmap);
  }
  ComPtr<IWICBitmapSource> source;
  if (SUCCEEDED(hr)) {
    UINT32 out_width = 0;
    UINT32 out_height = 0;
    ScaledSize(width, height, max_side, &out_width, &out_height);
    if (out_width == width && out_height == height) {
      source = bitmap;
    } else {
      // Уменьшение — качественным фильтром (Fant): билинейный с 4K до 320
      // даёт рябь.
      ComPtr<IWICBitmapScaler> scaler;
      hr = factory->CreateBitmapScaler(&scaler);
      if (SUCCEEDED(hr)) {
        hr = scaler->Initialize(bitmap.Get(), out_width, out_height,
                                WICBitmapInterpolationModeFant);
      }
      source = scaler;
    }
  }
  // Файл перезаписывается: запись в существующий оставил бы хвост, если новый
  // JPEG короче.
  //
  // Пишется во временный файл рядом: при сбое (масштабирование, недописанный
  // файл) существующий остаётся на месте; готовый — заменяет его.
  const std::wstring temporary = path + L".tmp";
  DeleteFileW(temporary.c_str());
  ComPtr<IWICStream> stream;
  if (SUCCEEDED(hr)) {
    hr = factory->CreateStream(&stream);
  }
  if (SUCCEEDED(hr)) {
    hr = stream->InitializeFromFilename(temporary.c_str(), GENERIC_WRITE);
  }
  ComPtr<IWICBitmapEncoder> encoder;
  if (SUCCEEDED(hr)) {
    hr = factory->CreateEncoder(GUID_ContainerFormatJpeg, nullptr, &encoder);
  }
  if (SUCCEEDED(hr)) {
    hr = encoder->Initialize(stream.Get(), WICBitmapEncoderNoCache);
  }
  ComPtr<IWICBitmapFrameEncode> frame;
  ComPtr<IPropertyBag2> options;
  if (SUCCEEDED(hr)) {
    hr = encoder->CreateNewFrame(&frame, &options);
  }
  if (SUCCEEDED(hr)) {
    PROPBAG2 option{};
    option.pstrName = const_cast<LPOLESTR>(L"ImageQuality");
    VARIANT value;
    VariantInit(&value);
    value.vt = VT_R4;
    value.fltVal = quality;
    hr = options->Write(1, &option, &value);
  }
  if (SUCCEEDED(hr)) {
    hr = frame->Initialize(options.Get());
  }
  if (SUCCEEDED(hr)) {
    hr = frame->WriteSource(source.Get(), nullptr);
  }
  if (SUCCEEDED(hr)) {
    hr = frame->Commit();
  }
  if (SUCCEEDED(hr)) {
    hr = encoder->Commit();
  }
  // Кодировщик держит файл до разрушения — отпустить до замены.
  frame.Reset();
  encoder.Reset();
  stream.Reset();
  if (SUCCEEDED(hr) &&
      !MoveFileExW(temporary.c_str(), path.c_str(),
                   MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH)) {
    hr = HRESULT_FROM_WIN32(GetLastError());
  }
  if (FAILED(hr)) {
    DeleteFileW(temporary.c_str());
  }
  return SUCCEEDED(hr);
}

}  // namespace video_jpeg
