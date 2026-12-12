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

#import <optional>

#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

#pragma mark -  Direction
typedef NS_ENUM(NSUInteger, DEContainerDirection) {
  DEContainerDirectionVertical,
  DEContainerDirectionHorizontal,
  DEContainerDirectionGrid,
};

BOOL DEContainerDirectionIsVertical(DEContainerDirection direction);

BOOL DEContainerDirectionIsHorizontal(DEContainerDirection direction);

BOOL DEContainerDirectionIsGrid(DEContainerDirection direction);

NSString *NSStringFromDEContainerDirection(DEContainerDirection direction);

#pragma mark -  Alignment

typedef NS_ENUM(NSUInteger, DEContainerAlignment) {
  DEContainerAlignmentTopLeft,
  DEContainerAlignmentTop,
  DEContainerAlignmentTopRight,
  DEContainerAlignmentRight,
  DEContainerAlignmentBottomRight,
  DEContainerAlignmentBottom,
  DEContainerAlignmentBottomLeft,
  DEContainerAlignmentLeft,
  DEContainerAlignmentCenter,
};

NSOrderedSet<NSNumber *> *DEContainerAlignmentSet();

NSString *NSStringFromDEContainerAlignment(DEContainerAlignment alignment);

#pragma mark -  Spacing

typedef NS_ENUM(NSUInteger, DESpacingType) {
  DESpacingTypeFixed = 1,
  DESpacingTypeBetween,
  DESpacingTypeAround,
};

struct DESpacing {
  CGFloat value = 0.0;
  DESpacingType type = DESpacingTypeFixed;
};

extern const DESpacing DESpacingZero;

extern const DESpacing DESpacingAround;

extern const DESpacing DESpacingBetween;

DESpacing DESpacingMake(CGFloat value);

BOOL DESpacingEqualToSpacing(DESpacing s1, DESpacing s2);

NSString *NSStringFromSpacing(DESpacing s);

#pragma mark -  Margins

struct DEMargins {
  CGFloat top = 0.0;
  CGFloat right = 0.0;
  CGFloat bottom = 0.0;
  CGFloat left = 0.0;
};

extern const DEMargins DEMarginsZero;

BOOL DEMarginsEqualToMargins(DEMargins m1, DEMargins m2);

NSString *NSStringFromMargins(DEMargins margins);

DEMargins DEMarginsMake(CGFloat top, CGFloat right, CGFloat bottom, CGFloat left);

#pragma mark -  Padding

struct DEPaddings {
  CGFloat top = 0.0;
  CGFloat right = 0.0;
  CGFloat bottom = 0.0;
  CGFloat left = 0.0;
};

extern const DEPaddings DEPaddingsZero;

BOOL DEPaddingsEqualToPaddings(DEPaddings p1, DEPaddings p2);

NSString *NSStringFromPaddings(DEPaddings paddings);

DEPaddings DEPaddingsMake(CGFloat top, CGFloat right, CGFloat bottom, CGFloat left);

#pragma mark -  Position

typedef NS_ENUM(NSUInteger, DEPositionType) {
  DEPositionTypeRelative = 1,
  DEPositionTypeAbsolute,
};

struct DEPosition {
  DEPositionType type = DEPositionTypeRelative;
  CGFloat x = 0.0;
  CGFloat y = 0.0;
};

DEPosition DEPositionMake(CGFloat x, CGFloat y);

extern const DEPosition DEPositionRelative;

extern const DEPosition DEPositionZero;

BOOL DEPositionEqualToPosition(DEPosition p1, DEPosition p2);

NSString *NSStringFromPosition(DEPosition p);

#pragma mark -  Size

typedef NS_ENUM(NSUInteger, DESizeDimensionType) {
  DESizeDimensionTypeFixed = 1,
  DESizeDimensionTypeAuto,
  DESizeDimensionTypeGrow,
  DESizeDimensionTypePercentage,
};

struct DESizeDimension {
  CGFloat value = 0.0;
  DESizeDimensionType type = DESizeDimensionTypeFixed;
};

struct DESize {
  DESizeDimension width, height;
};

inline DESizeDimension DESizeDimensionMake(DESizeDimensionType type)
{
  return {.value = 0.0f, .type = type};
}

inline DESizeDimension DESizeDimensionMake(CGFloat size)
{
  return {.value = size, .type = DESizeDimensionTypeFixed};
}

inline DESizeDimension DESizeDimensionMake(int size)
{
  return {.value = static_cast<CGFloat>(size), .type = DESizeDimensionTypeFixed};
}

/// Makes a DESize. The arguments can be either a CGFloat, DESizeDimensionTypeAuto or DESizeDimensionTypeGrow
#define DESizeMake(w, h) {.width = DESizeDimensionMake(w), .height = DESizeDimensionMake(h)}

