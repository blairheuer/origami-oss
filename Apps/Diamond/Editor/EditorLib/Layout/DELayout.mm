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

#import "DELayout.h"

#import <DEReportObjC/DEReportObjC.h>
#import <yoga/Yoga.h>

// MARK: Direction
BOOL DEContainerDirectionIsVertical(DEContainerDirection direction)
{
  return direction == DEContainerDirectionVertical;
}

BOOL DEContainerDirectionIsHorizontal(DEContainerDirection direction)
{
  return direction == DEContainerDirectionHorizontal;
}

BOOL DEContainerDirectionIsGrid(DEContainerDirection direction)
{
  return direction == DEContainerDirectionGrid;
}

NSString *NSStringFromDEContainerDirection(DEContainerDirection direction)
{
  switch (direction) {
    case DEContainerDirectionVertical:
      return @"DEContainerDirectionVertical";
    case DEContainerDirectionHorizontal:
      return @"DEContainerDirectionHorizontal";
    case DEContainerDirectionGrid:
      return @"DEContainerDirectionGrid";
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEContainerDirection, direction);
  }
}

// MARK: Alignment

NSOrderedSet<NSNumber *> *DEContainerAlignmentSet()
{
  static NSOrderedSet<NSNumber *> *valueSet = nil;
  static dispatch_once_t onceToken;

  dispatch_once(&onceToken, ^{
    valueSet = [[NSOrderedSet alloc] initWithObjects:@(DEContainerAlignmentTopLeft),
                                                     @(DEContainerAlignmentTop),
                                                     @(DEContainerAlignmentTopRight),
                                                     @(DEContainerAlignmentRight),
                                                     @(DEContainerAlignmentBottomRight),
                                                     @(DEContainerAlignmentBottom),
                                                     @(DEContainerAlignmentBottomLeft),
                                                     @(DEContainerAlignmentLeft),
                                                     @(DEContainerAlignmentCenter),
                                                     nil];
  });

  return valueSet;
}

NSString *NSStringFromDEContainerAlignment(DEContainerAlignment alignment)
{
  switch (alignment) {
    case DEContainerAlignmentTopLeft:
      return @"DEContainerAlignmentTopLeft";
    case DEContainerAlignmentTop:
      return @"DEContainerAlignmentTop";
    case DEContainerAlignmentTopRight:
      return @"DEContainerAlignmentTopRight";
    case DEContainerAlignmentRight:
      return @"DEContainerAlignmentRight";
    case DEContainerAlignmentBottomRight:
      return @"DEContainerAlignmentBottomRight";
    case DEContainerAlignmentBottom:
      return @"DEContainerAlignmentBottom";
    case DEContainerAlignmentBottomLeft:
      return @"DEContainerAlignmentBottomLeft";
    case DEContainerAlignmentLeft:
      return @"DEContainerAlignmentLeft";
    case DEContainerAlignmentCenter:
      return @"DEContainerAlignmentCenter";
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEContainerAlignment, alignment);
  }
}

// MARK: Spacing

extern const DESpacing DESpacingZero = {.type = DESpacingTypeFixed, .value = 0.f};

extern const DESpacing DESpacingAround = {.type = DESpacingTypeAround, .value = 0.f};

extern const DESpacing DESpacingBetween = {.type = DESpacingTypeBetween, .value = 0.f};

DESpacing DESpacingMake(CGFloat value)
{
  DESpacing spacing;
  spacing.value = value;
  spacing.type = DESpacingTypeFixed;
  return spacing;
}

BOOL DESpacingEqualToSpacing(DESpacing s1, DESpacing s2)
{
  return s1.value == s2.value && s1.type == s2.type;
}

NSString *NSStringFromSpacing(DESpacing s)
{
  if (s.type == DESpacingTypeBetween) {
    return @"{Between}";
  } else if (s.type == DESpacingTypeAround) {
    return @"{Around}";
  } else {
    return [NSString stringWithFormat:@"{Fixed,%f}", s.value];
  }
}

// MARK: Margins

const DEMargins DEMarginsZero = {.top = 0.f, .right = 0.f, .bottom = 0.f, .left = 0.f};

