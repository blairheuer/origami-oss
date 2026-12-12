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

#import "DESystemSemanticVersionModel+Mutations.h"

#import <ComponentLibraryModel/DESystemSemanticVersionModelBuilder.h>
#import <DEReportObjC/DEReportObjC.h>
#import <Utils/NSError+DEAdditions.h>

static NSString *const kDESystemSemanticVersionModelErrorDomain = @"Invalid system version model";
static const NSInteger kDESystemSemanticVersionModelErrorCode = 0;

static NSString *const kDEComponentSystemPublishingVersionErrorReasonKey = @"Component Publishing System Error reason";

@implementation DESystemSemanticVersionModel (Mutations)

- (instancetype)withVersionMajor:(NSUInteger)versionMajor
{
  return [[[DESystemSemanticVersionModelBuilder systemSemanticVersionModelFromExistingSystemSemanticVersionModel:self]
    withMajor:versionMajor] build];
}

- (instancetype)withVersionMinor:(NSUInteger)versionMinor
{
  return [[[DESystemSemanticVersionModelBuilder systemSemanticVersionModelFromExistingSystemSemanticVersionModel:self]
    withMinor:versionMinor] build];
}

- (instancetype)withVersionRevision:(NSUInteger)versionRevision
{
  return [[[DESystemSemanticVersionModelBuilder systemSemanticVersionModelFromExistingSystemSemanticVersionModel:self]
    withRevision:versionRevision] build];
}

+ (nullable instancetype)fromVersionString:(NSString *)versionString
                                    strict:(BOOL)strict
                                 withError:(NSError *_Nullable *_Nullable)error
{
  return [self.class _initFromVersionString:versionString strict:strict withError:error errorReason:nil];
}

+ (nullable instancetype)fromVersionString:(NSString *)versionString withError:(NSError *_Nullable *_Nullable)error
{
  return [self fromVersionString:versionString strict:YES withError:error];
}

+ (nullable instancetype)newVersionFromString:(NSString *)versionString
                mustBeGreaterOrEqualToVersion:(nullable DESystemSemanticVersionModel *)otherVersionToCompareWith
              localizedUserFacingErrorMessage:(NSString *_Nullable *_Nullable)userFacingErrorMessage
{
  DESystemSemanticVersionModelErrorReason errorReason = DESystemSemanticVersionModelErrorReasonNone;
  DESystemSemanticVersionModel *const newVersionModel = [self.class _initFromVersionString:versionString
                                                                                    strict:YES
                                                                                 withError:nil
                                                                               errorReason:&errorReason];

  if (errorReason != DESystemSemanticVersionModelErrorReasonNone) {
    switch (errorReason) {
      case DESystemSemanticVersionModelErrorReasonEmptyString: {
        if (userFacingErrorMessage) {
          *userFacingErrorMessage = _defaultErrorMessageForComparison(otherVersionToCompareWith);
        }
        break;
      }

      case DESystemSemanticVersionModelErrorReasonInvalidComponentCount: {
        if (userFacingErrorMessage) {
          *userFacingErrorMessage = _defaultErrorMessageForComparison(otherVersionToCompareWith);
        }
        break;
      }

      case DESystemSemanticVersionModelErrorReasonNonNumericValues: {
        if (userFacingErrorMessage) {
          *userFacingErrorMessage = _invalidEntryErrorMessageForComparison(otherVersionToCompareWith);
        }
        break;
      }

      case DESystemSemanticVersionModelErrorReasonNegativeValues: {
        if (userFacingErrorMessage) {
          *userFacingErrorMessage = _invalidEntryErrorMessageForComparison(otherVersionToCompareWith);
        }
        break;
      }
      case DESystemSemanticVersionModelErrorReasonNone: {
        // This is on purpose to avoid using the default case.
        // We want the compiler to complain if more cases are added, but not handled
        break;
      }
      default:
        DE_SWITCH_UNEXPECTED_VALUE_REPORT(DESystemSemanticVersionModelErrorReason, errorReason);
        break;
    }
    return nil;
  }

  // Nothing to compare with. Return early
  if (!otherVersionToCompareWith) {
    return newVersionModel;
  }

  // If neither greater than nor equal to version, this is invalid
  const NSComparisonResult comparisonResult = [newVersionModel compare:otherVersionToCompareWith];

  if (comparisonResult != NSOrderedDescending && comparisonResult != NSOrderedSame) {
    if (userFacingErrorMessage) {
      *userFacingErrorMessage = _defaultErrorMessageForComparison(otherVersionToCompareWith);
    }
    return nil;
  }

  // This is a valid version, and has passed all checks
  return newVersionModel;
}

