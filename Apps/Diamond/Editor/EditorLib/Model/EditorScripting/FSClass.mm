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

#import "FSClass.h"

#import <EngineTypeAdapter/objc_interop.h>
#include <hermes/hermes.h>

#import "HostTypes.h"

using namespace facebook::jsi;
using namespace facebook::hermes;

namespace diamond::editor::scripting {
Function FSClass::readFn(facebook::jsi::Runtime &runtime)
{
  return Function::createFromHostFunction(
    runtime,
    PropNameID::forAscii(runtime, "readFile"),
    2,
    [](Runtime &rt, const Value &thisVal, const Value *args, size_t count) {
      if (count != 2) {
        throw JSError(rt, "readFile requires 2 parameters.");
      }

      auto path = args[0].getString(rt).utf8(rt);
      auto userCallbackRef = std::make_shared<Object>(args[1].getObject(rt));

      NSURL *url = [NSURL fileURLWithPath:diamond::toNSString(path)];
      if (!url) {
        throw JSError(rt, "Invalid URL to read.");
      }
      std::shared_ptr<Resource> resource = std::make_shared<Resource>(url);

      Value contents;
      Value errValue = Value::null();
      auto type = resource->asProspectiveResource().type;
      if (type == DEResourceTypeDataFile || type == DEResourceTypeUnknown) {
        NSError *error;
        NSString *fileContents = [NSString stringWithContentsOfURL:url encoding:NSUTF8StringEncoding error:&error];
        contents =
          (fileContents.length > 0) ? String::createFromUtf8(rt, diamond::fromNSString(fileContents)) : Value::null();
        error ? String::createFromUtf8(rt, diamond::fromNSString(error.description)) : Value::null();
      } else {
        contents = Object::createFromHostObject(rt, resource);
      }

      userCallbackRef->asFunction(rt).call(rt, contents, errValue);

      return Value::undefined();
    });
}

Function FSClass::writeFn(facebook::jsi::Runtime &runtime)
{
  return Function::createFromHostFunction(
    runtime,
    PropNameID::forAscii(runtime, "writeFile"),
    3,
    [](Runtime &rt, const Value &thisVal, const Value *args, size_t count) {
      if (count != 3) {
        throw JSError(rt, "writeFile requires 3 parameters.");
      }

      std::string stringContent;
      std::shared_ptr<Resource> resourceContent = nullptr;
      auto badContentParam = JSError(rt, "writeFile content parameter must be a string or Resource object.");

      auto path = args[0].getString(rt).utf8(rt);
      // Content can be a string or a Resource object, anything else is wrong.
      if (args[1].isString()) {
        stringContent = args[1].getString(rt).utf8(rt);
      } else if (args[1].isObject()) {
        auto contentObject = args[1].getObject(rt);
        if (!contentObject.isHostObject(rt)) {
          throw badContentParam;
        }
        resourceContent = std::dynamic_pointer_cast<Resource>(contentObject.getHostObject(rt));
      } else {
        throw badContentParam;
      }
      auto userCallbackRef = std::make_shared<Object>(args[2].getObject(rt));

      NSError *error;
      NSString *dstPath = diamond::toNSString(path);
      if (dstPath == nil) {
        throw JSError(rt, "Error you need to provide a valid file path.");
      }
      if (resourceContent) {
        if (auto data = resourceContent->asProspectiveResource().data) {
          [data writeToFile:dstPath options:NSDataWritingAtomic error:&error];
        } else if (auto url = resourceContent->getURL()) {
          // If the content is just an URL we just copy the file.
          auto urlPath = url.path;
          if (urlPath == nil) {
            throw JSError(rt, "Unexpected error: Resource does not have a valid file path.");
          }
          [[NSFileManager defaultManager] copyItemAtPath:urlPath toPath:dstPath error:&error];
        } else {
          error = [NSError errorWithDomain:@"com.meta.Diamond.scripting"
                                      code:0
                                  userInfo:@ {
                                    NSLocalizedRecoverySuggestionErrorKey : @"Data missing.",
                                    NSLocalizedDescriptionKey : @"Data missing."
                                  }];
        }
      } else {
        NSString *fileContents = diamond::toNSString(stringContent);
        [fileContents writeToFile:dstPath atomically:YES encoding:NSUTF8StringEncoding error:&error];
      }
      auto errValue = error ? String::createFromUtf8(rt, diamond::fromNSString(error.description)) : Value::null();
      userCallbackRef->asFunction(rt).call(rt, errValue);

      return Value::undefined();
    });
}

Function FSClass::dirContentFn(facebook::jsi::Runtime &runtime)
{
  return Function::createFromHostFunction(
    runtime,
    PropNameID::forAscii(runtime, "contentsOfDirectory"),
    3,
    [](Runtime &rt, const Value &thisVal, const Value *args, size_t count) {
      if (count != 1) {
        throw JSError(rt, "enumerateDirectory requires 1 parameter.");
      }

      auto path = args[0].getString(rt).utf8(rt);

      NSError *error;
      auto contents = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:diamond::toNSString(path) error:&error];

      auto array = Array(rt, contents.count);
      for (NSInteger i = 0; i < contents.count; i++) {
        array.setValueAtIndex(rt, i, String::createFromUtf8(rt, diamond::fromNSString(contents[i])));
      }

      return Value(rt, array);
    });
}

Function FSClass::isDirectoryFn(facebook::jsi::Runtime &runtime)
{
  return Function::createFromHostFunction(
    runtime,
    PropNameID::forAscii(runtime, "isDirectory"),
    3,
    [](Runtime &rt, const Value &thisVal, const Value *args, size_t count) {
      if (count != 1) {
        throw JSError(rt, "isDirectory requires 1 parameter.");
      }

      auto path = args[0].getString(rt).utf8(rt);

      BOOL isDir = NO;
      if ([[NSFileManager defaultManager] fileExistsAtPath:diamond::toNSString(path) isDirectory:&isDir]) {
        return Value(
          isDir ==
          YES); // This seems redundant, but bool and BOOL are having a mismatch type for the compiler so this is needed.
      }
      return Value(false);
    });
}

void FSClass::installOnRuntime(facebook::jsi::Runtime &runtime)
{
  auto FSObject = Object(runtime);

  FSObject.setProperty(runtime, "readFile", readFn(runtime));
  FSObject.setProperty(runtime, "writeFile", writeFn(runtime));
  FSObject.setProperty(runtime, "contentsOfDirectory", dirContentFn(runtime));
  FSObject.setProperty(runtime, "isDirectory", isDirectoryFn(runtime));

  runtime.global().setProperty(runtime, "FS", FSObject);
}
} // namespace diamond::editor::scripting