BOOL DEMarginsEqualToMargins(DEMargins m1, DEMargins m2)
{
  return m1.top == m2.top && m1.right == m2.right && m1.bottom == m2.bottom && m1.left == m2.left;
}

NSString *NSStringFromMargins(DEMargins margins)
{
  return [NSString stringWithFormat:@"{%f,%f,%f,%f}", margins.top, margins.right, margins.bottom, margins.left];
}

DEMargins DEMarginsMake(CGFloat top, CGFloat right, CGFloat bottom, CGFloat left)
{
  DEMargins margins;
  margins.top = top;
  margins.right = right;
  margins.bottom = bottom;
  margins.left = left;
  return margins;
}

// MARK: Padding

const DEPaddings DEPaddingsZero = {.top = 0.f, .right = 0.f, .bottom = 0.f, .left = 0.f};

BOOL DEPaddingsEqualToPaddings(DEPaddings p1, DEPaddings p2)
{
  return p1.top == p2.top && p1.right == p2.right && p1.bottom == p2.bottom && p1.left == p2.left;
}

NSString *NSStringFromPaddings(DEPaddings paddings)
{
  return [NSString stringWithFormat:@"{%f,%f,%f,%f}", paddings.top, paddings.right, paddings.bottom, paddings.left];
}

DEPaddings DEPaddingsMake(CGFloat top, CGFloat right, CGFloat bottom, CGFloat left)
{
  DEPaddings paddings;
  paddings.top = top;
  paddings.right = right;
  paddings.bottom = bottom;
  paddings.left = left;
  return paddings;
}

// Mark: Position

DEPosition DEPositionMake(CGFloat x, CGFloat y)
{
  DEPosition position;
  position.x = x;
  position.y = y;
  position.type = DEPositionTypeAbsolute;
  return position;
}

const DEPosition DEPositionRelative = {.x = 0, .y = 0, .type = DEPositionTypeRelative};

const DEPosition DEPositionZero = {.x = 0, .y = 0, .type = DEPositionTypeAbsolute};

BOOL DEPositionEqualToPosition(DEPosition p1, DEPosition p2)
{
  return p1.type == p2.type && p1.x == p2.x && p1.y == p2.y;
}

NSString *NSStringFromPosition(DEPosition p)
{
  if (p.type == DEPositionTypeRelative) {
    return @"{Relative}";
  } else {
    return [NSString stringWithFormat:@"{Absolute,%f, %f}", p.x, p.y];
  }
}

// MARK: Size

#define DESizeDimensionMake(v)                                                                                         \
  _Generic((v),                                                                                                        \
    int: ((DESizeDimension) {.value = v, .type = DESizeDimensionTypeFixed}),                                           \
    CGFloat: ((DESizeDimension) {.value = v, .type = DESizeDimensionTypeFixed}),                                       \
    DESizeDimensionType: ((DESizeDimension) {.value = 0.f, .type = (DESizeDimensionType)v}))

#define DESizeMake(w, h) {.width = DESizeDimensionMake(w), .height = DESizeDimensionMake(h)}

BOOL DESizeEqualToSize(DESize p1, DESize p2)
{
  return p1.width.type == p2.width.type && p1.width.value == p2.width.value && p1.height.type == p2.height.type &&
    p1.height.value == p2.height.value;
}

static BOOL DESizeDimensionTypeIsBasedOnParent(DESizeDimensionType type)
{
  return type == DESizeDimensionTypeGrow || type == DESizeDimensionTypePercentage;
}

BOOL DESizeIsBasedOnParent(DESize size)
{
  return DESizeDimensionTypeIsBasedOnParent(size.width.type) || DESizeDimensionTypeIsBasedOnParent(size.height.type);
}

static BOOL DEOptionalSizeEqualToOptionalSize(const std::optional<DESize> &p1, const std::optional<DESize> &p2)
{
  if (p1.has_value() != p2.has_value()) {
    return NO;
  }
  if (p1.has_value()) {
    return DESizeEqualToSize(p1.value(), p2.value());
  }
  return YES;
}