BOOL DESizeEqualToSize(DESize p1, DESize p2);

// Return true if either height or width size is based on parent size
BOOL DESizeIsBasedOnParent(DESize size);

NSString *NSStringFromSizeDimension(DESizeDimension dimension);

NSString *NSStringFromDESize(DESize size);

#pragma mark -  Property

@class DEVisualLayoutContainer;

/// Represents a layer in canvas
@interface DEVisualLayoutLayer : NSObject
@property (nonatomic, readonly, assign) NSUInteger identifier;
@property (nonatomic, readonly, assign) DEPosition origin;
@property (nonatomic, readonly, assign) CGPoint anchor;
@property (nonatomic, readonly, assign) DESize size;
@property (nonatomic, readonly, assign) std::optional<DESize> naturalSize;
@property (nonatomic, readonly, assign) DEMargins margins;

D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithIdentifier:(NSUInteger)identifier
                            origin:(DEPosition)origin
                            anchor:(CGPoint)anchor
                              size:(DESize)size
                       naturalSize:(std::optional<DESize>)naturalSize
                           margins:(DEMargins)margins NS_DESIGNATED_INITIALIZER;

- (nullable DEVisualLayoutContainer *)asContainer;

- (instancetype)withSize:(DESize)size;

@end

/**
 A container is a layer that can contain other layers
 Its children are laid out following the specified layout
 rules like direction, alignment and spacing.
 */
@interface DEVisualLayoutContainer : DEVisualLayoutLayer
@property (nonatomic, readonly, getter=hasLayoutEnabled, assign) BOOL layoutEnabled;
@property (nonatomic, readonly, assign) DEPaddings paddings;
@property (nonatomic, readonly, assign) DEContainerDirection direction;
@property (nonatomic, readonly, assign) DEContainerAlignment alignment;
@property (nonatomic, readonly, assign) DESpacing horizontalSpacing;
@property (nonatomic, readonly, assign) DESpacing verticalSpacing;
@property (nonatomic, readonly, copy) NSArray<DEVisualLayoutLayer __kindof *> *children;

D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithIdentifier:(NSUInteger)identifier
                            origin:(DEPosition)origin
                            anchor:(CGPoint)anchor
                              size:(DESize)size
                           margins:(DEMargins)margins
                     layoutEnabled:(BOOL)layoutEnabled
                          paddings:(DEPaddings)paddings
                         direction:(DEContainerDirection)direction
                         alignment:(DEContainerAlignment)alignment
                 horizontalSpacing:(DESpacing)horizontalSpacing
                   verticalSpacing:(DESpacing)verticalSpacing
                          children:(NSArray<DEVisualLayoutLayer *> *)children NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithIdentifier:(NSUInteger)identifier
                            origin:(DEPosition)origin
                            anchor:(CGPoint)anchor
                              size:(DESize)size
                       naturalSize:(std::optional<DESize>)naturalSize
                           margins:(DEMargins)margins NS_UNAVAILABLE;

@end

@interface DEVisualLayoutLayer (Traversal)
/**
 Calls the block for every layer in this hierarchy, all the way down to the leaf layers

 @param block the bloc
 */
- (void)forEach:
  (void (^)(DEVisualLayoutLayer __kindof *layer, DEVisualLayoutContainer *_Nullable parent, BOOL *stop))block;
@end

@interface DEVisualLayoutContainer (Mutation)

/**
 In the hierarchy represented by the receiver, it replaces one of its descendant layers by whatever is returned by the block

 It returns the received if the id is not found in this hierarchy

 @param identifier the identifier of the layer to replace
 @param block the block which takes the original layer to be replaced and should return the new layer
 */
- (DEVisualLayoutContainer *)replaceLayerWithId:(NSUInteger)identifier
                                          block:
                                            (DEVisualLayoutLayer __kindof * (^)(DEVisualLayoutLayer __kindof *))block;

/**
 Returns a new object with the same properties as the sender but with and updated layout property.

 @param layoutEnabled whether layout is enabled or disabled.
 */
- (DEVisualLayoutContainer *)containerByChangingLayoutEnabled:(BOOL)layoutEnabled;

@end

@interface DEVisualLayoutLayer (Finding)
- (nullable DEVisualLayoutLayer __kindof *)findLayerWithID:(NSUInteger)identifier;
@end

@interface DEVisualLayoutContainer (Finding)
/// Find the parent of the layer in the receiver
- (nullable DEVisualLayoutContainer *)parentOfLayer:(DEVisualLayoutLayer *)layer;
@end

@interface DELayout : NSObject
+ (DEVisualLayoutContainer *)calculateLayoutOfHierarchy:(DEVisualLayoutContainer *)parent;
@end

NS_ASSUME_NONNULL_END
