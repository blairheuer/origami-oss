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

#import "DELayerHierarchyEdit.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

typedef NS_ENUM(NSUInteger, DELayerHierarchyEditSubtype) {
  DELayerHierarchyEditSubtypeInsert,
  DELayerHierarchyEditSubtypeUpdate,
  DELayerHierarchyEditSubtypeDelete,
  DELayerHierarchyEditSubtypeMove,
};

NS_ASSUME_NONNULL_BEGIN

@interface DELayerHierarchyEdit ()

- (instancetype)initWithSubtype:(DELayerHierarchyEditSubtype)subtype;

@end

@implementation DELayerHierarchyEdit {
  DELayerHierarchyEditSubtype _subtype;
  DELayer *_insert_node;
  DEIdentifier _insert_intoParent;
  NSUInteger _insert_atIndex;
  BOOL _insert_intoMaskedLayers;
  DEIdentifier _update_node;
  DEIdentifier _update_inParent;
  NSUInteger _update_atIndex;
  BOOL _update_inMaskedLayers;
  DEIdentifier _delete_node;
  DEIdentifier _delete_fromParent;
  NSUInteger _delete_fromIndex;
  BOOL _delete_fromMaskedLayers;
  DEIdentifier _move_node;
  DEIdentifier _move_fromParent;
  NSUInteger _move_fromIndex;
  BOOL _move_fromMaskedLayers;
  DEIdentifier _move_toParent;
  NSUInteger _move_toIndex;
  BOOL _move_toMaskedLayers;
}

+ (instancetype)deleteWithNode:(DEIdentifier)node
                    fromParent:(DEIdentifier)fromParent
                     fromIndex:(NSUInteger)fromIndex
              fromMaskedLayers:(BOOL)fromMaskedLayers
{
  DELayerHierarchyEdit *object = [[self alloc] initWithSubtype:DELayerHierarchyEditSubtypeDelete];
  object->_delete_node = node;
  object->_delete_fromParent = fromParent;
  object->_delete_fromIndex = fromIndex;
  object->_delete_fromMaskedLayers = fromMaskedLayers;
  return object;
}

+ (instancetype)insertWithNode:(DELayer *)node
                    intoParent:(DEIdentifier)intoParent
                       atIndex:(NSUInteger)atIndex
              intoMaskedLayers:(BOOL)intoMaskedLayers
{
  DEReportMustFixIfNil(node, @"Expected `node` to be non-nil");
  DELayerHierarchyEdit *object = [[self alloc] initWithSubtype:DELayerHierarchyEditSubtypeInsert];
  object->_insert_node = node;
  object->_insert_intoParent = intoParent;
  object->_insert_atIndex = atIndex;
  object->_insert_intoMaskedLayers = intoMaskedLayers;
  return object;
}

+ (instancetype)moveWithNode:(DEIdentifier)node
                  fromParent:(DEIdentifier)fromParent
                   fromIndex:(NSUInteger)fromIndex
            fromMaskedLayers:(BOOL)fromMaskedLayers
                    toParent:(DEIdentifier)toParent
                     toIndex:(NSUInteger)toIndex
              toMaskedLayers:(BOOL)toMaskedLayers
{
  DELayerHierarchyEdit *object = [[self alloc] initWithSubtype:DELayerHierarchyEditSubtypeMove];
  object->_move_node = node;
  object->_move_fromParent = fromParent;
  object->_move_fromIndex = fromIndex;
  object->_move_fromMaskedLayers = fromMaskedLayers;
  object->_move_toParent = toParent;
  object->_move_toIndex = toIndex;
  object->_move_toMaskedLayers = toMaskedLayers;
  return object;
}

+ (instancetype)updateWithNode:(DEIdentifier)node
                      inParent:(DEIdentifier)inParent
                       atIndex:(NSUInteger)atIndex
                inMaskedLayers:(BOOL)inMaskedLayers
{
  DELayerHierarchyEdit *object = [[self alloc] initWithSubtype:DELayerHierarchyEditSubtypeUpdate];
  object->_update_node = node;
  object->_update_inParent = inParent;
  object->_update_atIndex = atIndex;
  object->_update_inMaskedLayers = inMaskedLayers;
  return object;
}