NSString *NSStringFromSizeDimension(DESizeDimension dimension)
{
  switch (dimension.type) {
    case DESizeDimensionTypeFixed:
      return @(dimension.value).stringValue;
    case DESizeDimensionTypePercentage:
      return [@(dimension.value * 100).stringValue stringByAppendingString:@"%"];
    case DESizeDimensionTypeAuto:
      return @"Auto";
    case DESizeDimensionTypeGrow:
      return @"Grow";
    default:
      // This enum does not have a 0 value
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DESizeDimensionType, dimension.type);
  }
}

NSString *NSStringFromDESize(DESize size)
{
  return [NSString
    stringWithFormat:@"{%@,%@}", NSStringFromSizeDimension(size.width), NSStringFromSizeDimension(size.height)];
}

@implementation DEVisualLayoutLayer
- (instancetype)initWithIdentifier:(NSUInteger)identifier
                            origin:(DEPosition)origin
                            anchor:(CGPoint)anchor
                              size:(DESize)size
                       naturalSize:(std::optional<DESize>)naturalSize
                           margins:(DEMargins)margins
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _identifier = identifier;
  _origin = origin;
  _anchor = anchor;
  _size = size;
  _naturalSize = naturalSize;
  _margins = margins;
  return self;
}

- (nullable DEVisualLayoutContainer *)asContainer
{
  if ([self isKindOfClass:[DEVisualLayoutContainer class]]) {
    return (DEVisualLayoutContainer *)self;
  } else {
    return nil;
  }
}

- (BOOL)isEqual:(id)object
{
  if (object == self) {
    return YES;
  }
  return [object isKindOfClass:[DEVisualLayoutLayer class]] && [self isEqualToLayer:object];
}

- (BOOL)isEqualToLayer:(DEVisualLayoutLayer *)other
{
  return other && _identifier == other->_identifier && DEPositionEqualToPosition(_origin, other->_origin) &&
    DESizeEqualToSize(_size, other->_size) && DEOptionalSizeEqualToOptionalSize(_naturalSize, other->_naturalSize) &&
    DEMarginsEqualToMargins(_margins, other->_margins);
}

- (instancetype)withSize:(DESize)size
{
  return [[DEVisualLayoutLayer alloc] initWithIdentifier:_identifier
                                                  origin:_origin
                                                  anchor:_anchor
                                                    size:size
                                             naturalSize:_naturalSize
                                                 margins:_margins];
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"<%@ %p identifier:%lu origin:%@ size:%@ margins:%@>",
                                    self.class,
                                    self,
                                    (unsigned long)self.identifier,
                                    NSStringFromPosition(self.origin),
                                    NSStringFromDESize(self.size),
                                    NSStringFromMargins(self.margins)];
}

@end

@implementation DEVisualLayoutContainer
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
                          children:(NSArray<DEVisualLayoutLayer *> *)children
{
  self = [super initWithIdentifier:identifier
                            origin:origin
                            anchor:anchor
                              size:size
                       naturalSize:std::nullopt
                           margins:margins];
  if (!self) {
    return nil;
  }
  _layoutEnabled = layoutEnabled;
  _paddings = paddings;
  _direction = direction;
  _alignment = alignment;
  _horizontalSpacing = horizontalSpacing;
  _verticalSpacing = verticalSpacing;
  _children = [children copy];
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (object == self) {
    return YES;
  }
  return [object isKindOfClass:[DEVisualLayoutContainer class]] && [self isEqualToContainer:object];
}

- (BOOL)isEqualToContainer:(DEVisualLayoutContainer *)other
{
  return other && [self isEqualToLayer:other] && _layoutEnabled == other->_layoutEnabled &&
    DEPaddingsEqualToPaddings(_paddings, other->_paddings) && _direction == other->_direction &&
    _alignment == other->_alignment && DESpacingEqualToSpacing(_horizontalSpacing, other->_horizontalSpacing) &&
    DESpacingEqualToSpacing(_verticalSpacing, other->_verticalSpacing) && [_children isEqual:other->_children];
}

