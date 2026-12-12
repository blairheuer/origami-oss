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
#import <DYDesktop/DYContainerView.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

@class DEModelController;
@class DEPortModel;
@class DEResourceManager;
@class DETypeInfo;
@class DEValue;
@class DEValueFormatter;

typedef CGFloat (^ItemSizingBlock)(CGFloat width);

/*
 This is an item shown in a DEValueInspectorController. Configure it with a class of subclass of NSCollectionViewItem.
 The collectionView will take care of instantiating or recycling the item. Either way it will be given back in the
 itemConfigurationBlock to be filled in with real properties.
 */
@interface DEValueInspectorRowItem : NSCollectionViewItem

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_NIB_NAME_UNAVAILABLE

- (instancetype)initWithValue:(DEValue *)value
                    loopIndex:(NSUInteger)loopIndex
                    loopCount:(NSUInteger)loopCount
                     typeInfo:(DETypeInfo *)typeInfo
           currentContainerID:(DEIdentifier)currentContainerID
              modelController:(DEModelController *)modelController
              resourceManager:(DEResourceManager *)resourceManager
               valueFormatter:(DEValueFormatter *)valueFormatter
                    portModel:(DEPortModel *)portModel
              patchIdentifier:(DEIdentifier)patchIdentifier
                isLoopedValue:(BOOL)isLoopedValue
                      isInput:(BOOL)isInput
                  rowItemSize:(CGSize)rowItemSize NS_DESIGNATED_INITIALIZER;

- (void)setHovered:(BOOL)hovered;
- (CGFloat)layoutAndReturnPreferredHeightForWidth:(CGFloat)width;
- (void)enableVideoPreviewInteraction;
/// Updates the displayed value in place without recreating the row's value view.
- (void)updateValue:(DEValue *)value;

@end

@interface DEValueInspectorRowItemView : DYContainerView

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE
D_INIT_WITH_FRAME_UNAVAILABLE

@property (nonatomic, assign) BOOL hovered;

- (instancetype)initWithValue:(DEValue *)value
                    loopIndex:(NSUInteger)loopIndex
                    loopCount:(NSUInteger)loopCount
                     typeInfo:(DETypeInfo *)typeInfo
           currentContainerID:(DEIdentifier)currentContainerID
              modelController:(DEModelController *)modelController
              resourceManager:(DEResourceManager *)resourceManager
               valueFormatter:(DEValueFormatter *)valueFormatter
                    portModel:(DEPortModel *)portModel
              patchIdentifier:(DEIdentifier)patchIdentifier
                isLoopedValue:(BOOL)isLoopedValue
                      isInput:(BOOL)isInput
                  rowItemSize:(CGSize)rowItemSize NS_DESIGNATED_INITIALIZER;

- (void)updateHighlightBackground;
- (void)enableVideoPreviewInteraction;
/// Updates the displayed value in place without recreating the value view.
- (void)updateValue:(DEValue *)value;

@end
