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

#import <Utils/DDefines.h>

@class DEModelController;

NS_ASSUME_NONNULL_BEGIN

/// Walks a prototype's composition and collects the font names actually used by it (the raw
/// PostScript names off Text layers' FontName ports and rich-text runs), so they can be classified
/// as embedded / installed / missing. System fonts are excluded.
@interface DEFontScanner : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithModelController:(DEModelController *)modelController NS_DESIGNATED_INITIALIZER;

/// Returns the set of used font names. Reads the live composition/model, so it must be called on the
/// main thread.
- (NSSet<NSString *> *)scanUsedFontNames;

@end

NS_ASSUME_NONNULL_END