- (instancetype)withSize:(DESize)size
{
  return [[DEVisualLayoutContainer alloc] initWithIdentifier:self.identifier
                                                      origin:self.origin
                                                      anchor:self.anchor
                                                        size:size
                                                     margins:self.margins
                                               layoutEnabled:_layoutEnabled
                                                    paddings:_paddings
                                                   direction:_direction
                                                   alignment:_alignment
                                           horizontalSpacing:_horizontalSpacing
                                             verticalSpacing:_verticalSpacing
                                                    children:_children];
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"<%@ %p identifier:%lu origin:%@ size:%@ margins:%@\nlayoutEnabled:%@ paddings:%@ direction:%@ alignment:%@ spacing:{%@,%@}\nchildren:%@>",
      self.class,
      self,
      (unsigned long)self.identifier,
      NSStringFromPosition(self.origin),
      NSStringFromDESize(self.size),
      NSStringFromMargins(self.margins),
      self.layoutEnabled ? @"YES" : @"NO",
      NSStringFromPaddings(self.paddings),
      NSStringFromDEContainerDirection(self.direction),
      NSStringFromDEContainerAlignment(self.alignment),
      NSStringFromSpacing(_horizontalSpacing),
      NSStringFromSpacing(_verticalSpacing),
      self.children];
}

@end

// Code duplicated from layer_configuration.mm, DRY it out.
static YGAlign YGVerticalAlignFromAlignment(DEContainerAlignment alignment)
{
  if (alignment == DEContainerAlignmentTopLeft || alignment == DEContainerAlignmentLeft ||
      alignment == DEContainerAlignmentBottomLeft) {
    return YGAlignFlexStart;
  } else if (alignment == DEContainerAlignmentTopRight || alignment == DEContainerAlignmentRight ||
             alignment == DEContainerAlignmentBottomRight) {
    return YGAlignFlexEnd;
  } else {
    return YGAlignCenter;
  }
}

static YGAlign YGHorizontalAlignFromAlignment(DEContainerAlignment alignment)
{
  if (alignment == DEContainerAlignmentTopLeft || alignment == DEContainerAlignmentTop ||
      alignment == DEContainerAlignmentTopRight) {
    return YGAlignFlexStart;
  } else if (alignment == DEContainerAlignmentBottomLeft || alignment == DEContainerAlignmentBottom ||
             alignment == DEContainerAlignmentBottomRight) {
    return YGAlignFlexEnd;
  } else {
    return YGAlignCenter;
  }
}

static YGJustify YGHorizontalJustifyFromSpacingAndAnchor(DESpacing s, DEContainerAlignment alignment)
{
  if (s.type == DESpacingTypeAround) {
    return YGJustifySpaceEvenly;
  } else if (s.type == DESpacingTypeBetween) {
    return YGJustifySpaceBetween;
  } else {
    if (alignment == DEContainerAlignmentTopLeft || alignment == DEContainerAlignmentLeft ||
        alignment == DEContainerAlignmentBottomLeft) {
      return YGJustifyFlexStart;
    } else if (alignment == DEContainerAlignmentTopRight || alignment == DEContainerAlignmentRight ||
               alignment == DEContainerAlignmentBottomRight) {
      return YGJustifyFlexEnd;
    } else {
      return YGJustifyCenter;
    }
  }
};

static YGJustify YGVerticalJustifyFromSpacingAndAnchor(DESpacing s, DEContainerAlignment alignment)
{
  if (s.type == DESpacingTypeAround) {
    return YGJustifySpaceEvenly;
  } else if (s.type == DESpacingTypeBetween) {
    return YGJustifySpaceBetween;
  } else {
    if (alignment == DEContainerAlignmentTopLeft || alignment == DEContainerAlignmentTop ||
        alignment == DEContainerAlignmentTopRight) {
      return YGJustifyFlexStart;
    } else if (alignment == DEContainerAlignmentBottomLeft || alignment == DEContainerAlignmentBottom ||
               alignment == DEContainerAlignmentBottomRight) {
      return YGJustifyFlexEnd;
    } else {
      return YGJustifyCenter;
    }
  }
};

