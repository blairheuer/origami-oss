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

#import <Cocoa/Cocoa.h>

@interface DEJSONHighlightComponent : NSObject

@property (nonatomic, readonly) NSRange range;
@property (atomic, readonly, copy) NSDictionary *attribute;
+ (DEJSONHighlightComponent *)componentWithAttribute:(NSDictionary *)attribute andRange:(NSRange)range;
- (void)desaturate;

@end

@interface DEJSONSyntaxHighlighter : NSObject

@property (nonatomic, copy) NSDictionary *keyAttributes;
@property (nonatomic, copy) NSDictionary *valueAttributes;
@property (nonatomic, copy) NSDictionary *numberAttributes;
@property (nonatomic, copy) NSDictionary *errorAttributes;
@property (nonatomic, copy) NSDictionary *regularAttributes;

+ (DEJSONSyntaxHighlighter *)syntaxHighlighter;
- (NSArray<DEJSONHighlightComponent *> *)highlightComponentsFromString:(NSString *)text;
// Helper function that returns the range of characters that are visible in the textView.
+ (NSRange)visibleCharacterRangeForTextView:(NSTextView *)textView;

@end
