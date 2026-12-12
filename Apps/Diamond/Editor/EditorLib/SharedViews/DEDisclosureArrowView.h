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
#import <DYDesktop/DYView.h>
#import <Utils/DDefines.h>

#pragma once

const CGFloat kDEDisclosureArrowDirectionUp = 0;
const CGFloat kDEDisclosureArrowDirectionDown = M_PI;
const CGFloat kDEDisclosureArrowDirectionRight = 3 * M_PI_2;
const CGFloat kDEDisclosureArrowDirectionLeft = M_PI_2;

@interface DEDisclosureArrowView : DYView

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE

@property (nonatomic, assign) CGFloat progress;
@property (nonatomic, assign) CGFloat start;
@property (nonatomic, assign) CGFloat end;
@property (nonatomic, assign) CGPathRef path;
@property (nonatomic, copy) NSColor *color;

@end