- (NSComparisonResult)compare:(DESystemSemanticVersionModel *)otherVersionModel
{
  if (self.major > otherVersionModel.major) {
    return NSOrderedDescending;
  } else if (self.major < otherVersionModel.major) {
    return NSOrderedAscending;
  } else if (self.minor > otherVersionModel.minor) {
    return NSOrderedDescending;
  } else if (self.minor < otherVersionModel.minor) {
    return NSOrderedAscending;
  } else if (self.revision > otherVersionModel.revision) {
    return NSOrderedDescending;
  } else if (self.revision < otherVersionModel.revision) {
    return NSOrderedAscending;
  } else {
    return NSOrderedSame;
  }
}

- (NSString *)toString
{
  return [NSString stringWithFormat:@"%@.%@.%@", @(self.major), @(self.minor), @(self.revision)];
}

#pragma mark - Private Utils

+ (instancetype)_initFromVersionString:(NSString *)versionString
                                strict:(BOOL)strict
                             withError:(NSError *_Nullable *_Nullable)error
                           errorReason:(DESystemSemanticVersionModelErrorReason *_Nullable)errorReason
{
  if (versionString.length == 0) {
    if (error) {
      NSString *const description = NSLocalizedString(@"Invalid system version", nil);
      NSString *const failureReasonString = [NSString stringWithFormat:@"Version string must be non-empty"];
      *error = [NSError generateErrorWithDescription:description
                                       failureReason:failureReasonString
                                  recoverySuggestion:nil
                                         errorDomain:kDESystemSemanticVersionModelErrorDomain
                                           errorCode:kDESystemSemanticVersionModelErrorCode];
    }
    if (errorReason) {
      *errorReason = DESystemSemanticVersionModelErrorReasonEmptyString;
    }
    return nil;
  }

  NSArray<NSString *> *const versionComponents = [versionString componentsSeparatedByString:@"."];

  // Semantic version must only have three components (major, minor and revision) if strict.
  // If not strict, then we need at least one component (and can imply the rest to be zero).
  const NSUInteger minCount = strict ? 3 : 1;
  const NSUInteger maxCount = 3;
  const NSUInteger count = versionComponents.count;
  if (count < minCount || count > maxCount) {
    if (error) {
      NSString *const description = NSLocalizedString(@"Invalid system version", nil);
      NSString *const failureReasonString = [NSString
        stringWithFormat:
          @"Could not deconstruct the version string: \"%@\" into three numbers. Instead, found argument(s): %@",
          versionString,
          versionComponents];
      *error = [NSError generateErrorWithDescription:description
                                       failureReason:failureReasonString
                                  recoverySuggestion:nil
                                         errorDomain:kDESystemSemanticVersionModelErrorDomain
                                           errorCode:kDESystemSemanticVersionModelErrorCode];
    }
    if (errorReason) {
      *errorReason = DESystemSemanticVersionModelErrorReasonInvalidComponentCount;
    }
    return nil;
  }

  NSString *const stringComponentOne = versionComponents.count > 0 ? versionComponents[0] : @"0";
  NSString *const stringComponentTwo = versionComponents.count > 1 ? versionComponents[1] : @"0";
  NSString *const stringComponentThree = versionComponents.count > 2 ? versionComponents[2] : @"0";

  // Confirm all values are in fact, numbers
  NSNumber *const numberFromStringComponentOne = (_numberFromString(stringComponentOne));
  NSNumber *const numberFromStringComponentTwo = (_numberFromString(stringComponentTwo));
  NSNumber *const numberFromStringComponentThree = (_numberFromString(stringComponentThree));

  if (numberFromStringComponentOne == nil || numberFromStringComponentTwo == nil ||
      numberFromStringComponentThree == nil) {
    if (error) {
      NSString *const description = NSLocalizedString(@"Invalid version string", nil);
      NSString *const failureReasonString = [NSString
        stringWithFormat:
          @"Expected 3 non-negative numbers from string: %@. Instead, found the following: Component at index 0: %@, Component at index 1: %@, Component at index 2: %@",
          versionString,
          stringComponentOne,
          stringComponentTwo,
          stringComponentThree];
      *error = [NSError generateErrorWithDescription:description
                                       failureReason:failureReasonString
                                  recoverySuggestion:nil
                                         errorDomain:kDESystemSemanticVersionModelErrorDomain
                                           errorCode:kDESystemSemanticVersionModelErrorCode];
    }
    if (errorReason) {
      *errorReason = DESystemSemanticVersionModelErrorReasonNonNumericValues;
    }
    return nil;
  }

  const NSInteger versionMajor = [numberFromStringComponentOne integerValue];
  const NSInteger versionMinor = [numberFromStringComponentTwo integerValue];
  const NSInteger versionRevision = [numberFromStringComponentThree integerValue];

  // Confirm values are non-negative
  if (versionMajor <= 0 || versionMinor < 0 || versionRevision < 0) {
    if (error) {
      NSString *const description = NSLocalizedString(@"Invalid version string", nil);
      NSString *const failureReasonString = [NSString
        stringWithFormat:
          @"The version string contained negative values, which is not valid for semantic versions. Instead, found version major: %@, version minor: %@, version revision: %@",
          @(versionMajor),
          @(versionMinor),
          @(versionRevision)];
      *error = [NSError generateErrorWithDescription:description
                                       failureReason:failureReasonString
                                  recoverySuggestion:nil
                                         errorDomain:kDESystemSemanticVersionModelErrorDomain
                                           errorCode:kDESystemSemanticVersionModelErrorCode];
    }
    if (errorReason) {
      *errorReason = DESystemSemanticVersionModelErrorReasonNegativeValues;
    }
    return nil;
  }

  // Valid
  return [[DESystemSemanticVersionModel alloc] initWithMajor:versionMajor minor:versionMinor revision:versionRevision];
}

