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

#include <memory>

#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@class DEEditor;

namespace diamond::js {
class IJSLogger;
}

enum class DEScriptExecutionStatus {
  NotStarted,
  Running,
  Done,
};

D_FINAL_CLASS
@interface DEScriptingInterface : NSObject
D_INIT_AND_NEW_UNAVAILABLE
// TODO: If possible avoid passing Editor and pass just the Composition, Values, resources, etc.
- (instancetype)initWithEditor:(DEEditor *)editor
                        logger:(std::unique_ptr<diamond::js::IJSLogger>)logger NS_DESIGNATED_INITIALIZER;

- (void)runScript:(NSString *)string;

@property (nonatomic, readonly) DEScriptExecutionStatus status;

@end

NS_ASSUME_NONNULL_END
