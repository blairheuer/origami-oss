/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#include "IJSLogger.h"

#include <iostream>
#include <ostream>
#include <sstream>

#include <hermes/hermes.h>

#include "LoggableHostObject.h"

using namespace facebook::jsi;
using namespace facebook::hermes;

#pragma mark - Fwd declaration

static std::string _print(Runtime& rt, const Value* args, size_t count);
static void
_printSymbol(std::stringstream& stream, Runtime& rt, const Symbol& sym);
static void
_printFunction(std::stringstream& stream, Runtime& rt, const Function& fn);
static void
_printArrayBuffer(std::stringstream& stream, Runtime& rt, ArrayBuffer arr);
static void _printObject(std::stringstream& stream, Runtime& rt, Object obj);
static void
_printArray(std::stringstream& stream, Runtime& rt, const Array& arr);
static void _printValue(std::stringstream& stream, Runtime& rt, const Value& v);

namespace diamond::js {
#pragma mark - Methods to override.

void IJSLogger::log(const std::string& message) {}

void IJSLogger::error(const std::string& message) {}

void IJSLogger::warn(const std::string& message) {}

void IJSLogger::watch(const std::string& key, const std::string& message) {}

#pragma mark - Install Hooks

void IJSLogger::installOnRuntime(facebook::jsi::Runtime& runtime) {
  auto console = Object(runtime);

  Function log = Function::createFromHostFunction(
      runtime,
      PropNameID::forAscii(runtime, "log"),
      1,
      [this](
          Runtime& rt, const Value& thisVal, const Value* args, size_t count) {
        this->log(_print(rt, args, count));
        return Value::undefined();
      });

  Function err = Function::createFromHostFunction(
      runtime,
      PropNameID::forAscii(runtime, "error"),
      1,
      [this](
          Runtime& rt, const Value& thisVal, const Value* args, size_t count) {
        this->error(_print(rt, args, count));
        return Value::undefined();
      });

  Function warn = Function::createFromHostFunction(
      runtime,
      PropNameID::forAscii(runtime, "warn"),
      1,
      [this](
          Runtime& rt, const Value& thisVal, const Value* args, size_t count) {
        this->warn(_print(rt, args, count));
        return Value::undefined();
      });

  Function watch = Function::createFromHostFunction(
      runtime,
      PropNameID::forAscii(runtime, "watch"),
      2,
      [this](
          Runtime& rt, const Value& thisVal, const Value* args, size_t count) {
        // For the watch command we must have two parameters, the key and the
        // values to log.
        if (count != 2) {
          return Value::undefined();
        }

        // Key must be a string value.
        std::string key;
        if (args[0].isString()) {
          key = args[0].getString(rt).utf8(rt);
        } else {
          return Value::undefined();
        }

        std::stringstream stream;
        _printValue(stream, rt, args[1]);

        this->watch(key, stream.str());
        return Value::undefined();
      });

  console.setProperty(runtime, "log", log);
  console.setProperty(runtime, "error", err);
  console.setProperty(runtime, "warn", warn);
  console.setProperty(runtime, "watch", watch);

  runtime.global().setProperty(runtime, "console", console);
}
} // end namespace diamond::js

#pragma mark - Private impl methods

static std::string _print(Runtime& rt, const Value* args, size_t count) {
  std::stringstream stream;
  for (size_t i = 0; i < count; i++) {
    _printValue(stream, rt, args[i]);
    if (i + 1 < count) {
      stream << " ";
    }
  }
  return stream.str();
}

static void
_printValue(std::stringstream& stream, Runtime& rt, const Value& v) {
  if (v.isUndefined()) {
    stream << "undefined";
  } else if (v.isNull()) {
    stream << "null";
  } else if (v.isBool()) {
    stream << (v.asBool() ? "true" : "false");
  } else if (v.isNumber()) {
    stream << v.asNumber();
  } else if (v.isString()) {
    stream << v.getString(rt).utf8(rt);
  } else if (v.isSymbol()) {
    _printSymbol(stream, rt, v.asSymbol(rt));
  } else if (v.isObject()) {
    _printObject(stream, rt, v.getObject(rt));
  }
}

static void
_printArray(std::stringstream& stream, Runtime& rt, const Array& arr) {
  stream << "[";
  const size_t length = arr.length(rt);
  for (size_t i = 0; i < length; i++) {
    _printValue(stream, rt, arr.getValueAtIndex(rt, i));
    if (i + 1 < length) {
      stream << ", ";
    }
  }
  stream << "]";
}