static NSNumber *_numberFromString(NSString *string)
{
  const BOOL stringIsEmpty = string.length == 0;
  const BOOL stringContainsOnlyWhiteSpace =
    [string stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]].length == 0;

  if (stringIsEmpty || stringContainsOnlyWhiteSpace) {
    return nil;
  }

  static dispatch_once_t onceToken;
  static NSNumberFormatter *formatter = nil;
  dispatch_once(&onceToken, ^{
    formatter = [NSNumberFormatter new];
  });

  return [formatter numberFromString:string];
}

static NSString *
_invalidEntryErrorMessageForComparison(DESystemSemanticVersionModel *_Nullable otherVersionToCompareWith)
{
  NSString *defaultErrorMessage;

  if (otherVersionToCompareWith) {
    defaultErrorMessage = [NSString
      stringWithFormat:@"Invalid entry. Version should be in the format X.Y.Z, and equal to or higher than: %@",
                       [otherVersionToCompareWith toString]];
  } else {
    defaultErrorMessage = [NSString
      stringWithFormat:@"Invalid entry. Version should be in the format X.Y.Z and equal to or higher than: 1.0.0"];
  }

  return NSLocalizedString(defaultErrorMessage, @"Error string for invalid version");
}

static NSString *_defaultErrorMessageForComparison(DESystemSemanticVersionModel *_Nullable otherVersionToCompareWith)
{
  NSString *defaultErrorMessage;

  if (otherVersionToCompareWith) {
    defaultErrorMessage =
      [NSString stringWithFormat:@"Version should be in the format X.X.X, and equal to or higher than: %@",
                                 [otherVersionToCompareWith toString]];
  } else {
    defaultErrorMessage = [NSString stringWithFormat:@"Version should be in the format X.X.X"];
  }

  return NSLocalizedString(defaultErrorMessage, @"Error string for invalid version");
}

@end
