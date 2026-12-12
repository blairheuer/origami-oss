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

#import <AppKit/AppKit.h>
#import <Utils/DDefines.h>

/*
 An NSTextField that vertically aligns its text
 Based on https://stackoverflow.com/questions/8624834/how-do-i-vertically-center-align-text-in-a-nstextfield
 */
@interface DEVerticallyCenteredTextField : NSTextField

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, assign) CGFloat cornerRadius;

@end