static void
_printNormalObject(std::stringstream& stream, Runtime& rt, const Object& obj) {
  auto props = obj.getPropertyNames(rt);
  stream << "{";
  const size_t length = props.length(rt);
  for (size_t i = 0; i < length; i++) {
    const std::string propertyName =
        props.getValueAtIndex(rt, i).asString(rt).utf8(rt);
    stream << propertyName;
    stream << ":";
    _printValue(stream, rt, obj.getProperty(rt, propertyName.c_str()));
    if (i + 1 < length) {
      stream << ", ";
    }
  }
  stream << "}";
}

static void
_printMapObject(std::stringstream& stream, Runtime& rt, Object obj) {
  bool mapIsEmpty = true;

  stream << "{";

  // In order to print a Map object first we get the iterator
  auto iterator = obj.getPropertyAsFunction(rt, "entries")
                      .callWithThis(rt, obj, nullptr, 0)
                      .getObject(rt);

  while (true) {
    // Then we iterate the 'iterator' calling next function
    auto next = iterator.getPropertyAsFunction(rt, "next")
                    .callWithThis(rt, iterator, nullptr, 0)
                    .getObject(rt);

    // The Object returned by the iterator has two properties:
    // value : An array with the key and value.
    // done: wich is a boolean value indicating the end of the iterator.
    auto done = next.getProperty(rt, "done").asBool();
    if (done) {
      if (!mapIsEmpty) {
        // go back 2 chars to remove the trailing ", "
        // This is needed because we don't know the number of elements in the
        // iterator therefore we cannot reliably stop printing ',' in the
        // penultimate element.
        stream.seekp(-2, stream.cur);
      }
      break;
    } else {
      // If done is false, it means that we have an element to print on the map.
      mapIsEmpty = false;

      // The value property is an array containing the key and the value.
      auto value = next.getProperty(rt, "value").asObject(rt).asArray(rt);
      _printValue(stream, rt, value.getValueAtIndex(rt, 0));
      stream << ":";
      _printValue(stream, rt, value.getValueAtIndex(rt, 1));
      stream << ", ";
    }
  }

  stream << "}";
}

static void _printHostObject(
    std::stringstream& stream,
    Runtime& rt,
    std::shared_ptr<diamond::js::LoggableHostObject> obj) {
  auto props = obj->getPropertyNames(rt);
  stream << obj->jsClassName() << "{";
  const size_t length = props.size();
  for (size_t i = 0; i < length; i++) {
    const std::string propertyName = props.at(i).utf8(rt);
    stream << propertyName;
    stream << ":";
    _printValue(stream, rt, obj->get(rt, props.at(i)));
    if (i + 1 < length) {
      stream << ", ";
    }
  }
  stream << "}";
}

static void _printObject(std::stringstream& stream, Runtime& rt, Object obj) {
  if (obj.isArray(rt)) {
    _printArray(stream, rt, obj.asArray(rt));
  } else if (obj.isArrayBuffer(rt)) {
    _printArrayBuffer(stream, rt, obj.getArrayBuffer(rt));
  } else if (obj.isFunction(rt)) {
    _printFunction(stream, rt, obj.asFunction(rt));
  } else if (obj.isHostObject(rt)) {
    auto hostObject = obj.asHostObject(rt);
    auto loggableObject =
        std::dynamic_pointer_cast<diamond::js::LoggableHostObject>(hostObject);
    if (loggableObject) {
      _printHostObject(stream, rt, loggableObject);
    } else {
      stream << "[Host Object]";
    }
  } else {
    // Check if the object is Map, if so we need to print it differently.
    // Map unlike a regular object does not have named properties
    // so in order to print it we need to 'execute' a few functions to fetch the
    // values.
    auto mapCtor = rt.global().getPropertyAsFunction(rt, "Map");
    if (obj.instanceOf(rt, mapCtor)) {
      _printMapObject(stream, rt, std::move(obj));
    } else {
      _printNormalObject(stream, rt, obj);
    }
  }
}

static void
_printArrayBuffer(std::stringstream& stream, Runtime& rt, ArrayBuffer arr) {
  stream << "[Array buffer]";
}

static void
_printFunction(std::stringstream& stream, Runtime& rt, const Function& fn) {
  stream << "[Function]";
}

static void
_printSymbol(std::stringstream& stream, Runtime& rt, const Symbol& sym) {
  stream << sym.toString(rt);
}
