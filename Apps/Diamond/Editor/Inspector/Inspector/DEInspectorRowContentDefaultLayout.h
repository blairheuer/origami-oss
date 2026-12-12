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
#import <OrigamiUICore/DEUIWithSizeConstraints.h>

@protocol DEInspectorRowContentLayout <NSObject>

@property (nonatomic, copy) NSArray<__kindof NSView<DEUIWithSizeConstraints> *> *mainViews;

@property (nonatomic, copy) NSArray<__kindof NSView<DEUIWithSizeConstraints> *> *buttonViews;

@property (nonatomic, assign) CGFloat padding;

// returns the expected total height of the row.
- (CGFloat)rowHeight;

// returns the height of the tallest component without padding.
- (CGFloat)componentHeight;

// called to calculate the content layout based on the available width set by the inspector row.
- (void)layoutOnRect:(CGRect)rect scale:(CGFloat)scale;

@end

// Default layout is horizontal.
@interface DEInspectorRowContentDefaultLayout : NSObject <DEInspectorRowContentLayout>

@end
