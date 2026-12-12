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

#import <Foundation/Foundation.h>

#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

@protocol DEBottomHUDSurfaceAPI;

/**
 View controllers wanting to present as a tab in the bottom HUD need to conform to this protocol
 */
@protocol DEBottomHUDSurface <NSObject>

@property (nonnull, nonatomic, readonly, strong) NSString *title;
@property (nonnull, nonatomic, readonly, strong) NSImage *tabIcon;
@property (nonatomic, readonly) NSUInteger assetsTotalSize;

/// This can be held weakly to communicate with the HUD itself
- (void)setHUDAPI:(id<DEBottomHUDSurfaceAPI>)HUDAPI;

@end

@protocol DEBottomHUDSurfaceAPI <NSObject>
- (void)addTitlebarButtonWithIdentifier:(NSString *)identifier button:(NSButton *)button;
- (void)removeTitlebarButtonWithIdentifier:(NSString *)identifier;
- (BOOL)buttonExistsWithIdentifier:(NSString *)identifier;
/// updateBlock will always be called, but existing can be nil
- (void)updateButtonWithIdentifier:(NSString *)identifier
                       updateBlock:(void (^)(NSButton *_Nullable existing))updateBlock;
@end

NS_ASSUME_NONNULL_END
