#ifndef RUNNER_CHANNEL_ARGS_H_
#define RUNNER_CHANNEL_ARGS_H_

#include <flutter/encodable_value.h>

#include <cstdint>
#include <string>
#include <vector>

#include "utils.h"

// Аргументы вызова метода канала — карта EncodableValue из Dart. Общее для
// каналов раннера (desktop, video).
namespace channel_args {

using flutter::EncodableList;
using flutter::EncodableMap;
using flutter::EncodableValue;

// Аргумент [key], если он есть и имеет тип T.
template <typename T>
const T* Arg(const EncodableMap* args, const char* key) {
  if (args == nullptr) {
    return nullptr;
  }
  const auto it = args->find(EncodableValue(key));
  if (it == args->end()) {
    return nullptr;
  }
  return std::get_if<T>(&it->second);
}

inline bool Flag(const EncodableMap* args, const char* key) {
  const bool* value = Arg<bool>(args, key);
  return value != nullptr && *value;
}

// Целый аргумент [key]; нет такого — 0.
inline int64_t IntArg(const EncodableMap* args, const char* key) {
  const int64_t* value = Arg<int64_t>(args, key);
  if (value != nullptr) {
    return *value;
  }
  // Имя не «small»: в rpcndr.h (идёт с windows.h) это макрос.
  const int32_t* narrow = Arg<int32_t>(args, key);
  return narrow != nullptr ? *narrow : 0;
}

// Строка [key] (UTF-8 из Dart) в UTF-16 для Win32; нет такой — пустая.
inline std::wstring TextArg(const EncodableMap* args, const char* key) {
  const std::string* text = Arg<std::string>(args, key);
  return text != nullptr ? Utf16FromUtf8(*text) : std::wstring();
}

// Список строк [key] (пути из Dart) в UTF-16; нет такого — пусто.
inline std::vector<std::wstring> TextListArg(const EncodableMap* args,
                                             const char* key) {
  const EncodableList* list = Arg<EncodableList>(args, key);
  std::vector<std::wstring> out;
  if (list != nullptr) {
    for (const EncodableValue& item : *list) {
      const std::string* text = std::get_if<std::string>(&item);
      if (text != nullptr) {
        out.push_back(Utf16FromUtf8(*text));
      }
    }
  }
  return out;
}

// Список дробных [key]; нет такого — пусто.
inline std::vector<double> DoubleListArg(const EncodableMap* args,
                                         const char* key) {
  const EncodableList* list = Arg<EncodableList>(args, key);
  std::vector<double> out;
  if (list != nullptr) {
    for (const EncodableValue& item : *list) {
      const double* number = std::get_if<double>(&item);
      if (number != nullptr) {
        out.push_back(*number);
      }
    }
  }
  return out;
}

}  // namespace channel_args

#endif  // RUNNER_CHANNEL_ARGS_H_
