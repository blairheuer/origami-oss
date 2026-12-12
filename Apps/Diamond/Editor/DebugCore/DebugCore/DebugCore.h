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

#pragma once

/**
 Shared header for the most common parts of the debug core infra.
 When referencing debug code outside of a debug command, you should
 wrap the code like this to ensure that it won't be compiled versions without debug core support.
 This is to ensure our code doesn't have additional overhead on builds that don't need the additional info.

 #if DEBUG_CONSOLE
  [DDebugSession sendEvent...];
 #endif
 */
#import <DebugCore/DDebugAsyncLog.h>
#import <DebugCore/DDebugCommand.h>
#import <DebugCore/DDebugCommandDefinition.h>
#import <DebugCore/DDebugCommandMenu.h>
#import <DebugCore/DDebugCommandState.h>
#import <DebugCore/DDebugConsoleOutput.h>
#import <DebugCore/DDebugExecutionContext.h>
#import <DebugCore/DDebugHelpers.h>
#import <DebugCore/DDebugSession.h>
#import <DebugCore/DebugCoreDefines.h>
