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

#import "DEApplication.h"

#import "DECrashManager.h"

@implementation DEApplication

/*
 * Some exceptions reach here instead of the NSExceptionHandler. For example, an exception from
 * NSOutlineView when collapsing something that it thinks is already collapsed.
 */
- (void)reportException:(NSException *)exception
{
  [super reportException:exception];

  [DECrashManager reportException:exception];
}

/* Note that according to https://github.com/bitstadium/HockeySDK-Mac/blob/5.1.1/Classes/CrashReporting/BITCrashExceptionApplication.h
 * Exceptions that happen inside an IBAction implementation do not trigger a call to [NSApplication reportException:]
 * nor do they trigger a registered NSUncaughtExceptionHandler. Hockey handles this by overriding -(void)sendEvent:(NSEvent *)theEvent
 * but for now we don't do that in Origami because we aren't using IBAction and are worried that try/catch block will cause the
 * crash reports to lose their useful stack trace.
 */

@end
