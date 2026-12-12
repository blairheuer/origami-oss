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

#import "DEFlatBuffersJSONConverter.h"

#import <dflatbuffers/idl.h>

NS_ASSUME_NONNULL_BEGIN

NSString *const DEFlatBuffersErrorDomain = @"DEFlatBuffersErrorDomain";

typedef NS_ENUM(NSInteger, DEFlatBuffersErrorCode) {
  DEFlatBuffersErrorCodeInvalidData = 1,
  DEFlatBuffersErrorCodeSchemaParseFailed = 2,
  DEFlatBuffersErrorCodeJSONGenerationFailed = 3,
  DEFlatBuffersErrorCodeJSONParseFailed = 4,
};

@interface DEFlatBuffersJSONConverter () {
  std::unique_ptr<dflatbuffers::Parser> _parser;
  dispatch_queue_t _conversionQueue;
}
@end

@implementation DEFlatBuffersJSONConverter

+ (instancetype)pasteboardConverter
{
  static DEFlatBuffersJSONConverter *converter;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    converter = [[self alloc] initWithRootType:@"Pasteboard"];
  });
  return converter;
}

+ (instancetype)origamiFileConverter
{
  static DEFlatBuffersJSONConverter *converter;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    converter = [[self alloc] initWithRootType:@"OrigamiFile"];
  });
  return converter;
}

+ (instancetype)patchConverter
{
  static DEFlatBuffersJSONConverter *converter;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    converter = [[self alloc] initWithRootType:@"PatchF"];
  });
  return converter;
}

- (nullable instancetype)initWithRootType:(NSString *)rootType
{
  return [self initWithRootType:rootType outputDefaultScalars:NO];
}

- (nullable instancetype)initWithRootType:(NSString *)rootType outputDefaultScalars:(BOOL)outputDefaultScalars
{
  self = [super init];
  if (self) {
    NSString *queueName = [NSString stringWithFormat:@"com.facebook.Origami.DEFlatBuffersJSONConverter.%@", rootType];
    _conversionQueue = dispatch_queue_create(queueName.UTF8String, DISPATCH_QUEUE_SERIAL);

    dispatch_sync(_conversionQueue, ^{
      [self setupParserWithRootType:rootType outputDefaultScalars:outputDefaultScalars];
    });

    if (!_parser) {
      return nil;
    }
  }
  return self;
}

- (void)setupParserWithRootType:(NSString *)rootType outputDefaultScalars:(BOOL)outputDefaultScalars
{
  _parser = std::make_unique<dflatbuffers::Parser>();
  _parser->opts.strict_json = true;
  _parser->opts.output_default_scalars_in_json = outputDefaultScalars;

  NSBundle *bundle = [NSBundle mainBundle];
  NSString *resourcePath = bundle.resourcePath;
  NSString *schemaPath = [bundle pathForResource:@"pasteboard" ofType:@"fbs"];

  if (!schemaPath) {
    NSLog(@"Failed to find pasteboard.fbs in bundle");
    _parser = nullptr;
    return;
  }

  std::string schemafile;
  if (!dflatbuffers::LoadFile(schemaPath.UTF8String, false, &schemafile)) {
    NSLog(@"Failed to load schema file");
    _parser = nullptr;
    return;
  }

  const char *include_directories[] = {resourcePath.UTF8String, nullptr};

  if (!_parser->Parse(schemafile.c_str(), include_directories)) {
    NSLog(@"Failed to parse schema: %s", _parser->error_.c_str());
    _parser = nullptr;
    return;
  }

  if (!_parser->SetRootType(rootType.UTF8String)) {
    NSLog(@"Failed to set root type: %s", rootType.UTF8String);
    _parser = nullptr;
    return;
  }
}

- (nullable NSString *)jsonFromFlatBufferData:(NSData *)data error:(NSError **)error
{
  if (!data || data.length == 0) {
    if (error) {
      *error = [NSError errorWithDomain:DEFlatBuffersErrorDomain
                                   code:DEFlatBuffersErrorCodeInvalidData
                               userInfo:@{NSLocalizedDescriptionKey : @"Data is nil or empty"}];
    }
    return nil;
  }

  __block NSString *result = nil;
  __block NSError *blockError = nil;

  dispatch_sync(_conversionQueue, ^{
    if (!self->_parser) {
      blockError = [NSError errorWithDomain:DEFlatBuffersErrorDomain
                                       code:DEFlatBuffersErrorCodeSchemaParseFailed
                                   userInfo:@ {NSLocalizedDescriptionKey : @"Parser not initialized"}];
      return;
    }

    std::string json;
    if (!dflatbuffers::GenerateText(*self->_parser, data.bytes, &json)) {
      blockError = [NSError errorWithDomain:DEFlatBuffersErrorDomain
                                       code:DEFlatBuffersErrorCodeJSONGenerationFailed
                                   userInfo:@ {NSLocalizedDescriptionKey : @"Failed to generate JSON from FlatBuffer"}];
      return;
    }

    result = [[NSString alloc] initWithBytes:json.data() length:json.length() encoding:NSUTF8StringEncoding];

    if (!result) {
      blockError = [NSError errorWithDomain:DEFlatBuffersErrorDomain
                                       code:DEFlatBuffersErrorCodeJSONGenerationFailed
                                   userInfo:@ {NSLocalizedDescriptionKey : @"Generated JSON is not valid UTF-8"}];
    }
  });

  if (error) {
    *error = blockError;
  }
  return result;
}

- (nullable NSData *)flatBufferDataFromJSON:(NSString *)json error:(NSError **)error
{
  if (!json) {
    if (error) {
      *error = [NSError errorWithDomain:DEFlatBuffersErrorDomain
                                   code:DEFlatBuffersErrorCodeInvalidData
                               userInfo:@{NSLocalizedDescriptionKey : @"JSON string is nil"}];
    }
    return nil;
  }

  __block NSData *result = nil;
  __block NSError *blockError = nil;

  dispatch_sync(_conversionQueue, ^{
    if (!self->_parser) {
      blockError = [NSError errorWithDomain:DEFlatBuffersErrorDomain
                                       code:DEFlatBuffersErrorCodeSchemaParseFailed
                                   userInfo:@ {NSLocalizedDescriptionKey : @"Parser not initialized"}];
      return;
    }

    self->_parser->builder_.Clear();

    const char *jsonCString = [json UTF8String];
    if (!self->_parser->Parse(jsonCString)) {
      blockError = [NSError errorWithDomain:DEFlatBuffersErrorDomain
                                       code:DEFlatBuffersErrorCodeJSONParseFailed
                                   userInfo:@ {
                                     NSLocalizedDescriptionKey : [NSString
                                       stringWithFormat:@"Failed to parse JSON: %s", self->_parser->error_.c_str()]
                                   }];
      return;
    }

    uint8_t *buffer = self->_parser->builder_.GetBufferPointer();
    size_t size = self->_parser->builder_.GetSize();

    result = [NSData dataWithBytes:buffer length:size];
  });

  if (error) {
    *error = blockError;
  }
  return result;
}

@end

NS_ASSUME_NONNULL_END