static YGFlexDirection YGFlexDirectionFromLayoutDirection(DEContainerDirection direction)
{
  switch (direction) {
    case DEContainerDirectionVertical:
      return YGFlexDirectionColumn;
    case DEContainerDirectionHorizontal:
    case DEContainerDirectionGrid:
    default:
      return YGFlexDirectionRow;
  }
};
@implementation DEVisualLayoutLayer (Traversal)
- (void)forEach:
  (void (^)(DEVisualLayoutLayer __kindof *layer, DEVisualLayoutContainer *_Nullable parent, BOOL *stop))block
{
  BOOL stop = NO;
  block(self, nil, &stop);
}

- (void)forEach:
          (void (^)(DEVisualLayoutLayer __kindof *layer, DEVisualLayoutContainer *_Nullable parent, BOOL *stop))block
     withParent:(nullable DEVisualLayoutContainer *)parent
           stop:(BOOL *)stop
{
  block(self, parent, stop);
}

@end

@implementation DEVisualLayoutContainer (Traversal)
- (void)forEach:
  (void (^)(DEVisualLayoutLayer __kindof *layer, DEVisualLayoutContainer *_Nullable parent, BOOL *stop))block
{
  BOOL stop = NO;
  [self forEach:block withParent:nil stop:&stop];
}

- (void)forEach:
          (void (^)(DEVisualLayoutLayer __kindof *layer, DEVisualLayoutContainer *_Nullable parent, BOOL *stop))block
     withParent:(nullable DEVisualLayoutContainer *)parent
           stop:(BOOL *)stop
{
  [super forEach:block withParent:parent stop:stop];
  if (*stop) {
    return;
  }
  for (DEVisualLayoutLayer *child in self.children) {
    [child forEach:block withParent:self stop:stop];
    if (*stop) {
      return;
    }
  }
}

@end

@implementation DEVisualLayoutContainer (Mutation)

- (DEVisualLayoutContainer *)
  replaceLayerWithId:(NSUInteger)identifier
               block:(DEVisualLayoutLayer __kindof * (^)(DEVisualLayoutLayer __kindof *layer))block
{
  if (self.identifier == identifier) {
    return block(self);
  }

  NSArray<DEVisualLayoutLayer __kindof *> *newChildren = self.children;
  for (NSUInteger i = 0; i < self.children.count; i++) {
    DEVisualLayoutLayer __kindof *child = self.children[i];
    if (child.identifier == identifier) {
      NSMutableArray<DEVisualLayoutLayer __kindof *> *mutableChildren = [self.children mutableCopy];
      mutableChildren[i] = block(child);
      newChildren = mutableChildren;
      break;
    } else if ([child isKindOfClass:[DEVisualLayoutContainer class]]) {
      NSMutableArray<DEVisualLayoutLayer __kindof *> *mutableChildren = [self.children mutableCopy];
      DEVisualLayoutContainer *asContainer = child;
      DEVisualLayoutContainer *result = [asContainer replaceLayerWithId:identifier block:block];
      if (result != asContainer) {
        mutableChildren[i] = result;
        newChildren = mutableChildren;
        break;
      }
    }
  }

  return newChildren == self.children ? self
                                      : [[DEVisualLayoutContainer alloc] initWithIdentifier:self.identifier
                                                                                     origin:self.origin
                                                                                     anchor:self.anchor
                                                                                       size:self.size
                                                                                    margins:self.margins
                                                                              layoutEnabled:self.hasLayoutEnabled
                                                                                   paddings:self.paddings
                                                                                  direction:self.direction
                                                                                  alignment:self.alignment
                                                                          horizontalSpacing:self.horizontalSpacing
                                                                            verticalSpacing:self.verticalSpacing
                                                                                   children:newChildren];
}

- (DEVisualLayoutContainer *)containerByChangingLayoutEnabled:(BOOL)layoutEnabled
{
  return [[DEVisualLayoutContainer alloc] initWithIdentifier:self.identifier
                                                      origin:self.origin
                                                      anchor:self.anchor
                                                        size:self.size
                                                     margins:self.margins
                                               layoutEnabled:layoutEnabled
                                                    paddings:self.paddings
                                                   direction:self.direction
                                                   alignment:self.alignment
                                           horizontalSpacing:self.horizontalSpacing
                                             verticalSpacing:self.verticalSpacing
                                                    children:self.children];
}

