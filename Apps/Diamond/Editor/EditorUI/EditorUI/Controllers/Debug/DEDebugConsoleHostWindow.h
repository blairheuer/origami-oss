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

#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

/**
 Hosts multiple tabs to support multiple debug consoles. This allows
 us to have a "global" debug console but also have a console for each open document.
 The debug console should be accessible even when no documents are open, but commands
 will be limited. See DDebugCommand.h for more info
 */
@interface DEDebugConsoleHostWindow : NSWindow

@end

NS_ASSUME_NONNULL_END
