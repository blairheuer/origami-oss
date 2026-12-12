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

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

#import <Model/DEColorStyleModel+JSON.h>

static NSString *const DEColorStyleNameKey = @"name";
static NSString *const DEColorStyleHexKey = @"hex";
static NSString *const DEColorStyleAlphaKey = @"alpha";

@implementation DEColorStyleModel (JSON)
+ (DEColorStyleModel *)fromJSONDictionaryRepresentation:(NSDictionary<NSString *, id> *)json
                                         withIdentifier:(NSString *)identifier
{
  return [DEColorStyleModel colorStyleWithIdentifier:identifier
                                               title:json[DEColorStyleNameKey]
                                                 hex:json[DEColorStyleHexKey]
                                               alpha:[json[DEColorStyleAlphaKey] doubleValue]];
}

- (NSDictionary<NSString *, id> *)dictionaryRepresentation
{
  return @{
    DEColorStyleNameKey : self.title ?: @"",
    DEColorStyleHexKey : self.hex ?: @"",
    DEColorStyleAlphaKey : @(self.alpha),
  };
}

+ (DEColorStyleModel *)colorStyleWithIdentifier:(NSString *)identifier
                                          title:(NSString *)title
                                            hex:(NSString *)hex
                                          alpha:(CGFloat)alpha
{
  NSString *filteredHex = [hex stringByReplacingOccurrencesOfString:@"[^0-9a-fA-F]"
                                                         withString:@""
                                                            options:NSRegularExpressionSearch
                                                              range:NSMakeRange(0, [hex length])];
  unsigned int hexValue;
  NSScanner *scanner = [NSScanner scannerWithString:filteredHex];
  [scanner setScanLocation:0];
  [scanner scanHexInt:&hexValue];

  CGFloat red = ((hexValue & 0xFF0000) >> 16) / 255.0;
  CGFloat green = ((hexValue & 0x00FF00) >> 8) / 255.0;
  CGFloat blue = (hexValue & 0x0000FF) / 255.0;

  return [[DEColorStyleModel alloc] initWithIdentifier:identifier
                                                 title:title
                                                   hex:hex
                                              redColor:red
                                            greenColor:green
                                             blueColor:blue
                                                 alpha:alpha];
}

@end
