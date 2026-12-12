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

#import "DEScriptingInterface.h"

#import <EditorLib/DEEditor.h>
#import <EditorLib/DEModelController.h>
#import <EngineTypeAdapter/objc_collections_interop.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <diamond/jsiconsole/IJSLogger.h>
#import <hermes/hermes.h>

#import "Composition.h"
#import "FSClass.h"
#import "HTTPClass.h"
#import "HostTypes.h"
#import "TimeManager.h"
#import "UIClass.h"

using namespace facebook::jsi;
using namespace facebook::hermes;
using namespace diamond::editor::scripting;

NS_ASSUME_NONNULL_BEGIN

@implementation DEScriptingInterface {
  DEScriptExecutionStatus _status;
  std::unique_ptr<HermesRuntime> _runtime;
  std::unique_ptr<diamond::js::IJSLogger> _logger;
  std::unique_ptr<UIClass> _uiObject;
  std::unique_ptr<FSClass> _fsObject;
  std::shared_ptr<Composition> _compositionObject;
  std::shared_ptr<TimeManager> _timeManager;
  std::shared_ptr<HTTPClass> _httpObject;
  std::string _jsGlueCode; // Collect all the needed JS code we need to inject in each script.
}

- (instancetype)initWithEditor:(DEEditor *)editor logger:(std::unique_ptr<diamond::js::IJSLogger>)logger
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _status = DEScriptExecutionStatus::NotStarted;

  if (logger == nullptr) {
    _logger = std::make_unique<diamond::js::IJSLogger>();
  } else {
    _logger = std::move(logger);
  }

  _runtime = makeHermesRuntime();
  _logger->installOnRuntime(*_runtime);

  _uiObject = std::make_unique<UIClass>();
  _uiObject->installOnRuntime(*_runtime);

  _fsObject = std::make_unique<FSClass>();
  _fsObject->installOnRuntime(*_runtime);

  _httpObject = std::make_shared<HTTPClass>();
  _httpObject->installOnRuntime(*_runtime);

  _timeManager = std::make_shared<TimeManager>();
  _timeManager->installOnRuntime(*_runtime);

  _compositionObject = std::make_shared<Composition>(editor);
  _compositionObject->installOnRuntime(*_runtime);

  Vector::installAsGlobalCtor(*_runtime);
  _jsGlueCode += Vector::wrapperConstructorCode() + "\n";

  diamond::editor::scripting::Size::installAsGlobalCtor(*_runtime);
  _jsGlueCode += diamond::editor::scripting::Size::wrapperConstructorCode() + "\n";

  return self;
}

- (DEScriptExecutionStatus)status
{
  if (_status == DEScriptExecutionStatus::Running) {
    if (!self.hasPendingTasks) {
      _status = DEScriptExecutionStatus::Done;
    }
  }
  return _status;
}

- (BOOL)hasPendingTasks
{
  return _timeManager->hasPendingTasks() || _httpObject->hasPendingTasks() || _compositionObject->hasPendingTasks();
}

- (void)runScript:(NSString *)string
{
  try {
    std::string script = _jsGlueCode + diamond::fromNSString(string);
    _status = DEScriptExecutionStatus::Running;
    _runtime->evaluateJavaScript(std::make_unique<StringBuffer>(script), "");
    if (!self.hasPendingTasks) {
      _status = DEScriptExecutionStatus::Done;
    }
  } catch (JSError &e) {
    _status = DEScriptExecutionStatus::Done;
    _logger->error(e.getMessage() + "\n" + e.getStack());
  } catch (JSINativeException &j) {
    _status = DEScriptExecutionStatus::Done;
    _logger->error(std::string("JSI Native error:\n") + std::string(j.what()));
  }
}

@end

NS_ASSUME_NONNULL_END
