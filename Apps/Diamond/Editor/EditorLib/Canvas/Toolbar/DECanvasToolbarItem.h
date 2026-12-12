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

#ifndef DE_DECanvasToolbarItem_h
#define DE_DECanvasToolbarItem_h

#import <Cocoa/Cocoa.h>

@class NSImage;

/**
 Defines the base information needed to show a toolbar item in canvas
 */
@protocol DECanvasToolbarItem <NSObject>

@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, copy) NSString *shortcut;
@property (nonatomic, readonly, copy) NSString *tooltip;
@property (nonatomic, readonly, assign) SEL action;
@property (nonatomic, readonly, copy) NSImage *icon;
@property (nonatomic, readonly, copy) NSImage *selectedIcon;
@property (nonatomic, readonly, copy) NSImage *touchBarIcon;
@property (nonatomic, readonly, copy) NSImage *sideToolbarIcon;

@end

#endif // DE_DECanvasToolbarItem_h