- (instancetype)initWithSubtype:(DELayerHierarchyEditSubtype)subtype
{
  self = [super init];
  if (self) {
    _subtype = subtype;
  }
  return self;
}

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DELayerHierarchyEdit class]]) {
    return NO;
  }
  DELayerHierarchyEdit *other = object;
  if (_subtype != other->_subtype) {
    return NO;
  }
  switch (_subtype) {
    case DELayerHierarchyEditSubtypeInsert:
      return DEModelObjectsEqual(_insert_node, other->_insert_node) &&
        _insert_intoParent == other->_insert_intoParent && _insert_atIndex == other->_insert_atIndex &&
        _insert_intoMaskedLayers == other->_insert_intoMaskedLayers;
    case DELayerHierarchyEditSubtypeUpdate:
      return _update_node == other->_update_node && _update_inParent == other->_update_inParent &&
        _update_atIndex == other->_update_atIndex && _update_inMaskedLayers == other->_update_inMaskedLayers;
    case DELayerHierarchyEditSubtypeDelete:
      return _delete_node == other->_delete_node && _delete_fromParent == other->_delete_fromParent &&
        _delete_fromIndex == other->_delete_fromIndex && _delete_fromMaskedLayers == other->_delete_fromMaskedLayers;
    case DELayerHierarchyEditSubtypeMove:
      return _move_node == other->_move_node && _move_fromParent == other->_move_fromParent &&
        _move_fromIndex == other->_move_fromIndex && _move_fromMaskedLayers == other->_move_fromMaskedLayers &&
        _move_toParent == other->_move_toParent && _move_toIndex == other->_move_toIndex &&
        _move_toMaskedLayers == other->_move_toMaskedLayers;
    default:
      DEReportMustFix(@"Unknown DELayerHierarchyEdit subtype: %tu", static_cast<NSUInteger>(_subtype));
      return NO;
  }
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, static_cast<NSUInteger>(_subtype));
  switch (_subtype) {
    case DELayerHierarchyEditSubtypeInsert:
      hash = DEModelHashCombine(hash, _insert_node.hash);
      hash = DEModelHashCombine(hash, DEModelHashUInt64(_insert_intoParent));
      hash = DEModelHashCombine(hash, _insert_atIndex);
      return DEModelHashCombine(hash, static_cast<NSUInteger>(_insert_intoMaskedLayers));
    case DELayerHierarchyEditSubtypeUpdate:
      hash = DEModelHashCombine(hash, DEModelHashUInt64(_update_node));
      hash = DEModelHashCombine(hash, DEModelHashUInt64(_update_inParent));
      hash = DEModelHashCombine(hash, _update_atIndex);
      return DEModelHashCombine(hash, static_cast<NSUInteger>(_update_inMaskedLayers));
    case DELayerHierarchyEditSubtypeDelete:
      hash = DEModelHashCombine(hash, DEModelHashUInt64(_delete_node));
      hash = DEModelHashCombine(hash, DEModelHashUInt64(_delete_fromParent));
      hash = DEModelHashCombine(hash, _delete_fromIndex);
      return DEModelHashCombine(hash, static_cast<NSUInteger>(_delete_fromMaskedLayers));
    case DELayerHierarchyEditSubtypeMove:
      hash = DEModelHashCombine(hash, DEModelHashUInt64(_move_node));
      hash = DEModelHashCombine(hash, DEModelHashUInt64(_move_fromParent));
      hash = DEModelHashCombine(hash, _move_fromIndex);
      hash = DEModelHashCombine(hash, static_cast<NSUInteger>(_move_fromMaskedLayers));
      hash = DEModelHashCombine(hash, DEModelHashUInt64(_move_toParent));
      hash = DEModelHashCombine(hash, _move_toIndex);
      return DEModelHashCombine(hash, static_cast<NSUInteger>(_move_toMaskedLayers));
    default:
      DEReportMustFix(@"Unknown DELayerHierarchyEdit subtype: %tu", static_cast<NSUInteger>(_subtype));
      return hash;
  }
}

