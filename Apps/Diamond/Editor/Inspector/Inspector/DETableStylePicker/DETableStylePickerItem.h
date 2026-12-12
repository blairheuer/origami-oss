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

typedef void (^ItemConfigurationBlock)(NSCollectionViewItem *);
typedef CGFloat (^ItemSizingBlock)(CGFloat width);

/*
 This is an item shown in a DETableStylePickerController. Configure it with a class of subclass of NSCollectionViewItem.
 The collectionView will take care of instantiating or recycling the item. Either way it will be given back in the
 itemConfigurationBlock to be filled in with real properties.
 */
@interface DETableStylePickerItem : NSObject

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, readonly) NSString *identifier;
/*
 This class should be a subclass of NSCollectionViewItem. It also must be self-sizing in the vertical direction, which is
 tricky because there are bugs in AppKit and the method must be implemented on the ViewController's View. See
 DETableStylePickerTitleSubtitleRowItem for an example
 */
@property (nonatomic, readonly) Class collectionItemClass;
@property (nonatomic, readonly) ItemConfigurationBlock itemConfigurationBlock;
@property (nonatomic, readonly) ItemSizingBlock itemSizingBlock;
@property (nonatomic, assign) CGFloat
  cachedHeight; // If set, itemSizingBlock will not be called. Set automatically after one call to itemSizingBlock. Unset value is -1
// Determines whether the row shows up as an initially selected item. As the user changes the selection with arrow keys this may get out of date
@property (nonatomic, assign) BOOL initiallySelected;

- (instancetype)initWithIdentifier:(NSString *)identifier
               collectionItemClass:(Class)collectionItemClass
            itemConfigurationBlock:(ItemConfigurationBlock)itemConfigurationBlock
                   itemSizingBlock:(ItemSizingBlock)itemSizingBlock
                 initiallySelected:(BOOL)initiallySelected NS_DESIGNATED_INITIALIZER;

@end
