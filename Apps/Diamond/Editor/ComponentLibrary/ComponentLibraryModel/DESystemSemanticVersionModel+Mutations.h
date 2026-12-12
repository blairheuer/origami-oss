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

#import <ComponentLibraryModel/DESystemSemanticVersionModel.h>

NS_ASSUME_NONNULL_BEGIN

@interface DESystemSemanticVersionModel (Mutations)

/**
 * @abstract convenience initializer failure reasons
 *
 * @discussion Convenience initializers use a string to create a semantic version model.
 * There are many possible reasons that this can fail, such as a string with non-numerical values.
 * Convenience initializers such as @c fromVersionString:withError: perform string validations
 * in sequential order. Meaning, checks for empty string, then component count, then non-numeric values, etc. in that order.
 */
typedef NS_ENUM(NSInteger, DESystemSemanticVersionModelErrorReason) {
  /// No error, use for valid return values
  DESystemSemanticVersionModelErrorReasonNone = 0,

  /// The initial string was empty
  DESystemSemanticVersionModelErrorReasonEmptyString,

  /// The initial string could not be broken down into three components (e.g. "5.2." is invalid)
  DESystemSemanticVersionModelErrorReasonInvalidComponentCount,

  /// The initial string contained non numeric values (e.g. "5.2.X" is invalid)
  DESystemSemanticVersionModelErrorReasonNonNumericValues,

  /// The initial string contain negative values (e.g. "5.2.-4" is invalid)
  DESystemSemanticVersionModelErrorReasonNegativeValues
};

- (instancetype)withVersionMajor:(NSUInteger)versionMajor;
- (instancetype)withVersionMinor:(NSUInteger)versionMinor;
- (instancetype)withVersionRevision:(NSUInteger)versionRevision;

/**
 * @abstract Convenience initializer for strings
 *
 * @discussion Attempts to initialize a version model from a string
 * The string is expected to be in valid semantic version form (X.Y.Z)
 * If the string is invalid, this will return nil and fil the @c error argument
 * with an appropriate description.
 *
 * The string must have three non-negative numbers separated by periods. No more, no less.
 * For example, @c 0.4.6 and @c 1.0.5 are both valid.
 * @c -2.5.-9 and @c 4.?.X.Q.R are not valid
 *
 * @param versionString String representation of a semantic version
 * @param strict Whether components of the version can be implied to be zero or must be present.
 *               For example, not strict allows @c 1.1 to imply @c 1.1.0 .
 * @param error Optional error that will be filled if this function returns nil
 *
 * @return A valid semantic version model, or nil if one could not be constructed from the version string. In which case, the @c error argument will be filled.
 */
+ (nullable instancetype)fromVersionString:(NSString *)versionString
                                    strict:(BOOL)strict
                                 withError:(NSError *_Nullable *_Nullable)error;

/// Same as above, but strict is implied.
+ (nullable instancetype)fromVersionString:(NSString *)versionString withError:(NSError *_Nullable *_Nullable)error;

/**
 * @abstract Convenience initializer for strings, but with comparison
 *
 * @discussion Attempts to initialize a version model from a string.
 * Similarly to @c fromVersionString:withError this function expects a valid
 * semantic version string. However, the version string must be greater than or equal
 * to some other version.
 * This function is expected to be used for the Component System Library Publishing wizard flow.
 *
 * @param versionString String representation of a semantic version
 * @param otherVersionToCompareWith Self descriptive. If this argument is null, there is no comparison. The function returns the valid version model
 * @param userFacingErrorMessage Optional string that will be filled if this function returns nil
 *
 * @return A valid semantic version model, or nil if one could not be constructed from the version string or if the comparison with @c otherVersionToCompareWith fails. In which case, the @c userFacingErrorMessage argument will be filled with a user-friendly string.
 */
+ (nullable instancetype)newVersionFromString:(NSString *)versionString
                mustBeGreaterOrEqualToVersion:(nullable DESystemSemanticVersionModel *)otherVersionToCompareWith
              localizedUserFacingErrorMessage:(NSString *_Nullable *_Nullable)userFacingErrorMessage;

/// Compares two versions, and returns the result
- (NSComparisonResult)compare:(DESystemSemanticVersionModel *)otherVersionModel;

/**
 * @abstract Converts the model to a string
 *
 * @discussion Converts the model a string representation in the format of "X.Y.Z"
 * where X is the version major, Y is the version minor and Z is the version revision
 */
- (NSString *)toString;

@end

NS_ASSUME_NONNULL_END