@end

@implementation DEVisualLayoutLayer (Finding)
- (nullable DEVisualLayoutLayer __kindof *)findLayerWithID:(NSUInteger)identifier
{
  __block DEVisualLayoutLayer __kindof *result = nil;
  [self forEach:^(__kindof DEVisualLayoutLayer *_Nonnull layer,
                  DEVisualLayoutContainer *_Nullable parent,
                  BOOL *_Nonnull stop) {
    if (layer.identifier == identifier) {
      result = layer;
      *stop = YES;
    }
  }];
  return result;
}

@end

@implementation DEVisualLayoutContainer (Finding)
- (nullable DEVisualLayoutContainer *)parentOfLayer:(DEVisualLayoutLayer *)layer
{
  __block DEVisualLayoutContainer *result = nil;
  [self forEach:^(__kindof DEVisualLayoutLayer *descendant, DEVisualLayoutContainer *_Nullable parent, BOOL *stop) {
    if (layer == descendant) {
      result = parent;
      *stop = YES;
    }
  }];
  return result;
}

@end

@implementation DELayout

+ (DEVisualLayoutContainer *)calculateLayoutOfHierarchy:(DEVisualLayoutContainer *)parent
{
  // Convert hierarchy to Yoga
  YGConfigRef config = YGConfigNew();
  YGConfigSetErrata(config, YGErrataClassic);

  YGNodeRef yogaParent = [self convertToYogaHiearchy:parent withConfig:config];

  // Compute the layout
  YGNodeCalculateLayout(yogaParent, YGUndefined, YGUndefined, YGDirectionLTR);

  // Convert back to our layout type
  DEVisualLayoutContainer *hierarchy = (DEVisualLayoutContainer *)[self convertFromYoga:yogaParent];

  // Free Yoga hierarchy
  YGNodeFreeRecursive(yogaParent);
  YGConfigFree(config);

  return hierarchy;
}

