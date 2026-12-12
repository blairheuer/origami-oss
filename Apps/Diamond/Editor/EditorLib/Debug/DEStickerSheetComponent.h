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

NS_ASSUME_NONNULL_BEGIN

/**
 Provides model classes to show our UI components in an interactive sticker sheet format.
 Over time, we may have multiple UI versions in the app. By categorizing controls, even somewhat
 arbitrarily, it allows us to move towards a stable UI library for all contexts (patches, inspector) that works
 with our latest DYLayout system and it allows us to introduce new versions of the UI library in chunks,
 and the sticker sheet can help validate correctness and give us a place to build UI before updating surfaces.
 */

@class DEControl;
@class NSColor;
@class NSView;

typedef void (^DEControlEventCallback)(__kindof DEControl *control);

/**
 Classifies what this UI component was made for. Ideally, all our components should be generic
 but we have some that were special for the inspector and special for the patch editor and it's
 good to capture this and show it as part of the sticker sheet
 */
typedef NS_ENUM(NSUInteger, DEStickerSheetComponentUsage) {
  DEStickerSheetComponentUsageGeneric,
  DEStickerSheetComponentUsagePatch,
  DEStickerSheetComponentUsageInspector,
};

#pragma mark - DEStickerSheetComponent

/**
 Block to instantiate the component when asked to render in the sticker sheet
 */
@class DEStickerSheetComponent;
typedef __kindof NSView * (^DEStickerSheetMakeComponent)(__kindof DEStickerSheetComponent *componentModel);

/**
 Simple model to hold information about a specific UI element/component
 */
@interface DEStickerSheetComponent : NSObject <NSCopying>
@property (nonatomic, readonly, strong) NSString *name;
@property (nonatomic, readonly, assign) DEStickerSheetComponentUsage usage;
@property (nonatomic, readonly, copy) DEStickerSheetMakeComponent makeComponent;
// Optional field to give a control a custom size if it doesn't support an intrinsic size
@property (nonatomic, readonly, assign) CGSize customPreviewSize;

/**
 Initializes a new component model with the given view class
 */
+ (instancetype)componentWithName:(NSString *)name
                            usage:(DEStickerSheetComponentUsage)usage
                   componentClass:(Class)componentClass;

/**
 Initializes a new component model with a block that is called to instantiate the view instance
 */
+ (instancetype)componentWithName:(NSString *)name
                            usage:(DEStickerSheetComponentUsage)usage
                    creationBlock:(DEStickerSheetMakeComponent)creationBlock;

- (instancetype)withCustomPreviewSize:(CGSize)customPreviewSize;
@end

#pragma mark - DEStickerSheetControlComponent

/**
 This is a more advanced version that allows you to hook into the control events of the previewed element (DEControl subclass)
 and keep state during the sticker sheet preview
 */
@interface DEStickerSheetControlComponent : DEStickerSheetComponent <NSCopying>
/**
 If any of the callback blocks are non-nil, then the control will automatically register for those events
 and forward them to the callback block
 */
+ (instancetype)componentWithName:(NSString *)name
                            usage:(DEStickerSheetComponentUsage)usage
                   componentClass:(Class)componentClass
                        mouseDown:(nullable DEControlEventCallback)mouseDown
                    mouseUpInside:(nullable DEControlEventCallback)mouseUpInside
                   mouseUpOutside:(nullable DEControlEventCallback)mouseUpOutside
                          keyDown:(nullable DEControlEventCallback)keyDown
                            keyUp:(nullable DEControlEventCallback)keyUp
                     valueChanged:(nullable DEControlEventCallback)valueChanged;
@end

#pragma mark - DEStickerSheetColorComponent

@interface DEStickerSheetColorComponent : DEStickerSheetComponent <NSCopying>
+ (instancetype)componentRepresentingColor:(NSColor *)color named:(NSString *)name;
@end

NS_ASSUME_NONNULL_END