- (NSString *)description
{
  switch (_subtype) {
    case DELayerHierarchyEditSubtypeInsert:
      return [NSString
        stringWithFormat:
          @"%@ - insert \n\t node: %@; \n\t intoParent: %llu; \n\t atIndex: %tu; \n\t intoMaskedLayers: %@; \n",
          [super description],
          _insert_node,
          static_cast<unsigned long long>(_insert_intoParent),
          _insert_atIndex,
          _insert_intoMaskedLayers ? @"YES" : @"NO"];
    case DELayerHierarchyEditSubtypeUpdate:
      return
        [NSString stringWithFormat:
                    @"%@ - update \n\t node: %llu; \n\t inParent: %llu; \n\t atIndex: %tu; \n\t inMaskedLayers: %@; \n",
                    [super description],
                    static_cast<unsigned long long>(_update_node),
                    static_cast<unsigned long long>(_update_inParent),
                    _update_atIndex,
                    _update_inMaskedLayers ? @"YES" : @"NO"];
    case DELayerHierarchyEditSubtypeDelete:
      return [NSString
        stringWithFormat:
          @"%@ - delete \n\t node: %llu; \n\t fromParent: %llu; \n\t fromIndex: %tu; \n\t fromMaskedLayers: %@; \n",
          [super description],
          static_cast<unsigned long long>(_delete_node),
          static_cast<unsigned long long>(_delete_fromParent),
          _delete_fromIndex,
          _delete_fromMaskedLayers ? @"YES" : @"NO"];
    case DELayerHierarchyEditSubtypeMove:
      return [NSString
        stringWithFormat:
          @"%@ - move \n\t node: %llu; \n\t fromParent: %llu; \n\t fromIndex: %tu; \n\t fromMaskedLayers: %@; \n\t toParent: %llu; \n\t toIndex: %tu; \n\t toMaskedLayers: %@; \n",
          [super description],
          static_cast<unsigned long long>(_move_node),
          static_cast<unsigned long long>(_move_fromParent),
          _move_fromIndex,
          _move_fromMaskedLayers ? @"YES" : @"NO",
          static_cast<unsigned long long>(_move_toParent),
          _move_toIndex,
          _move_toMaskedLayers ? @"YES" : @"NO"];
    default:
      DEReportMustFix(@"Unknown DELayerHierarchyEdit subtype: %tu", static_cast<NSUInteger>(_subtype));
      return [super description];
  }
}

- (void)matchInsert:(nullable NS_NOESCAPE DELayerHierarchyEditInsertMatchHandler)insertMatchHandler
             update:(nullable NS_NOESCAPE DELayerHierarchyEditUpdateMatchHandler)updateMatchHandler
             delete:(nullable NS_NOESCAPE DELayerHierarchyEditDeleteMatchHandler)deleteMatchHandler
               move:(nullable NS_NOESCAPE DELayerHierarchyEditMoveMatchHandler)moveMatchHandler
{
  switch (_subtype) {
    case DELayerHierarchyEditSubtypeInsert:
      if (insertMatchHandler) {
        insertMatchHandler(_insert_node, _insert_intoParent, _insert_atIndex, _insert_intoMaskedLayers);
      }
      return;
    case DELayerHierarchyEditSubtypeUpdate:
      if (updateMatchHandler) {
        updateMatchHandler(_update_node, _update_inParent, _update_atIndex, _update_inMaskedLayers);
      }
      return;
    case DELayerHierarchyEditSubtypeDelete:
      if (deleteMatchHandler) {
        deleteMatchHandler(_delete_node, _delete_fromParent, _delete_fromIndex, _delete_fromMaskedLayers);
      }
      return;
    case DELayerHierarchyEditSubtypeMove:
      if (moveMatchHandler) {
        moveMatchHandler(_move_node,
                         _move_fromParent,
                         _move_fromIndex,
                         _move_fromMaskedLayers,
                         _move_toParent,
                         _move_toIndex,
                         _move_toMaskedLayers);
      }
      return;
    default:
      DEReportMustFix(@"Unknown DELayerHierarchyEdit subtype: %tu", static_cast<NSUInteger>(_subtype));
      return;
  }
}

@end

NS_ASSUME_NONNULL_END