+ (YGNode *)_convertToYoga:(DEVisualLayoutLayer *)layer
                withParent:(DEVisualLayoutContainer *)parent
                withConfig:(YGConfigRef)config
{
  // TODO: This function is the same logic as RenderLayerConfigurator::finalizeLayoutConfiguration. We could probably turn
  // them both into a static function which takes a couple structs of values (for size, alignment, etc) and then share the code.
  BOOL isRoot = parent == nil;
  DEVisualLayoutContainer *asContainer =
    [layer isKindOfClass:[DEVisualLayoutContainer class]] ? (DEVisualLayoutContainer *)layer : nil;

  YGNode *yogaNode = YGNodeNewWithConfig(config);
  YGNodeSetContext(yogaNode, (__bridge void *)layer);

  // Set min Width/Height to 'auto' by default
  YGNodeStyleSetMinWidth(yogaNode, YGUndefined);
  YGNodeStyleSetMinHeight(yogaNode, YGUndefined);

  // Set Width/Height to 'auto' by default
  YGNodeStyleSetWidth(yogaNode, YGUndefined);
  YGNodeStyleSetHeight(yogaNode, YGUndefined);

  CGFloat childHorizontalSpacing =
    asContainer.horizontalSpacing.type == DESpacingTypeFixed ? asContainer.horizontalSpacing.value : 0.f;
  CGFloat childVerticalSpacing =
    asContainer.verticalSpacing.type == DESpacingTypeFixed ? asContainer.verticalSpacing.value : 0.f;

  YGAlign alignSelf = YGAlignAuto;
  CGFloat grow = 0.f;

  if (layer.size.height.type == DESizeDimensionTypeFixed) {
    YGNodeStyleSetHeight(yogaNode, layer.size.height.value + childVerticalSpacing);
  } else if (layer.size.height.type == DESizeDimensionTypeGrow) {
    if (isRoot) {
      DEReportMustFix(@"Cannot set the root of the hierarchy to Grow");
    } else if (DEContainerDirectionIsHorizontal(parent.direction)) {
      alignSelf = YGAlignStretch;
    } else {
      grow = 1.f;
      YGNodeStyleSetHeight(yogaNode, 0.);
    }
  } else if (layer.size.height.type == DESizeDimensionTypePercentage) {
    YGNodeStyleSetHeightPercent(yogaNode, layer.size.height.value * 100);
  }

  if (layer.size.width.type == DESizeDimensionTypeFixed) {
    YGNodeStyleSetWidth(yogaNode, layer.size.width.value + childHorizontalSpacing);
  } else if (layer.size.width.type == DESizeDimensionTypeGrow) {
    if (isRoot) {
      DEReportMustFix(@"Cannot set the root of the hierarchy to Grow");
    } else if (DEContainerDirectionIsVertical(parent.direction)) {
      alignSelf = YGAlignStretch;
    } else {
      grow = 1.f;
      YGNodeStyleSetWidth(yogaNode, 0.);
    }
  } else if (layer.size.width.type == DESizeDimensionTypePercentage) {
    YGNodeStyleSetWidthPercent(yogaNode, layer.size.width.value * 100);
  }

  // Apply our alignment and grow
  YGNodeStyleSetFlexGrow(yogaNode, grow);
  YGNodeStyleSetFlexShrink(yogaNode, grow);
  YGNodeStyleSetAlignSelf(yogaNode, alignSelf);

  CGFloat parentHorizontalSpacing =
    !isRoot && parent.horizontalSpacing.type == DESpacingTypeFixed ? parent.horizontalSpacing.value : 0.f;
  CGFloat parentVerticalSpacing =
    !isRoot && parent.verticalSpacing.type == DESpacingTypeFixed ? parent.verticalSpacing.value : 0.f;
  CGFloat marginForHorizontalSpacing = (parentHorizontalSpacing - childHorizontalSpacing);
  CGFloat marginForVerticalSpacing = (parentVerticalSpacing - childVerticalSpacing);
  YGNodeStyleSetMargin(yogaNode, YGEdgeTop, layer.margins.top);
  YGNodeStyleSetMargin(yogaNode, YGEdgeRight, layer.margins.right + marginForHorizontalSpacing);
  YGNodeStyleSetMargin(yogaNode, YGEdgeBottom, layer.margins.bottom + marginForVerticalSpacing);
  YGNodeStyleSetMargin(yogaNode, YGEdgeLeft, layer.margins.left);

  if (layer.origin.type == DEPositionTypeRelative) {
    YGNodeStyleSetPositionType(yogaNode, YGPositionTypeRelative);
  } else {
    YGNodeStyleSetPositionType(yogaNode, YGPositionTypeAbsolute);
    YGNodeStyleSetPosition(yogaNode, YGEdgeLeft, layer.origin.x);
    YGNodeStyleSetPosition(yogaNode, YGEdgeTop, layer.origin.y);
    if (layer.size.width.type == DESizeDimensionTypeGrow) {
      YGNodeStyleSetWidthPercent(yogaNode, 100);
    }

    if (layer.size.height.type == DESizeDimensionTypeGrow) {
      YGNodeStyleSetHeightPercent(yogaNode, 100);
    }
  }

  if (asContainer) {
    DEContainerDirection ownDirection = asContainer.direction;
    DEContainerAlignment ownAlignment = asContainer.alignment;

    // Apply direction
    YGNodeStyleSetFlexDirection(yogaNode, YGFlexDirectionFromLayoutDirection(ownDirection));
    YGNodeStyleSetFlexWrap(yogaNode, ownDirection == DEContainerDirectionGrid ? YGWrapWrap : YGWrapNoWrap);

    // Apply aligment
    YGAlign align;
    YGJustify justify;
    if (DEContainerDirectionIsVertical(ownDirection)) {
      align = YGVerticalAlignFromAlignment(ownAlignment);
      justify = YGVerticalJustifyFromSpacingAndAnchor(asContainer.verticalSpacing, ownAlignment);
    } else {
      align = YGHorizontalAlignFromAlignment(ownAlignment);
      justify = YGHorizontalJustifyFromSpacingAndAnchor(asContainer.horizontalSpacing, ownAlignment);
    }

    YGNodeStyleSetAlignItems(yogaNode, align);
    YGNodeStyleSetAlignContent(yogaNode, align);
    YGNodeStyleSetJustifyContent(yogaNode, justify);

    YGNodeStyleSetPadding(yogaNode, YGEdgeTop, asContainer.paddings.top);
    YGNodeStyleSetPadding(yogaNode, YGEdgeRight, asContainer.paddings.right);
    YGNodeStyleSetPadding(yogaNode, YGEdgeBottom, asContainer.paddings.bottom);
    YGNodeStyleSetPadding(yogaNode, YGEdgeLeft, asContainer.paddings.left);
    // recurse
    for (DEVisualLayoutLayer *child in asContainer.children) {
      YGNode *yogaChild = [self _convertToYoga:child withParent:asContainer withConfig:config];

      YGNodeInsertChild(yogaNode, yogaChild, YGNodeGetChildCount(yogaNode));
      YGNodeSetContext(yogaChild, (__bridge void *)child);
    }
  }

  return yogaNode;
}

