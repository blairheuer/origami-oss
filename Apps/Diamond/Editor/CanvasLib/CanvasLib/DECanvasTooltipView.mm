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

#import "DECanvasTooltipView.h"

#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <EditorLib/DEStyle.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DSetterDefines.h>

@implementation DECanvasTooltipView {
  DYView *_rootView;
  DYContainer *_root;
  NSArray<DYLabel *> *_titleLabels;
  NSArray<DYLabel *> *_valueLabels;
}

- (void)setLines:(std::vector<DECanvasTooltipInfoLine>)lines
{
  DSetterReturnIfSameValue(_lines, lines);
  _lines = lines;
  [self _configure];
}

static NSAttributedString *_title(NSString *_Nullable const title)
{
  return [[NSAttributedString alloc] initWithString:title ?: @""
                                         attributes:@ {
                                           NSForegroundColorAttributeName : [NSColor fbeCanvasOverlayTextColor],
                                           NSFontAttributeName : [NSFont fbeCanvasOverlayFont],
                                         }];
}

static NSAttributedString *_value(NSString *_Nullable const value)
{
  return [[NSAttributedString alloc] initWithString:value ?: @""
                                         attributes:@ {
                                           NSForegroundColorAttributeName : [NSColor fbeCanvasOverlayTextColor],
                                           NSFontAttributeName : [NSFont fbeCanvasOverlayValueFont],
                                         }];
}

- (void)_configure
{
  if (_lines.size() == _titleLabels.count) {
    [self _updateLabels];
  } else {
    [self _buildLabels];
  }
}

- (void)_updateLabels
{
  for (size_t idx = 0; idx < _lines.size(); ++idx) {
    const auto &line = _lines.at(idx);
    [_titleLabels[idx] setAttributedString:_title(line.title)];
    [_valueLabels[idx] setAttributedString:_value(line.value)];
  }
  [_root setNeedsLayout];
}

- (void)_buildLabels
{
  // Make sure to remove the old root view, if any, as we are building from scratch.
  [_rootView removeFromSuperview];

  // Configure the root to show the background behind the tooltip
  _rootView = [DYView new];
  _rootView.wantsLayer = YES;
  _rootView.layer.cornerRadius = [DEStyle canvasOverlayCornerRadius];
  _rootView.backgroundColor = [NSColor fbeCanvasOverlayBackgroundColor];
  [self addSubview:_rootView];
  _root = [DYContainer newWithView:_rootView];
  _root.paddings = [DYEdgeInsets T:2 R:7 B:2 L:7];
  _root.direction = DYContainerDirectionHorizontal;

  // We put the titles and values in columns to line them up.
  DYContainer *const titlesContainer = [DYContainer newWithView:[DYView new]];
  [_root addChild:titlesContainer];
  DYContainer *const valuesContainer = [DYContainer newWithView:[DYView new]];
  [_root addChild:valuesContainer];

  // Process each line, adding to each title/value column.
  NSMutableArray<DYLabel *> *titleLabelsMutable = [NSMutableArray new];
  NSMutableArray<DYLabel *> *valueLabelsMutable = [NSMutableArray new];
  for (const auto &line : _lines) {
    {
      // Title
      DYLabel *const titleLabel = [[DYLabel alloc] initWithAttributedString:_title(line.title)];
      DYNode *const titleLabelNode = [DYNode newWithView:titleLabel];
      titleLabelNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
      [titlesContainer addChild:titleLabelNode];
      [titleLabelsMutable addObject:titleLabel];
    }

    {
      // Value
      DYLabel *const valueLabel = [[DYLabel alloc] initWithAttributedString:_value(line.value)];
      DYNode *const valueLabelNode = [DYNode newWithView:valueLabel];
      valueLabelNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
      [valuesContainer addChild:valueLabelNode];
      [valueLabelsMutable addObject:valueLabel];
    }
  }

  _titleLabels = [titleLabelsMutable copy];
  _valueLabels = [valueLabelsMutable copy];

  CGSize rootSize = [_root rootSizeComputingIfNecessary];
  [self setFrameSize:rootSize];
}

@end
