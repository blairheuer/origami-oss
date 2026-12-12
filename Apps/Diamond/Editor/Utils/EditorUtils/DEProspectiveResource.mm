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

#import "DEProspectiveResource.h"

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

#import <DEReportObjC/DEReportObjC.h>
#import <EditorUtils/NSURL+ContentTypes.h>
#import <EditorUtils/NSURL+ImageScale.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

static NSURL *_Nullable URLForFileName(NSString *fileName)
{
  static NSCharacterSet *allowedCharacters;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSMutableCharacterSet *const characters = [NSCharacterSet.URLPathAllowedCharacterSet mutableCopy];
    // Keeps the name a single path component that can't be read as a scheme.
    [characters removeCharactersInString:@"/:"];
    allowedCharacters = [characters copy];
  });
  return [NSURL URLWithString:[fileName stringByAddingPercentEncodingWithAllowedCharacters:allowedCharacters]];
}

static DEResourceType resourceTypeForURL(NSURL *url)
{
  if ([url isImage]) {
    return DEResourceTypeImage;
  } else if ([url isVideo]) {
    return DEResourceTypeVideo;
  } else if ([url isSound]) {
    return DEResourceTypeSound;
  } else if ([url isData]) {
    return DEResourceTypeDataFile;
  } else if ([url isScript]) {
    return DEResourceTypeScript;
  } else if ([url isKeyframes]) {
    return DEResourceTypeKeyframes;
  } else if ([url isLottieAnimation]) {
    return DEResourceTypeLottieAnimation;
  } else if ([url is3DModel]) {
    return DEResourceTypeModel3D;
  }
  return DEResourceTypeUnknown;
}

@implementation DEProspectiveResource

+ (nullable instancetype)resourceWithURL:(NSURL *)URL liveResource:(BOOL)liveResource
{
  DEReportMustFixIfNil(URL, @"Expected `URL` to be non-nil");

  DEResourceType type = resourceTypeForURL(URL);
  if (type == 0) {
    return nil;
  }

  CGFloat originScale = [URL scaleForImageURL];

  DEProspectiveResource *prospective = [[self alloc] init];
  if (!prospective) {
    return nil;
  }

  prospective->_opaque = DEIdentifierCreate();
  prospective->_type = type;
  prospective->_source = DEProspectiveResourceSourceURL;
  prospective->_URL = [URL copy];
  prospective->_originScale = originScale;
  prospective->_liveResource = liveResource;

  return prospective;
}

+ (instancetype)imageResourceWithData:(NSData *)data fileName:(NSString *)fileName originScale:(CGFloat)originScale
{
  DEReportMustFixIfNil(data, @"Expected `data` to be non-nil");
  DEReportMustFixIfNil(fileName, @"Expected `fileName` to be non-nil");

  DEProspectiveResource *prospective = [[self alloc] init];
  if (!prospective) {
    return nil;
  }

  prospective->_opaque = DEIdentifierCreate();
  prospective->_type = DEResourceTypeImage;
  prospective->_URL = URLForFileName(fileName);
  prospective->_source = DEProspectiveResourceSourceData;
  prospective->_liveResource = NO;
  prospective->_data = [data copy];
  prospective->_originScale = originScale;

  return prospective;
}

+ (instancetype)resourceWithData:(NSData *)data fileName:(NSString *)fileName ofType:(DEResourceType)type
{
  DEReportMustFixIfNil(data, @"Expected `data` to be non-nil");
  DEReportMustFixIfNil(fileName, @"Expected `fileName` to be non-nil");

  DEProspectiveResource *prospective = [[self alloc] init];
  if (!prospective) {
    return nil;
  }

  prospective->_opaque = DEIdentifierCreate();
  prospective->_type = type;
  prospective->_URL = URLForFileName(fileName);
  prospective->_source = DEProspectiveResourceSourceData;
  prospective->_liveResource = NO;
  prospective->_data = [data copy];

  return prospective;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, DEModelHashUInt64(_opaque));
  hash = DEModelHashCombine(hash, _type);
  hash = DEModelHashCombine(hash, _source);
  hash = DEModelHashCombine(hash, static_cast<NSUInteger>(_liveResource));
  hash = DEModelHashCombine(hash, DEModelHashCGFloat(_originScale));
  hash = DEModelHashCombine(hash, _URL.hash);
  return DEModelHashCombine(hash, _data.hash);
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DEProspectiveResource class]]) {
    return NO;
  }

  return [self isEqualToProspectiveResource:object];
}

- (BOOL)isEqualToProspectiveResource:(DEProspectiveResource *)other
{
  return other && _opaque == other->_opaque && _type == other->_type && _source == other->_source &&
    _originScale == other->_originScale && _liveResource == other->_liveResource &&
    DEModelObjectsEqual(_URL, other->_URL) && DEModelObjectsEqual(_data, other->_data);
}

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t opaque: %@; \n\t type: %@; \n\t source: %@; \n\t liveResource: %@; \n\t originScale: %@; \n\t URL: %@; \n\t data: %@; \n",
      [super description],
      @(_opaque),
      @(_type),
      @(_source),
      @(_liveResource),
      @(_originScale),
      _URL,
      _data];
}

@end

NS_ASSUME_NONNULL_END
