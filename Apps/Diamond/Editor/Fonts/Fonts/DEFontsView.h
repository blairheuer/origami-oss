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

#import <DYDesktop/DYContainerView.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@protocol DEFontsViewDelegate <NSObject>
- (void)fontsViewClickedScan;
- (void)fontsViewClickedImport;
@end

/// The Fonts drawer surface: a fixed (non-scrolling) font-licensing warning header, a list of fonts,
/// and a footer with "Scan for Fonts" and "Import Font…" buttons.
@interface DEFontsView : DYContainerView
D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE

- (instancetype)initWithDelegate:(nullable id<DEFontsViewDelegate>)delegate tableView:(NSView *)tableView;

/// Shows/hides a progress spinner and disables the footer buttons while a scan runs.
- (void)setScanning:(BOOL)scanning;

@end

NS_ASSUME_NONNULL_END
