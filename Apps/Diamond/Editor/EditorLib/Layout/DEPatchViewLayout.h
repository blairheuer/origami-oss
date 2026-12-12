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
#import <QuartzCore/QuartzCore.h>

#import <Model/DEIdentifier.h>
#import <Model/DEValueType.h>
#import <Utils/DDefines.h>

@class DEPatchLayoutInformation;
@class DEPatchInstance;
@class DEPortModel;
@class DEPortViewLayout;
@class DEWirelessReceiverOrigin;

NS_ASSUME_NONNULL_BEGIN

@protocol DEPatchViewLayoutDelegate;

/**
 * DEPatchViewLayout is the source of truth for positioning patches in the DENativeEditorView's
 * patch graph. Patch views will be instantiated with pre-measured DEPatchViewLayouts, which are
 * lighter and easier to use as references in other sources. Additionally, DEPatchViews don't need
 * to be laid out to know where a patch will exist on a graph. Therefore, DEPatchViewLayouts can
 * be used exclusively for offscreen checks, with DEPatchViews only being created when needed.
 */
@interface DEPatchViewLayout : NSObject

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, readonly, strong) DEPatchInstance *patch;
@property (nonatomic, readonly, assign) NSRect frame;
@property (nonatomic, readonly, assign) CGRect portContainerViewFrame;
@property (nonatomic, readonly, strong) NSArray<DEPortViewLayout *> *inputPortLayouts;
@property (nonatomic, readonly, strong) NSArray<DEPortViewLayout *> *outputPortLayouts;

/// Use title for setting string value. See titleAttributed for sizing.
@property (nonatomic, readonly, strong) NSString *title;
/// Use titleAttributed for sizing. See title for setting string value.
@property (nonatomic, readonly, strong) NSAttributedString *titleAttributed;
/// Use subtitle for setting string value. See subtitleAttributed for sizing.
@property (nullable, nonatomic, readonly, strong) NSString *subtitle;
/// Use subtitleAttributed for sizing. See subtitle for setting string value.
@property (nullable, nonatomic, readonly, strong) NSAttributedString *subtitleAttributed;
/// Use typeName for setting type name when present. Not used for sizing.
@property (nullable, nonatomic, readonly, strong) NSString *typeName;
/// Use debugText for setting string value. See debugTextAttributed for sizing.
@property (nullable, nonatomic, readonly, strong) NSString *debugText;
/// Use debugTextAttributed for sizing. See debugText for setting string value.
@property (nullable, nonatomic, readonly, strong) NSAttributedString *debugTextAttributed;

@property (nonatomic, readonly, weak) id<DEPatchViewLayoutDelegate> layoutDelegate;

/// The size (in graph coordinates) of the patch if it does not autosize (comment patches), CGSizeZero otherwise
@property (nonatomic, readonly, assign) CGSize size;
@property (nullable, nonatomic, readonly, strong) NSString *prototypeName;

- (instancetype)initWithPatch:(DEPatchInstance *)patch
                       origin:(NSPoint)origin
                         size:(CGSize)size
                        title:(nullable NSString *)title
                     subtitle:(nullable NSString *)subtitle
                     typeName:(nullable NSString *)typeName
                prototypeName:(nullable NSString *)prototypeName
               layoutDelegate:(nullable id<DEPatchViewLayoutDelegate>)delegate NS_DESIGNATED_INITIALIZER;

// Media Functions
- (CGRect)assetNameViewFrame;
- (CGRect)mediaBackgroundLayerFrame;
- (CGRect)mediaImagePreviewFrame;
- (CGRect)mediaTypeIconFrameWithSize:(CGSize)size;
- (CGRect)mediaAssetFileNameViewFrame;

// helper during the migration to reuse existing layouts without completely changing the path of soon-to-be-deprecated port view paths
- (nullable DEPortViewLayout *)portLayoutForModel:(DEPortModel *)model;

// convenience method for enumerating both input and output port layouts
- (void)enumeratePortLayouts:(void (^)(DEPortViewLayout *portLayout))block;
- (CGPoint)originForPortLayoutInParent:(DEPortViewLayout *)layout;

// Ideally we can change this to not have to create a new object giving similar layout information.
- (DEPatchLayoutInformation *)patchLayoutInformation;

- (CGPoint)positionInGraph;

/// Amount to remove from available space for extra width for this patch.
- (CGFloat)availableExtraWidthAdjustment;

/// Creates a new layout with an updated prototype name. If the new prototype name is the same it returns self.
- (instancetype)layoutWithPrototypeName:(nullable NSString *)prototypeName;

/// Creates a new layout with an updated origin. If it results in the same origin this method returns self.
- (instancetype)layoutWithOrigin:(NSPoint)origin;

/// Creates a new layout with an updated title. If it results in the same title this method returns self.
- (instancetype)layoutWithTitle:(NSString *)title;

/// Creates a new layout with an updated subtitle. If it results in the same subtitle this method returns self.
- (instancetype)layoutWithSubtitle:(NSString *)subtitle;

/// Creates a new layout with an updated type name. If it results in the same type name this method returns self.
- (instancetype)layoutWithTypeName:(nullable NSString *)typeName;

@end

@interface DEPatchViewLayout (MutationsForSubclasses)
- (void)setFrame:(NSRect)frame;
- (void)setPortContainerViewFrame:(CGRect)portContainerViewFrame;
@end

@protocol DEPatchViewLayoutDelegate

- (NSArray<NSString *> *)componentPrototypesInDependencyOrder;
- (NSArray<DEWirelessReceiverOrigin *> *)globalBroadcasterPatches;
- (NSArray<DEWirelessReceiverOrigin *> *)localBroadcasterPatches;
- (nullable DEWirelessReceiverOrigin *)receiverOriginForReceiverPatch:(DEIdentifier)identifier;
- (nullable NSString *)layerNameForPatch:(DEPatchInstance *)patch;

@end

NS_ASSUME_NONNULL_END
