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

#import "UIClass.h"

#import <Foundation/Foundation.h>

#import <EngineTypeAdapter/objc_interop.h>
#import <hermes/hermes.h>

using namespace facebook::jsi;
using namespace facebook::hermes;

namespace diamond::editor::scripting {
Function UIClass::alertFn(facebook::jsi::Runtime &runtime)
{
  return Function::createFromHostFunction(
    runtime,
    PropNameID::forAscii(runtime, "alert"),
    3,
    [](Runtime &rt, const Value &thisVal, const Value *args, size_t count) {
      if (count != 3) {
        throw JSError(rt, "alert requires 3 parameters.");
      }

      auto strMessage = args[0].getString(rt).utf8(rt);
      auto userCallbackRef = std::make_shared<Object>(args[2].getObject(rt));
      auto buttonsArr = args[1].getObject(rt).asArray(rt);

      NSAlert *alert = [NSAlert new];
      alert.messageText = NSLocalizedString(@"Script", nil);
      alert.informativeText = diamond::toNSString(strMessage);

      const size_t length = buttonsArr.length(rt);
      for (size_t i = 0; i < length; i++) {
        const auto btnStr = buttonsArr.getValueAtIndex(rt, i).getString(rt).utf8(rt);
        [alert addButtonWithTitle:diamond::toNSString(btnStr)];
      }
      if (length == 0) {
        [alert addButtonWithTitle:NSLocalizedString(@"OK", @"Default button title for an alert created by a script")];
      }

      NSModalResponse response = [alert runModal];
      userCallbackRef->asFunction(rt).call(rt, Value(static_cast<int>(response - NSAlertFirstButtonReturn)));

      return Value::undefined();
    });
}

Function UIClass::promptFn(facebook::jsi::Runtime &runtime)
{
  return Function::createFromHostFunction(
    runtime,
    PropNameID::forAscii(runtime, "prompt"),
    2,
    [](Runtime &rt, const Value &thisVal, const Value *args, size_t count) {
      if (count != 2) {
        throw JSError(rt, "prompt requires 2 parameters.");
      }

      auto strMessage = args[0].getString(rt).utf8(rt);
      auto userCallbackRef = std::make_shared<Object>(args[1].getObject(rt));

      NSAlert *alert = [NSAlert new];
      alert.messageText = NSLocalizedString(@"Script", nil);
      alert.informativeText = diamond::toNSString(strMessage);
      [alert addButtonWithTitle:NSLocalizedString(@"OK", @"Button title that submits text entered in a script prompt")];
      [alert addButtonWithTitle:NSLocalizedString(@"Cancel", @"Button title that cancels a script prompt")];

      NSTextField *field = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 200, 24)];
      field.stringValue = @"";
      alert.accessoryView = field;

      [[alert window] setInitialFirstResponder:field];

      NSModalResponse response = [alert runModal];

      NSString *userInput = (response == NSAlertFirstButtonReturn) ? field.stringValue : @"";
      auto value = String::createFromUtf8(rt, diamond::fromNSString(userInput));
      userCallbackRef->asFunction(rt).call(rt, value);

      return Value::undefined();
    });
}

Function UIClass::fileDialogFn(facebook::jsi::Runtime &runtime)
{
  return Function::createFromHostFunction(
    runtime,
    PropNameID::forAscii(runtime, "fileDialog"),
    2,
    [](Runtime &rt, const Value &thisVal, const Value *args, size_t count) {
      if (count != 2) {
        throw JSError(rt, "fileDialog requires 2 parameters.");
      }

      auto userCallbackRef = std::make_shared<Object>(args[1].getObject(rt));
      auto configObject = args[0].getObject(rt);

      BOOL canChooseDirectories = NO;
      if (configObject.hasProperty(rt, "directories")) {
        canChooseDirectories = configObject.getProperty(rt, "directories").asBool();
      }

      BOOL allowsMultipleSelection = NO;
      if (configObject.hasProperty(rt, "multiple")) {
        allowsMultipleSelection = configObject.getProperty(rt, "multiple").asBool();
      }

      NSOpenPanel *openFilePanel = [NSOpenPanel openPanel];
      openFilePanel.canChooseDirectories = canChooseDirectories;
      openFilePanel.canChooseFiles = !canChooseDirectories;
      openFilePanel.allowsMultipleSelection = allowsMultipleSelection;
      openFilePanel.allowedFileTypes = nil;
      if (configObject.hasProperty(rt, "accepts")) {
        auto accepts = configObject.getProperty(rt, "accepts");
        if (accepts.isString()) {
          openFilePanel.allowedFileTypes = @[ diamond::toNSString(accepts.getString(rt).utf8(rt)) ];
        } else {
          auto array = accepts.getObject(rt).getArray(rt);
          const size_t length = array.length(rt);
          NSMutableArray<NSString *> *acceptedTypes = [NSMutableArray arrayWithCapacity:length];
          for (size_t i = 0; i < length; i++) {
            const auto str = array.getValueAtIndex(rt, i).getString(rt).utf8(rt);
            [acceptedTypes addObject:diamond::toNSString(str)];
          }
          openFilePanel.allowedFileTypes = acceptedTypes;
        }
      }

      const NSModalResponse buttonSelected = [openFilePanel runModal];

      NSArray<NSURL *> *urls = openFilePanel.URLs;
      const NSInteger length = (buttonSelected == NSModalResponseCancel) ? 0 : urls.count;

      auto array = Array(rt, length);
      for (NSInteger i = 0; i < length; i++) {
        NSURL *url = urls[i];
        array.setValueAtIndex(rt, i, String::createFromUtf8(rt, diamond::fromNSString(url.path)));
      }

      userCallbackRef->asFunction(rt).call(rt, Value(rt, array));

      return Value::undefined();
    });
}

void UIClass::installOnRuntime(facebook::jsi::Runtime &runtime)
{
  auto UIObject = Object(runtime);

  UIObject.setProperty(runtime, "alert", alertFn(runtime));
  UIObject.setProperty(runtime, "prompt", promptFn(runtime));
  UIObject.setProperty(runtime, "fileDialog", fileDialogFn(runtime));

  runtime.global().setProperty(runtime, "UI", UIObject);
}
} // namespace diamond::editor::scripting