+ (YGNode *)convertToYogaHiearchy:(DEVisualLayoutContainer *)layer withConfig:(YGConfigRef)config
{
  return [self _convertToYoga:layer withParent:nil withConfig:config];
}

+ (DEVisualLayoutLayer *)convertFromYoga:(YGNode *)yogaNode
{
  DEVisualLayoutLayer *originalLayer = (__bridge DEVisualLayoutLayer *)YGNodeGetContext(yogaNode);
  DEVisualLayoutContainer *asContainer =
    [originalLayer isKindOfClass:[DEVisualLayoutContainer class]] ? (DEVisualLayoutContainer *)originalLayer : nil;

  CGFloat nodeWidth = YGNodeLayoutGetWidth(yogaNode);
  CGFloat nodeHeight = YGNodeLayoutGetHeight(yogaNode);

  DEVisualLayoutLayer *result;
  if (asContainer) {
    NSMutableArray<DEVisualLayoutLayer *> *children = [NSMutableArray new];

    for (NSUInteger i = 0; i < YGNodeGetChildCount(yogaNode); i++) {
      YGNode *yogaChild = YGNodeGetChild(yogaNode, i);
      DEVisualLayoutLayer *newChild = [self convertFromYoga:yogaChild];
      [children addObject:newChild];
    }

    DESpacing horizontalSpacing = asContainer.horizontalSpacing;
    DESpacing verticalSpacing = asContainer.verticalSpacing;
    if (horizontalSpacing.type == DESpacingTypeFixed) {
      nodeWidth -= horizontalSpacing.value;
    }
    if (verticalSpacing.type == DESpacingTypeFixed) {
      nodeHeight -= verticalSpacing.value;
    }
    result = [[DEVisualLayoutContainer alloc]
      initWithIdentifier:asContainer.identifier
                  origin:DEPositionMake(YGNodeLayoutGetLeft(yogaNode), YGNodeLayoutGetTop(yogaNode))
                  anchor:asContainer.anchor
                    size:DESizeMake(nodeWidth, nodeHeight)
                 margins:asContainer.margins
           layoutEnabled:asContainer.layoutEnabled
                paddings:asContainer.paddings
               direction:asContainer.direction
               alignment:asContainer.alignment
       horizontalSpacing:asContainer.horizontalSpacing
         verticalSpacing:asContainer.verticalSpacing
                children:children];
  } else {
    result = [[DEVisualLayoutLayer alloc]
      initWithIdentifier:originalLayer.identifier
                  origin:DEPositionMake(YGNodeLayoutGetLeft(yogaNode), YGNodeLayoutGetTop(yogaNode))
                  anchor:originalLayer.anchor
                    size:DESizeMake(nodeWidth, nodeHeight)
             naturalSize:originalLayer.naturalSize
                 margins:originalLayer.margins];
  }
  return result;
}

@end
