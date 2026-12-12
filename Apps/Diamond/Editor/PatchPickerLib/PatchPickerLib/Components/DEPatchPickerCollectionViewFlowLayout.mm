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

#import <EditorLib/DEPatchPickerCollectionViewCategory.h>
#import <EditorLib/DEPatchPickerCollectionViewFlowLayout.h>
#import <EditorLib/DEPatchPickerCollectionViewFooter.h>
#import <EditorLib/DEPatchPickerCollectionViewHeader.h>

#import "DEPatchPickerCollectionView.h"

@implementation DEPatchPickerCollectionViewFlowLayout

- (NSArray<NSCollectionViewLayoutAttributes *> *)layoutAttributesForElementsInRect:(NSRect)rect
{
  NSMutableArray<NSCollectionViewLayoutAttributes *> *newLayoutAttributes = [NSMutableArray array];
  for (NSCollectionViewLayoutAttributes *attributes in [super layoutAttributesForElementsInRect:rect]) {
    NSCollectionViewLayoutAttributes *copiedAttributes = [attributes copy];
    if ([self.categoryDelegate isIndexPathFirstInCategory:attributes.indexPath]) {
      [newLayoutAttributes
        addObject:[self layoutAttributesForSupplementaryViewOfKind:DEPatchPickerCollectionElementKindCategory
                                                       atIndexPath:attributes.indexPath]];
    }
    if ([self _isIndexPathLastItemInSection:attributes.indexPath]) {
      [newLayoutAttributes
        addObject:[self layoutAttributesForSupplementaryViewOfKind:DEPatchPickerCollectionElementKindFooter
                                                       atIndexPath:attributes.indexPath]];
    }
    if ([attributes.representedElementKind isEqual:NSCollectionElementKindSectionHeader]) {
      copiedAttributes.zIndex = kDEPatchPickerCollectionViewHeaderZIndex;
    }
    [newLayoutAttributes addObject:copiedAttributes];
  }
  return newLayoutAttributes;
}

- (NSCollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(NSIndexPath *)indexPath
{
  return [[super layoutAttributesForItemAtIndexPath:indexPath] copy];
}

- (NSCollectionViewLayoutAttributes *)layoutAttributesForSupplementaryViewOfKind:(NSString *)kind
                                                                     atIndexPath:(NSIndexPath *)indexPath
{
  NSCollectionViewLayoutAttributes *attributes = [[super layoutAttributesForSupplementaryViewOfKind:kind
                                                                                        atIndexPath:indexPath] copy];
  if (!attributes) {
    attributes = [[NSCollectionViewLayoutAttributes layoutAttributesForSupplementaryViewOfKind:kind
                                                                                 withIndexPath:indexPath] copy];
  }
  if ([kind isEqual:DEPatchPickerCollectionElementKindFooter] && [self _isIndexPathLastItemInSection:indexPath]) {
    NSCollectionViewLayoutAttributes *itemAttributes = [[self layoutAttributesForItemAtIndexPath:indexPath] copy];
    CGRect frame = itemAttributes.frame;
    frame.origin.y += frame.size.height - kDEPatchPickerCollectionViewFooterHeight;
    frame.size.height = kDEPatchPickerCollectionViewFooterHeight;
    attributes.frame = frame;
  } else if ([kind isEqual:DEPatchPickerCollectionElementKindCategory] &&
             [self.categoryDelegate isIndexPathFirstInCategory:indexPath]) {
    NSCollectionViewLayoutAttributes *itemAttributes = [[self layoutAttributesForItemAtIndexPath:indexPath] copy];
    CGRect frame = itemAttributes.frame;
    frame.size.height = kDEPatchPickerCollectionViewCategoryHeight;
    attributes.frame = frame;
    attributes.zIndex = kDEPatchPickerCollectionViewCategoryZIndex;
  } else if ([kind isEqual:NSCollectionElementKindSectionHeader]) {
    attributes.zIndex = kDEPatchPickerCollectionViewHeaderZIndex;
  }
  return attributes;
}

- (BOOL)_isIndexPathLastItemInSection:(NSIndexPath *)indexPath
{
  return indexPath.section < self.collectionView.numberOfSections - 1 &&
    [self.collectionView numberOfItemsInSection:indexPath.section] == indexPath.item + 1;
}

@end
