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

#import <Model/DEIdentifier.h>
#import <Model/DIdentifierMutableDictionary.h>
@class DEColorUsageStyleAndModel;
@class DEComposition;
@class DEEngineBridge;
@class DESharedStyledSystems;
@class DEStyledSystemInfo;
@class DETextStyleCategory;
@class DETextStyleConfigModel;
@class DETextStyleModel;
@class DEUndoManager;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

/**
 DEStyleLibrary keeps track of which style systems are used in the document (and therefore, cached in the document) and which style systems are available fom the
 library. Once a style system is used in a document it will be cached and stored with the document. This allows the user the freedom to stick with an old style if the
 original library updates but the user chooses not the upgrade.

 Getting a style system from this library ensures that first you get the cached document version before we search the library for a style system.
 */
D_FINAL_CLASS
@interface DEStyleLibrary : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithEngineBridge:(DEEngineBridge *)engineBridge
                         undoManager:(DEUndoManager *)undoManager NS_DESIGNATED_INITIALIZER;

// This method is only meant to be called when the document first loads. Otherwise, any change to this ivar should be reconciled with the engine.
- (void)setStylesCachedInDocumentAlreadyInEngine:(nullable NSDictionary<NSString *, DEStyledSystemInfo *> *)styles;
- (void)setSharedStyleSystems:(DESharedStyledSystems *)systems;

- (NSDictionary<NSString *, DEStyledSystemInfo *> *)stylesToUpgrade;
- (void)upgradeStyles:(NSDictionary<NSString *, DEStyledSystemInfo *> *)styles;

- (nullable DEStyledSystemInfo *)systemWithIdentifier:(NSString *)identifier;
- (NSArray<DEStyledSystemInfo *> *)textStyledSystemsforPlatform:(NSString *)platform;
- (NSArray<DETextStyleModel *> *)textStylesForDesignSystem:(nonnull NSString *)designSystemIdentifier
                                               forPlatform:(NSString *)platform;
- (NSArray<DETextStyleCategory *> *)textStyleCategoriesForDesignSystem:(nonnull NSString *)designSystemIdentifier
                                                           forPlatform:(NSString *)platform;
- (nullable NSArray<DEColorUsageStyleAndModel *> *)colorsForTextStyle:(nonnull NSString *)textStylesIdentifier
                                                      forDesignSystem:(nonnull NSString *)designSystemIdentifier
                                                          forPlatform:(NSString *)platform;
- (nullable DEColorUsageStyleAndModel *)defaultColorForTextStyle:(nonnull NSString *)textStyleIdentifier
                                                 forDesignSystem:(nonnull NSString *)designSystemIdentifier
                                                     forPlatform:(NSString *)platform;
- (nullable DETextStyleConfigModel *)defaultTextStyleForDesignSystem:(nonnull NSString *)designSystemIdentifier
                                                         forPlatform:(NSString *)platform;
- (nullable NSArray<DEColorUsageStyleAndModel *> *)commonColorsForTextStyles:(NSArray<NSString *> *)textStyles
                                                              inDesignSystem:(nonnull NSString *)designSystem
                                                                 forPlatform:(NSString *)platform;

/*
 This searches for which systems are used in the composition. It will make sure any that are used
 have been sent to the engine to be cached. Any cached ones that are no longer used will be removed
 from the engine.
 */
- (void)updateListOfUsedDesignSystemsWithComposition:(DEComposition *)composition
                                    staticPortValues:(DIdentifierDictionary<DEValue *> *)staticPortValues;

- (void)ensureDesignSystemIsCached:(NSString *)designSystem;

@end

NS_ASSUME_NONNULL_END
