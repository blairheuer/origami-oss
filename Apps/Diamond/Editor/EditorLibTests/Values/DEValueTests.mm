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

#import <XCTest/XCTest.h>

#import <Model/DEPatchIndexPathModel.h>
#import <Model/DEPathModel.h>
#import <Model/DETextAttributesModel.h>
#import <Model/DEValue.h>
#import <Model/DEValue+WireDefs.h>
#import <diamond/core/didentifier_component_mapping.h>
#import <diamond/foundation/PatchIndexPath.h>
#import <diamond/foundation/path.h>
#import <diamond/foundation/spacing_generated.h>
#import <diamond/foundation/text_attributes.h>
#import <diamond/foundation/types.h>

@interface DEValueTests : XCTestCase
@end

const static DEIdentifier kValidID = 1234567890;
const static DEIdentifier kValidChildID = 9876543210;

@implementation DEValueTests

- (void)test_type
{
  XCTAssertEqual(self.floatValue.type, DEValueType::FLOAT);
  XCTAssertEqual(self.floatValueWholes.type, DEValueType::FLOAT);
  XCTAssertEqual(self.floatValueEmpty.type, DEValueType::FLOAT);
  XCTAssertEqual(self.floatVec2Value.type, DEValueType::VEC2);
  XCTAssertEqual(self.floatVec2ValueWholes.type, DEValueType::VEC2);
  XCTAssertEqual(self.floatVec2ValueEmpty.type, DEValueType::VEC2);
  XCTAssertEqual(self.floatVec3Value.type, DEValueType::VEC3);
  XCTAssertEqual(self.floatVec3ValueWholes.type, DEValueType::VEC3);
  XCTAssertEqual(self.floatVec3ValueEmpty.type, DEValueType::VEC3);
  XCTAssertEqual(self.floatVec4Value.type, DEValueType::VEC4);
  XCTAssertEqual(self.floatVec4ValueWholes.type, DEValueType::VEC4);
  XCTAssertEqual(self.floatVec4ValueEmpty.type, DEValueType::VEC4);
  XCTAssertEqual(self.integerValue.type, DEValueType::INTEGER);
  XCTAssertEqual(self.integerValueEmpty.type, DEValueType::INTEGER);
  XCTAssertEqual(self.boolValueTrue.type, DEValueType::BOOLEAN);
  XCTAssertEqual(self.boolValueFalse.type, DEValueType::BOOLEAN);
  XCTAssertEqual(self.imageValue.type, DEValueType::IMAGE);
  XCTAssertEqual(self.imageValueEmpty.type, DEValueType::IMAGE);
  XCTAssertEqual(self.videoValue.type, DEValueType::VIDEO);
  XCTAssertEqual(self.videoValueEmpty.type, DEValueType::VIDEO);
  XCTAssertEqual(self.soundValue.type, DEValueType::SOUND);
  XCTAssertEqual(self.soundValueEmpty.type, DEValueType::SOUND);
  XCTAssertEqual(self.dataFileValue.type, DEValueType::DATAFILE);
  XCTAssertEqual(self.dataFileValueEmpty.type, DEValueType::DATAFILE);
  XCTAssertEqual(self.scriptValue.type, DEValueType::SCRIPT);
  XCTAssertEqual(self.scriptValueEmpty.type, DEValueType::SCRIPT);
  XCTAssertEqual(self.keyframeValue.type, DEValueType::KEYFRAMES);
  XCTAssertEqual(self.keyframeValueEmpty.type, DEValueType::KEYFRAMES);
  XCTAssertEqual(self.photoLibraryAssetValue.type, DEValueType::PHOTO_LIBRARY_ASSET);
  XCTAssertEqual(self.photoLibraryAssetValueEmpty.type, DEValueType::PHOTO_LIBRARY_ASSET);
  XCTAssertEqual(self.sparkEffectValue.type, DEValueType::SPARK_EFFECT);
  XCTAssertEqual(self.sparkEffectValueEmpty.type, DEValueType::SPARK_EFFECT);
  XCTAssertEqual(self.lottieAnimationValue.type, DEValueType::LOTTIE_ANIMATION);
  XCTAssertEqual(self.lottieAnimationValueEmpty.type, DEValueType::LOTTIE_ANIMATION);
  XCTAssertEqual(self.stringValue.type, DEValueType::STRING);
  XCTAssertEqual(self.stringValueEmpty.type, DEValueType::STRING);
  XCTAssertEqual(self.stringValueNumberZero.type, DEValueType::STRING);
  XCTAssertEqual(self.stringValueNumberOne.type, DEValueType::STRING);
  XCTAssertEqual(self.stringValueTenPercent.type, DEValueType::STRING);
  XCTAssertEqual(self.stringValuePercentSignOnly.type, DEValueType::STRING);
  XCTAssertEqual(self.pathValue.type, DEValueType::PATH);
  XCTAssertEqual(self.pathValueEmpty.type, DEValueType::PATH);
  XCTAssertEqual(self.patchIndexPathValue.type, DEValueType::PATCH_INDEX_PATH);
  XCTAssertEqual(self.patchIndexPathValueWithChild.type, DEValueType::PATCH_INDEX_PATH);
  XCTAssertEqual(self.patchIndexPathValueEmpty.type, DEValueType::PATCH_INDEX_PATH);
  XCTAssertEqual(self.textAttributesValue.type, DEValueType::TEXT_ATTRIBUTES);
  XCTAssertEqual(self.textAttributesValueEmpty.type, DEValueType::TEXT_ATTRIBUTES);
  XCTAssertEqual(self.dimensionValue.type, DEValueType::DIMENSION);
  XCTAssertEqual(self.dimensionValueWholes.type, DEValueType::DIMENSION);
  XCTAssertEqual(self.dimensionValueEmpty.type, DEValueType::DIMENSION);
  XCTAssertEqual(self.dimensionVec2Value.type, DEValueType::DIMENSION_VEC2);
  XCTAssertEqual(self.dimensionVec2ValueWholes.type, DEValueType::DIMENSION_VEC2);
  XCTAssertEqual(self.dimensionVec2ValueEmpty.type, DEValueType::DIMENSION_VEC2);
  XCTAssertEqual(self.spacingValue.type, DEValueType::SPACING);
  XCTAssertEqual(self.spacingValueWholes.type, DEValueType::SPACING);
  XCTAssertEqual(self.spacingValueEmpty.type, DEValueType::SPACING);
  XCTAssertEqual(self.spacingVec2Value.type, DEValueType::SPACING_VEC2);
  XCTAssertEqual(self.spacingVec2ValueWholes.type, DEValueType::SPACING_VEC2);
  XCTAssertEqual(self.spacingVec2ValueEmpty.type, DEValueType::SPACING_VEC2);
  XCTAssertEqual(self.unstructuredValueDictionary.type, DEValueType::UNSTRUCTURED);
  XCTAssertEqual(self.unstructuredValueDictionaryEmpty.type, DEValueType::UNSTRUCTURED);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZW.type, DEValueType::UNSTRUCTURED);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZWWholes.type, DEValueType::UNSTRUCTURED);
  XCTAssertEqual(self.unstructuredValueArray.type, DEValueType::UNSTRUCTURED);
  XCTAssertEqual(self.unstructuredValueArrayEmpty.type, DEValueType::UNSTRUCTURED);
  XCTAssertEqual(self.unstructuredValueArrayNumbers.type, DEValueType::UNSTRUCTURED);
  XCTAssertEqual(self.unstructuredValueArrayNumbersWholes.type, DEValueType::UNSTRUCTURED);
  XCTAssertEqual(self.unstructuredValueNumberFloat.type, DEValueType::UNSTRUCTURED);
  XCTAssertEqual(self.unstructuredValueNumberFloatWholes.type, DEValueType::UNSTRUCTURED);
  XCTAssertEqual(self.unstructuredValueNumberInteger.type, DEValueType::UNSTRUCTURED);
  XCTAssertEqual(self.unstructuredValueNumberEmpty.type, DEValueType::UNSTRUCTURED);
  XCTAssertEqual(self.unstructuredValueString.type, DEValueType::UNSTRUCTURED);
  XCTAssertEqual(self.unstructuredValueStringFloat.type, DEValueType::UNSTRUCTURED);
  XCTAssertEqual(self.unstructuredValueStringFloatWholes.type, DEValueType::UNSTRUCTURED);
  XCTAssertEqual(self.unstructuredValueStringInteger.type, DEValueType::UNSTRUCTURED);
  XCTAssertEqual(self.unstructuredValueStringEmpty.type, DEValueType::UNSTRUCTURED);
  XCTAssertEqual(self.unstructuredValueNull.type, DEValueType::UNSTRUCTURED);
}

- (void)test_floatValue
{
  XCTAssertEqual(self.floatValue.floatValue, 0.1);
  XCTAssertEqual(self.floatValueWholes.floatValue, 1.0);
  XCTAssertEqual(self.floatValueEmpty.floatValue, 0.0);
  XCTAssertEqual(self.floatVec2Value.floatValue, 0.1);
  XCTAssertEqual(self.floatVec2ValueWholes.floatValue, 1.0);
  XCTAssertEqual(self.floatVec2ValueEmpty.floatValue, 0.0);
  XCTAssertEqual(self.floatVec3Value.floatValue, 0.1);
  XCTAssertEqual(self.floatVec3ValueWholes.floatValue, 1.0);
  XCTAssertEqual(self.floatVec3ValueEmpty.floatValue, 0.0);
  XCTAssertEqual(self.floatVec4Value.floatValue, 0.1);
  XCTAssertEqual(self.floatVec4ValueWholes.floatValue, 1.0);
  XCTAssertEqual(self.floatVec4ValueEmpty.floatValue, 0.0);
  XCTAssertEqual(self.integerValue.floatValue, 1.0);
  XCTAssertEqual(self.integerValueEmpty.floatValue, 0.0);
  XCTAssertEqual(self.boolValueTrue.floatValue, 1.0);
  XCTAssertEqual(self.boolValueFalse.floatValue, 0.0);
  XCTAssertEqual(self.imageValue.floatValue, 1.0);
  XCTAssertEqual(self.imageValueEmpty.floatValue, 0.0);
  XCTAssertEqual(self.videoValue.floatValue, 1.0);
  XCTAssertEqual(self.videoValueEmpty.floatValue, 0.0);
  XCTAssertEqual(self.soundValue.floatValue, 1.0);
  XCTAssertEqual(self.soundValueEmpty.floatValue, 0.0);
  XCTAssertEqual(self.dataFileValue.floatValue, 1.0);
  XCTAssertEqual(self.dataFileValueEmpty.floatValue, 0.0);
  XCTAssertEqual(self.scriptValue.floatValue, 1.0);
  XCTAssertEqual(self.scriptValueEmpty.floatValue, 0.0);
  XCTAssertEqual(self.keyframeValue.floatValue, 1.0);
  XCTAssertEqual(self.keyframeValueEmpty.floatValue, 0.0);
  XCTAssertEqual(self.photoLibraryAssetValue.floatValue, 1.0);
  XCTAssertEqual(self.photoLibraryAssetValueEmpty.floatValue, 0.0);
  XCTAssertEqual(self.sparkEffectValue.floatValue, 1.0);
  XCTAssertEqual(self.sparkEffectValueEmpty.floatValue, 0.0);
  XCTAssertEqual(self.lottieAnimationValue.floatValue, 1.0);
  XCTAssertEqual(self.lottieAnimationValueEmpty.floatValue, 0.0);
  XCTAssertEqual(self.stringValue.floatValue, 1.0);
  XCTAssertEqual(self.stringValueEmpty.floatValue, 0.0);
  XCTAssertEqual(self.stringValueNumberZero.floatValue, 0.0);
  XCTAssertEqual(self.stringValueNumberOne.floatValue, 1.0);
  XCTAssertEqual(self.stringValueTenPercent.floatValue, 0.1);
  XCTAssertEqual(self.stringValuePercentSignOnly.floatValue, 1.0);
  XCTAssertEqual(self.pathValue.floatValue, 1.0);
  XCTAssertEqual(self.pathValueEmpty.floatValue, 0.0);
  XCTAssertEqual(self.patchIndexPathValue.floatValue, 1.0);
  XCTAssertEqual(self.patchIndexPathValueWithChild.floatValue, 1.0);
  XCTAssertEqual(self.patchIndexPathValueEmpty.floatValue, 0.0);
  XCTAssertEqual(self.textAttributesValue.floatValue, 1.0);
  XCTAssertEqual(self.textAttributesValueEmpty.floatValue, 0.0);
  XCTAssertEqual(self.dimensionValue.floatValue, 0.1);
  XCTAssertEqual(self.dimensionValueWholes.floatValue, 1.0);
  XCTAssertEqual(self.dimensionValueEmpty.floatValue, 0.0);
  XCTAssertEqual(self.dimensionVec2Value.floatValue, 0.1);
  XCTAssertEqual(self.dimensionVec2ValueWholes.floatValue, 1.0);
  XCTAssertEqual(self.dimensionVec2ValueEmpty.floatValue, 0.0);
  XCTAssertEqual(self.spacingValue.floatValue, 0.1);
  XCTAssertEqual(self.spacingValueWholes.floatValue, 1.0);
  XCTAssertEqual(self.spacingValueEmpty.floatValue, 0.0);
  XCTAssertEqual(self.spacingVec2Value.floatValue, 0.1);
  XCTAssertEqual(self.spacingVec2ValueWholes.floatValue, 1.0);
  XCTAssertEqual(self.spacingVec2ValueEmpty.floatValue, 0.0);
  XCTAssertEqual(self.unstructuredValueDictionary.floatValue, 0.0);
  XCTAssertEqual(self.unstructuredValueDictionaryEmpty.floatValue, 0.0);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZW.floatValue, 0.0); // NOTE: Oddly zero and not 0.1 like vectors
  XCTAssertEqual(self.unstructuredValueDictionaryXYZWWholes.floatValue,
                 0.0); // NOTE: Oddly zero and not 1.0 like vectors
  XCTAssertEqual(self.unstructuredValueArray.floatValue, 0.0);
  XCTAssertEqual(self.unstructuredValueArrayEmpty.floatValue, 0.0);
  XCTAssertEqual(self.unstructuredValueArrayNumbers.floatValue, 0.0); // NOTE: Oddly zero and not 0.1 like vectors
  XCTAssertEqual(self.unstructuredValueArrayNumbersWholes.floatValue, 0.0); // NOTE: Oddly zero and not 1.0 like vectors
  XCTAssertEqual(self.unstructuredValueNumberFloat.floatValue, 0.1);
  XCTAssertEqual(self.unstructuredValueNumberFloatWholes.floatValue, 1.0);
  XCTAssertEqual(self.unstructuredValueNumberInteger.floatValue, 1.0);
  XCTAssertEqual(self.unstructuredValueNumberEmpty.floatValue, 0.0);
  XCTAssertEqual(self.unstructuredValueString.floatValue, 1.0);
  XCTAssertEqual(self.unstructuredValueStringFloat.floatValue, 0.1);
  XCTAssertEqual(self.unstructuredValueStringFloatWholes.floatValue, 1.0);
  XCTAssertEqual(self.unstructuredValueStringInteger.floatValue, 1.0);
  XCTAssertEqual(self.unstructuredValueStringEmpty.floatValue, 0.0);
  XCTAssertEqual(self.unstructuredValueNull.floatValue, 0.0);
}

- (void)test_floatVec2Value
{
  const DEFloatVec2 zeros {0., 0.};
  const DEFloatVec2 ones {1., 1.};
  const DEFloatVec2 floatFilledUp {0.1, 0.1};
  const DEFloatVec2 floatFilledDown {0.1, 0.2};
  const DEFloatVec2 floatFilledDownWholes {1.0, 2.0};
  const DEFloatVec2 floatFilledUpWholes {1.0, 1.0};
  const DEFloatVec2 floatFilledupPercentage {0.1, 0.1};

  XCTAssertEqual(self.floatValue.floatVec2Value, floatFilledUp);
  XCTAssertEqual(self.floatValueWholes.floatVec2Value, floatFilledUpWholes);
  XCTAssertEqual(self.floatValueEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.floatVec2Value.floatVec2Value, floatFilledDown);
  XCTAssertEqual(self.floatVec2ValueWholes.floatVec2Value, floatFilledDownWholes);
  XCTAssertEqual(self.floatVec2ValueEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.floatVec3Value.floatVec2Value, floatFilledDown);
  XCTAssertEqual(self.floatVec3ValueWholes.floatVec2Value, floatFilledDownWholes);
  XCTAssertEqual(self.floatVec3ValueEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.floatVec4Value.floatVec2Value, floatFilledDown);
  XCTAssertEqual(self.floatVec4ValueWholes.floatVec2Value, floatFilledDownWholes);
  XCTAssertEqual(self.floatVec4ValueEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.integerValue.floatVec2Value, ones);
  XCTAssertEqual(self.integerValueEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.boolValueTrue.floatVec2Value, ones);
  XCTAssertEqual(self.boolValueFalse.floatVec2Value, zeros);
  XCTAssertEqual(self.imageValue.floatVec2Value, zeros);
  XCTAssertEqual(self.imageValueEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.videoValue.floatVec2Value, zeros);
  XCTAssertEqual(self.videoValueEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.soundValue.floatVec2Value, zeros);
  XCTAssertEqual(self.soundValueEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.dataFileValue.floatVec2Value, zeros);
  XCTAssertEqual(self.dataFileValueEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.scriptValue.floatVec2Value, zeros);
  XCTAssertEqual(self.scriptValueEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.keyframeValue.floatVec2Value, zeros);
  XCTAssertEqual(self.keyframeValueEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.photoLibraryAssetValue.floatVec2Value, zeros);
  XCTAssertEqual(self.photoLibraryAssetValueEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.sparkEffectValue.floatVec2Value, zeros);
  XCTAssertEqual(self.sparkEffectValueEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.lottieAnimationValue.floatVec2Value, zeros);
  XCTAssertEqual(self.lottieAnimationValueEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.stringValue.floatVec2Value, ones);
  XCTAssertEqual(self.stringValueNumberZero.floatVec2Value, zeros);
  XCTAssertEqual(self.stringValueNumberOne.floatVec2Value, ones);
  XCTAssertEqual(self.stringValueTenPercent.floatVec2Value, floatFilledupPercentage);
  XCTAssertEqual(self.stringValuePercentSignOnly.floatVec2Value, ones);
  XCTAssertEqual(self.stringValueEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.pathValue.floatVec2Value, zeros);
  XCTAssertEqual(self.pathValueEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.patchIndexPathValue.floatVec2Value, zeros);
  XCTAssertEqual(self.patchIndexPathValueWithChild.floatVec2Value, zeros);
  XCTAssertEqual(self.patchIndexPathValueEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.textAttributesValue.floatVec2Value, zeros);
  XCTAssertEqual(self.textAttributesValueEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.dimensionValue.floatVec2Value, floatFilledUp);
  XCTAssertEqual(self.dimensionValueWholes.floatVec2Value, floatFilledUpWholes);
  XCTAssertEqual(self.dimensionValueEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.dimensionVec2Value.floatVec2Value, floatFilledDown);
  XCTAssertEqual(self.dimensionVec2ValueWholes.floatVec2Value, floatFilledDownWholes);
  XCTAssertEqual(self.dimensionVec2ValueEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.spacingValue.floatVec2Value, floatFilledUp);
  XCTAssertEqual(self.spacingValueWholes.floatVec2Value, floatFilledUpWholes);
  XCTAssertEqual(self.spacingValueEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.spacingVec2Value.floatVec2Value, floatFilledDown);
  XCTAssertEqual(self.spacingVec2ValueWholes.floatVec2Value, floatFilledDownWholes);
  XCTAssertEqual(self.spacingVec2ValueEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.unstructuredValueDictionary.floatVec2Value, zeros);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZW.floatVec2Value, floatFilledDown);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZWWholes.floatVec2Value, floatFilledDownWholes);
  XCTAssertEqual(self.unstructuredValueDictionaryEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.unstructuredValueArray.floatVec2Value, ones);
  XCTAssertEqual(self.unstructuredValueArrayNumbers.floatVec2Value, floatFilledDown);
  XCTAssertEqual(self.unstructuredValueArrayNumbersWholes.floatVec2Value, floatFilledDownWholes);
  XCTAssertEqual(self.unstructuredValueArrayEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.unstructuredValueNumberFloat.floatVec2Value, floatFilledUp);
  XCTAssertEqual(self.unstructuredValueNumberFloatWholes.floatVec2Value, floatFilledUpWholes);
  XCTAssertEqual(self.unstructuredValueNumberInteger.floatVec2Value, ones);
  XCTAssertEqual(self.unstructuredValueNumberEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.unstructuredValueString.floatVec2Value, ones);
  XCTAssertEqual(self.unstructuredValueStringFloat.floatVec2Value, floatFilledUp);
  XCTAssertEqual(self.unstructuredValueStringFloatWholes.floatVec2Value, floatFilledUpWholes);
  XCTAssertEqual(self.unstructuredValueStringInteger.floatVec2Value, ones);
  XCTAssertEqual(self.unstructuredValueStringEmpty.floatVec2Value, zeros);
  XCTAssertEqual(self.unstructuredValueNull.floatVec2Value, zeros);
}

- (void)test_floatVec3Value
{
  const DEFloatVec3 zeros {0., 0., 0.};
  const DEFloatVec3 ones {1., 1., 1.};
  const DEFloatVec3 floatFilledUp {0.1, 0.1, 0.1};
  const DEFloatVec3 floatFilledDown {0.1, 0.2, 0.3};
  const DEFloatVec3 floatFilledDownTwo {0.1, 0.2, 0.0};
  const DEFloatVec3 floatFilledUpWholes {1.0, 1.0, 1.0};
  const DEFloatVec3 floatFilledDownWholes {1.0, 2.0, 3.0};
  const DEFloatVec3 floatFilledDownTwoWholes {1.0, 2.0, 0.0};

  XCTAssertEqual(self.floatValue.floatVec3Value, floatFilledUp);
  XCTAssertEqual(self.floatValueWholes.floatVec3Value, floatFilledUpWholes);
  XCTAssertEqual(self.floatValueEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.floatVec2Value.floatVec3Value, floatFilledDownTwo);
  XCTAssertEqual(self.floatVec2ValueWholes.floatVec3Value, floatFilledDownTwoWholes);
  XCTAssertEqual(self.floatVec2ValueEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.floatVec3Value.floatVec3Value, floatFilledDown);
  XCTAssertEqual(self.floatVec3ValueWholes.floatVec3Value, floatFilledDownWholes);
  XCTAssertEqual(self.floatVec3ValueEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.floatVec4Value.floatVec3Value, floatFilledDown);
  XCTAssertEqual(self.floatVec4ValueWholes.floatVec3Value, floatFilledDownWholes);
  XCTAssertEqual(self.floatVec4ValueEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.integerValue.floatVec3Value, ones);
  XCTAssertEqual(self.integerValueEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.boolValueTrue.floatVec3Value, ones);
  XCTAssertEqual(self.boolValueFalse.floatVec3Value, zeros);
  XCTAssertEqual(self.imageValue.floatVec3Value, zeros);
  XCTAssertEqual(self.imageValueEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.videoValue.floatVec3Value, zeros);
  XCTAssertEqual(self.videoValueEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.soundValue.floatVec3Value, zeros);
  XCTAssertEqual(self.soundValueEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.dataFileValue.floatVec3Value, zeros);
  XCTAssertEqual(self.dataFileValueEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.scriptValue.floatVec3Value, zeros);
  XCTAssertEqual(self.scriptValueEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.keyframeValue.floatVec3Value, zeros);
  XCTAssertEqual(self.keyframeValueEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.photoLibraryAssetValue.floatVec3Value, zeros);
  XCTAssertEqual(self.photoLibraryAssetValueEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.sparkEffectValue.floatVec3Value, zeros);
  XCTAssertEqual(self.sparkEffectValueEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.lottieAnimationValue.floatVec3Value, zeros);
  XCTAssertEqual(self.lottieAnimationValueEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.stringValue.floatVec3Value, ones);
  XCTAssertEqual(self.stringValueNumberZero.floatVec3Value, zeros);
  XCTAssertEqual(self.stringValueNumberOne.floatVec3Value, ones);
  XCTAssertEqual(self.stringValueTenPercent.floatVec3Value, floatFilledUp);
  XCTAssertEqual(self.stringValuePercentSignOnly.floatVec3Value, ones);
  XCTAssertEqual(self.stringValueEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.pathValue.floatVec3Value, zeros);
  XCTAssertEqual(self.pathValueEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.patchIndexPathValue.floatVec3Value, zeros);
  XCTAssertEqual(self.patchIndexPathValueWithChild.floatVec3Value, zeros);
  XCTAssertEqual(self.patchIndexPathValueEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.textAttributesValue.floatVec3Value, zeros);
  XCTAssertEqual(self.textAttributesValueEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.dimensionValue.floatVec3Value, floatFilledUp);
  XCTAssertEqual(self.dimensionValueWholes.floatVec3Value, floatFilledUpWholes);
  XCTAssertEqual(self.dimensionValueEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.dimensionVec2Value.floatVec3Value, floatFilledDownTwo);
  XCTAssertEqual(self.dimensionVec2ValueWholes.floatVec3Value, floatFilledDownTwoWholes);
  XCTAssertEqual(self.dimensionVec2ValueEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.spacingValue.floatVec3Value, floatFilledUp);
  XCTAssertEqual(self.spacingValueWholes.floatVec3Value, floatFilledUpWholes);
  XCTAssertEqual(self.spacingValueEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.spacingVec2Value.floatVec3Value, floatFilledDownTwo);
  XCTAssertEqual(self.spacingVec2ValueWholes.floatVec3Value, floatFilledDownTwoWholes);
  XCTAssertEqual(self.spacingVec2ValueEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.unstructuredValueDictionary.floatVec3Value, zeros);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZW.floatVec3Value, floatFilledDown);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZWWholes.floatVec3Value, floatFilledDownWholes);
  XCTAssertEqual(self.unstructuredValueDictionaryEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.unstructuredValueArray.floatVec3Value, ones);
  XCTAssertEqual(self.unstructuredValueArrayNumbers.floatVec3Value, floatFilledDown);
  XCTAssertEqual(self.unstructuredValueArrayNumbersWholes.floatVec3Value, floatFilledDownWholes);
  XCTAssertEqual(self.unstructuredValueArrayEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.unstructuredValueNumberFloat.floatVec3Value, floatFilledUp);
  XCTAssertEqual(self.unstructuredValueNumberFloatWholes.floatVec3Value, floatFilledUpWholes);
  XCTAssertEqual(self.unstructuredValueNumberInteger.floatVec3Value, ones);
  XCTAssertEqual(self.unstructuredValueNumberEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.unstructuredValueString.floatVec3Value, ones);
  XCTAssertEqual(self.unstructuredValueStringEmpty.floatVec3Value, zeros);
  XCTAssertEqual(self.unstructuredValueStringFloat.floatVec3Value, floatFilledUp);
  XCTAssertEqual(self.unstructuredValueStringFloatWholes.floatVec3Value, floatFilledUpWholes);
  XCTAssertEqual(self.unstructuredValueStringInteger.floatVec3Value, ones);
  XCTAssertEqual(self.unstructuredValueNull.floatVec3Value, zeros);
}

- (void)test_floatVec4Value
{
  const DEFloatVec4 zeros {0., 0., 0., 0.};
  const DEFloatVec4 ones {1., 1., 1., 1.};
  const DEFloatVec4 floatFilledUp {0.1, 0.1, 0.1, 0.1};
  const DEFloatVec4 floatFilledDown {0.1, 0.2, 0.3, 0.4};
  const DEFloatVec4 floatFilledDownTwo {0.1, 0.2, 0.0, 0.0};
  const DEFloatVec4 floatFilledDownThree {0.1, 0.2, 0.3, 0.0};
  const DEFloatVec4 floatFilledUpWholes {1.0, 1.0, 1.0, 1.0};
  const DEFloatVec4 floatFilledUpWholesThree {1.0, 1.0, 1.0, 0.0};
  const DEFloatVec4 floatFilledDownWholes {1.0, 2.0, 3.0, 4.0};
  const DEFloatVec4 floatFilledDownTwoWholes {1.0, 2.0, 0.0, 0.0};
  const DEFloatVec4 floatFilledDownThreeWholes {1.0, 2.0, 3.0, 0.0};

  XCTAssertEqual(self.floatValue.floatVec4Value, floatFilledUp);
  XCTAssertEqual(self.floatValueWholes.floatVec4Value, floatFilledUpWholes);
  XCTAssertEqual(self.floatValueEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.floatVec2Value.floatVec4Value, floatFilledDownTwo);
  XCTAssertEqual(self.floatVec2ValueWholes.floatVec4Value, floatFilledDownTwoWholes);
  XCTAssertEqual(self.floatVec2ValueEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.floatVec3Value.floatVec4Value, floatFilledDownThree);
  XCTAssertEqual(self.floatVec3ValueWholes.floatVec4Value, floatFilledDownThreeWholes);
  XCTAssertEqual(self.floatVec3ValueEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.floatVec4Value.floatVec4Value, floatFilledDown);
  XCTAssertEqual(self.floatVec4ValueWholes.floatVec4Value, floatFilledDownWholes);
  XCTAssertEqual(self.floatVec4ValueEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.integerValue.floatVec4Value, ones);
  XCTAssertEqual(self.integerValueEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.boolValueTrue.floatVec4Value, ones);
  XCTAssertEqual(self.boolValueFalse.floatVec4Value, zeros);
  XCTAssertEqual(self.imageValue.floatVec4Value, zeros);
  XCTAssertEqual(self.imageValueEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.videoValue.floatVec4Value, zeros);
  XCTAssertEqual(self.videoValueEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.soundValue.floatVec4Value, zeros);
  XCTAssertEqual(self.soundValueEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.dataFileValue.floatVec4Value, zeros);
  XCTAssertEqual(self.dataFileValueEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.scriptValue.floatVec4Value, zeros);
  XCTAssertEqual(self.scriptValueEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.keyframeValue.floatVec4Value, zeros);
  XCTAssertEqual(self.keyframeValueEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.photoLibraryAssetValue.floatVec4Value, zeros);
  XCTAssertEqual(self.photoLibraryAssetValueEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.sparkEffectValue.floatVec4Value, zeros);
  XCTAssertEqual(self.sparkEffectValueEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.lottieAnimationValue.floatVec4Value, zeros);
  XCTAssertEqual(self.lottieAnimationValueEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.stringValue.floatVec4Value, ones);
  XCTAssertEqual(self.stringValueNumberZero.floatVec4Value, zeros);
  XCTAssertEqual(self.stringValueNumberOne.floatVec4Value, ones);
  XCTAssertEqual(self.stringValueTenPercent.floatVec4Value, floatFilledUp);
  XCTAssertEqual(self.stringValuePercentSignOnly.floatVec4Value, ones);
  XCTAssertEqual(self.stringValueEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.pathValue.floatVec4Value, zeros);
  XCTAssertEqual(self.pathValueEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.patchIndexPathValue.floatVec4Value, zeros);
  XCTAssertEqual(self.patchIndexPathValueWithChild.floatVec4Value, zeros);
  XCTAssertEqual(self.patchIndexPathValueEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.textAttributesValue.floatVec4Value, zeros);
  XCTAssertEqual(self.textAttributesValueEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.dimensionValue.floatVec4Value, floatFilledUp);
  XCTAssertEqual(self.dimensionValueWholes.floatVec4Value, floatFilledUpWholes);
  XCTAssertEqual(self.dimensionValueEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.dimensionVec2Value.floatVec4Value, floatFilledDownTwo);
  XCTAssertEqual(self.dimensionVec2ValueWholes.floatVec4Value, floatFilledDownTwoWholes);
  XCTAssertEqual(self.dimensionVec2ValueEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.spacingValue.floatVec4Value, floatFilledUp);
  XCTAssertEqual(self.spacingValueWholes.floatVec4Value, floatFilledUpWholes);
  XCTAssertEqual(self.spacingValueEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.spacingVec2Value.floatVec4Value, floatFilledDownTwo);
  XCTAssertEqual(self.spacingVec2ValueWholes.floatVec4Value, floatFilledDownTwoWholes);
  XCTAssertEqual(self.spacingVec2ValueEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.unstructuredValueDictionary.floatVec4Value, zeros);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZW.floatVec4Value, floatFilledDown);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZWWholes.floatVec4Value, floatFilledDownWholes);
  XCTAssertEqual(self.unstructuredValueDictionaryEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.unstructuredValueArray.floatVec4Value, floatFilledUpWholesThree);
  XCTAssertEqual(self.unstructuredValueArrayNumbers.floatVec4Value, floatFilledDown);
  XCTAssertEqual(self.unstructuredValueArrayNumbersWholes.floatVec4Value, floatFilledDownWholes);
  XCTAssertEqual(self.unstructuredValueArrayEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.unstructuredValueNumberFloat.floatVec4Value, floatFilledUp);
  XCTAssertEqual(self.unstructuredValueNumberFloatWholes.floatVec4Value, floatFilledUpWholes);
  XCTAssertEqual(self.unstructuredValueNumberInteger.floatVec4Value, ones);
  XCTAssertEqual(self.unstructuredValueNumberEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.unstructuredValueString.floatVec4Value, ones);
  XCTAssertEqual(self.unstructuredValueStringFloat.floatVec4Value, floatFilledUp);
  XCTAssertEqual(self.unstructuredValueStringFloatWholes.floatVec4Value, floatFilledUpWholes);
  XCTAssertEqual(self.unstructuredValueStringInteger.floatVec4Value, ones);
  XCTAssertEqual(self.unstructuredValueStringEmpty.floatVec4Value, zeros);
  XCTAssertEqual(self.unstructuredValueNull.floatVec4Value, zeros);
}

- (void)test_integerValue
{
  XCTAssertEqual(self.floatValue.integerValue, 0);
  XCTAssertEqual(self.floatValueWholes.integerValue, 1);
  XCTAssertEqual(self.floatValueEmpty.integerValue, 0);
  XCTAssertEqual(self.floatVec2Value.integerValue, 0);
  XCTAssertEqual(self.floatVec2ValueWholes.integerValue, 1);
  XCTAssertEqual(self.floatVec2ValueEmpty.integerValue, 0);
  XCTAssertEqual(self.floatVec3Value.integerValue, 0);
  XCTAssertEqual(self.floatVec3ValueWholes.integerValue, 1);
  XCTAssertEqual(self.floatVec3ValueEmpty.integerValue, 0);
  XCTAssertEqual(self.floatVec4Value.integerValue, 0);
  XCTAssertEqual(self.floatVec4ValueWholes.integerValue, 1);
  XCTAssertEqual(self.floatVec4ValueEmpty.integerValue, 0);
  XCTAssertEqual(self.integerValue.integerValue, 1);
  XCTAssertEqual(self.integerValueEmpty.integerValue, 0);
  XCTAssertEqual(self.boolValueTrue.integerValue, 1);
  XCTAssertEqual(self.boolValueFalse.integerValue, 0);
  XCTAssertEqual(self.imageValue.integerValue, 1);
  XCTAssertEqual(self.imageValueEmpty.integerValue, 0);
  XCTAssertEqual(self.videoValue.integerValue, 1);
  XCTAssertEqual(self.videoValueEmpty.integerValue, 0);
  XCTAssertEqual(self.soundValue.integerValue, 1);
  XCTAssertEqual(self.soundValueEmpty.integerValue, 0);
  XCTAssertEqual(self.dataFileValue.integerValue, 1);
  XCTAssertEqual(self.dataFileValueEmpty.integerValue, 0);
  XCTAssertEqual(self.scriptValue.integerValue, 1);
  XCTAssertEqual(self.scriptValueEmpty.integerValue, 0);
  XCTAssertEqual(self.keyframeValue.integerValue, 1);
  XCTAssertEqual(self.keyframeValueEmpty.integerValue, 0);
  XCTAssertEqual(self.photoLibraryAssetValue.integerValue, 1);
  XCTAssertEqual(self.photoLibraryAssetValueEmpty.integerValue, 0);
  XCTAssertEqual(self.sparkEffectValue.integerValue, 1);
  XCTAssertEqual(self.sparkEffectValueEmpty.integerValue, 0);
  XCTAssertEqual(self.lottieAnimationValue.integerValue, 1);
  XCTAssertEqual(self.lottieAnimationValueEmpty.integerValue, 0);
  XCTAssertEqual(self.stringValue.integerValue, 1);
  XCTAssertEqual(self.stringValueEmpty.integerValue, 0);
  XCTAssertEqual(self.stringValueNumberZero.integerValue, 0);
  XCTAssertEqual(self.stringValueNumberOne.integerValue, 1);
  XCTAssertEqual(self.stringValueTenPercent.integerValue, 0);
  XCTAssertEqual(self.stringValuePercentSignOnly.integerValue, 1);
  XCTAssertEqual(self.pathValue.integerValue, 1);
  XCTAssertEqual(self.pathValueEmpty.integerValue, 0);
  XCTAssertEqual(self.patchIndexPathValue.integerValue, 1);
  XCTAssertEqual(self.patchIndexPathValueWithChild.integerValue, 1);
  XCTAssertEqual(self.patchIndexPathValueEmpty.integerValue, 0);
  XCTAssertEqual(self.textAttributesValue.integerValue, 1);
  XCTAssertEqual(self.textAttributesValueEmpty.integerValue, 0);
  XCTAssertEqual(self.dimensionValue.integerValue, 0);
  XCTAssertEqual(self.dimensionValueWholes.integerValue, 1);
  XCTAssertEqual(self.dimensionValueEmpty.integerValue, 0);
  XCTAssertEqual(self.dimensionVec2Value.integerValue, 0);
  XCTAssertEqual(self.dimensionVec2ValueWholes.integerValue, 1);
  XCTAssertEqual(self.dimensionVec2ValueEmpty.integerValue, 0);
  XCTAssertEqual(self.spacingValue.integerValue, 0);
  XCTAssertEqual(self.spacingValueWholes.integerValue, 1);
  XCTAssertEqual(self.spacingValueEmpty.integerValue, 0);
  XCTAssertEqual(self.spacingVec2Value.integerValue, 0);
  XCTAssertEqual(self.spacingVec2ValueWholes.integerValue, 1);
  XCTAssertEqual(self.spacingVec2ValueEmpty.integerValue, 0);
  XCTAssertEqual(self.unstructuredValueDictionary.integerValue, 0);
  XCTAssertEqual(self.unstructuredValueDictionaryEmpty.integerValue, 0);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZW.integerValue, 0);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZWWholes.integerValue, 0); // NOTE: Oddly zero and not 1 like vectors
  XCTAssertEqual(self.unstructuredValueArray.integerValue, 0);
  XCTAssertEqual(self.unstructuredValueArrayEmpty.integerValue, 0);
  XCTAssertEqual(self.unstructuredValueArrayNumbers.integerValue, 0);
  XCTAssertEqual(self.unstructuredValueArrayNumbersWholes.integerValue, 0); // NOTE: Oddly zero and not 1 like vectors
  XCTAssertEqual(self.unstructuredValueNumberFloat.integerValue, 0);
  XCTAssertEqual(self.unstructuredValueNumberFloatWholes.integerValue, 1);
  XCTAssertEqual(self.unstructuredValueNumberInteger.integerValue, 1);
  XCTAssertEqual(self.unstructuredValueNumberEmpty.integerValue, 0);
  XCTAssertEqual(self.unstructuredValueString.integerValue, 1);
  XCTAssertEqual(self.unstructuredValueStringFloat.integerValue, 0);
  XCTAssertEqual(self.unstructuredValueStringFloatWholes.integerValue, 1);
  XCTAssertEqual(self.unstructuredValueStringInteger.integerValue, 1);
  XCTAssertEqual(self.unstructuredValueStringEmpty.integerValue, 0);
  XCTAssertEqual(self.unstructuredValueNull.integerValue, 0);
}

- (void)test_boolValue
{
  XCTAssertEqual(self.floatValue.boolValue, true);
  XCTAssertEqual(self.floatValueWholes.boolValue, true);
  XCTAssertEqual(self.floatValueEmpty.boolValue, false);
  XCTAssertEqual(self.floatVec2Value.boolValue, true);
  XCTAssertEqual(self.floatVec2ValueWholes.boolValue, true);
  XCTAssertEqual(self.floatVec2ValueEmpty.boolValue, false);
  XCTAssertEqual(self.floatVec3Value.boolValue, true);
  XCTAssertEqual(self.floatVec3ValueWholes.boolValue, true);
  XCTAssertEqual(self.floatVec3ValueEmpty.boolValue, false);
  XCTAssertEqual(self.floatVec4Value.boolValue, true);
  XCTAssertEqual(self.floatVec4ValueWholes.boolValue, true);
  XCTAssertEqual(self.floatVec4ValueEmpty.boolValue, false);
  XCTAssertEqual(self.integerValue.boolValue, true);
  XCTAssertEqual(self.integerValueEmpty.boolValue, false);
  XCTAssertEqual(self.boolValueTrue.boolValue, true);
  XCTAssertEqual(self.boolValueFalse.boolValue, false);
  XCTAssertEqual(self.imageValue.boolValue, true);
  XCTAssertEqual(self.imageValueEmpty.boolValue, false);
  XCTAssertEqual(self.videoValue.boolValue, true);
  XCTAssertEqual(self.videoValueEmpty.boolValue, false);
  XCTAssertEqual(self.soundValue.boolValue, true);
  XCTAssertEqual(self.soundValueEmpty.boolValue, false);
  XCTAssertEqual(self.dataFileValue.boolValue, true);
  XCTAssertEqual(self.dataFileValueEmpty.boolValue, false);
  XCTAssertEqual(self.scriptValue.boolValue, true);
  XCTAssertEqual(self.scriptValueEmpty.boolValue, false);
  XCTAssertEqual(self.keyframeValue.boolValue, true);
  XCTAssertEqual(self.keyframeValueEmpty.boolValue, false);
  XCTAssertEqual(self.photoLibraryAssetValue.boolValue, true);
  XCTAssertEqual(self.photoLibraryAssetValueEmpty.boolValue, false);
  XCTAssertEqual(self.sparkEffectValue.boolValue, true);
  XCTAssertEqual(self.sparkEffectValueEmpty.boolValue, false);
  XCTAssertEqual(self.lottieAnimationValue.boolValue, true);
  XCTAssertEqual(self.lottieAnimationValueEmpty.boolValue, false);
  XCTAssertEqual(self.stringValue.boolValue, true);
  XCTAssertEqual(self.stringValueEmpty.boolValue, false);
  XCTAssertEqual(self.stringValueNumberZero.boolValue, true);
  XCTAssertEqual(self.stringValueNumberOne.boolValue, true);
  XCTAssertEqual(self.stringValueTenPercent.boolValue, true);
  XCTAssertEqual(self.stringValuePercentSignOnly.boolValue, true);
  XCTAssertEqual(self.pathValue.boolValue, true);
  XCTAssertEqual(self.pathValueEmpty.boolValue, false);
  XCTAssertEqual(self.patchIndexPathValue.boolValue, true);
  XCTAssertEqual(self.patchIndexPathValueWithChild.boolValue, true);
  XCTAssertEqual(self.patchIndexPathValueEmpty.boolValue, false);
  XCTAssertEqual(self.textAttributesValue.boolValue, true);
  XCTAssertEqual(self.textAttributesValueEmpty.boolValue, false);
  XCTAssertEqual(self.dimensionValue.boolValue, true);
  XCTAssertEqual(self.dimensionValueWholes.boolValue, true);
  XCTAssertEqual(self.dimensionValueEmpty.boolValue, false);
  XCTAssertEqual(self.dimensionVec2Value.boolValue, true);
  XCTAssertEqual(self.dimensionVec2ValueWholes.boolValue, true);
  XCTAssertEqual(self.dimensionVec2ValueEmpty.boolValue, false);
  XCTAssertEqual(self.spacingValue.boolValue, true);
  XCTAssertEqual(self.spacingValueWholes.boolValue, true);
  XCTAssertEqual(self.spacingValueEmpty.boolValue, false);
  XCTAssertEqual(self.spacingVec2Value.boolValue, true);
  XCTAssertEqual(self.spacingVec2ValueWholes.boolValue, true);
  XCTAssertEqual(self.spacingVec2ValueEmpty.boolValue, false);
  XCTAssertEqual(self.unstructuredValueDictionary.boolValue, true);
  XCTAssertEqual(self.unstructuredValueDictionaryEmpty.boolValue, true);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZW.boolValue, true);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZWWholes.boolValue, true);
  XCTAssertEqual(self.unstructuredValueArray.boolValue, true);
  XCTAssertEqual(self.unstructuredValueArrayEmpty.boolValue, true);
  XCTAssertEqual(self.unstructuredValueArrayNumbers.boolValue, true);
  XCTAssertEqual(self.unstructuredValueArrayNumbersWholes.boolValue, true);
  XCTAssertEqual(self.unstructuredValueNumberFloat.boolValue, true);
  XCTAssertEqual(self.unstructuredValueNumberFloatWholes.boolValue, true);
  XCTAssertEqual(self.unstructuredValueNumberInteger.boolValue, true);
  XCTAssertEqual(self.unstructuredValueNumberEmpty.boolValue, false);
  XCTAssertEqual(self.unstructuredValueString.boolValue, true);
  XCTAssertEqual(self.unstructuredValueStringFloat.boolValue, true);
  XCTAssertEqual(self.unstructuredValueStringFloatWholes.boolValue, true);
  XCTAssertEqual(self.unstructuredValueStringInteger.boolValue, true);
  XCTAssertEqual(self.unstructuredValueStringEmpty.boolValue, false);
  XCTAssertEqual(self.unstructuredValueNull.boolValue, false);
}

- (void)test_opaqueValue
{
  const DEIdentifier invalidID = DEOpaqueInvalid;
  // Engine converts numbers to identifiers, so we're going to do that too for correctness.
  // Eventually it would be great for this to not happen in the engine or here.
  const DEIdentifier weirdlyConvertedNumberToID = 1;

  XCTAssertEqual(self.floatValue.opaqueValue, invalidID);
  XCTAssertEqual(self.floatValueWholes.opaqueValue, invalidID);
  XCTAssertEqual(self.floatValueEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.floatVec2Value.opaqueValue, invalidID);
  XCTAssertEqual(self.floatVec2ValueWholes.opaqueValue, invalidID);
  XCTAssertEqual(self.floatVec2ValueEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.floatVec3Value.opaqueValue, invalidID);
  XCTAssertEqual(self.floatVec3ValueWholes.opaqueValue, invalidID);
  XCTAssertEqual(self.floatVec3ValueEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.floatVec4Value.opaqueValue, invalidID);
  XCTAssertEqual(self.floatVec4ValueWholes.opaqueValue, invalidID);
  XCTAssertEqual(self.floatVec4ValueEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.integerValue.opaqueValue, weirdlyConvertedNumberToID);
  XCTAssertEqual(self.integerValueEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.boolValueTrue.opaqueValue, invalidID);
  XCTAssertEqual(self.boolValueFalse.opaqueValue, invalidID);
  XCTAssertEqual(self.imageValue.opaqueValue, kValidID);
  XCTAssertEqual(self.imageValueEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.videoValue.opaqueValue, kValidID);
  XCTAssertEqual(self.videoValueEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.soundValue.opaqueValue, kValidID);
  XCTAssertEqual(self.soundValueEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.dataFileValue.opaqueValue, kValidID);
  XCTAssertEqual(self.dataFileValueEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.scriptValue.opaqueValue, kValidID);
  XCTAssertEqual(self.scriptValueEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.keyframeValue.opaqueValue, kValidID);
  XCTAssertEqual(self.keyframeValueEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.photoLibraryAssetValue.opaqueValue, kValidID);
  XCTAssertEqual(self.photoLibraryAssetValueEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.sparkEffectValue.opaqueValue, kValidID);
  XCTAssertEqual(self.sparkEffectValueEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.lottieAnimationValue.opaqueValue, kValidID);
  XCTAssertEqual(self.lottieAnimationValueEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.stringValue.opaqueValue, invalidID);
  XCTAssertEqual(self.stringValueEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.stringValueNumberZero.opaqueValue, invalidID);
  XCTAssertEqual(self.stringValueNumberOne.opaqueValue, invalidID);
  XCTAssertEqual(self.stringValueTenPercent.opaqueValue, invalidID);
  XCTAssertEqual(self.stringValuePercentSignOnly.opaqueValue, invalidID);
  XCTAssertEqual(self.pathValue.opaqueValue, invalidID);
  XCTAssertEqual(self.pathValueEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.patchIndexPathValue.opaqueValue, invalidID);
  XCTAssertEqual(self.patchIndexPathValueWithChild.opaqueValue, invalidID);
  XCTAssertEqual(self.patchIndexPathValueEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.textAttributesValue.opaqueValue, invalidID);
  XCTAssertEqual(self.textAttributesValueEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.dimensionValue.opaqueValue, invalidID);
  XCTAssertEqual(self.dimensionValueWholes.opaqueValue, invalidID);
  XCTAssertEqual(self.dimensionValueEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.dimensionVec2Value.opaqueValue, invalidID);
  XCTAssertEqual(self.dimensionVec2ValueWholes.opaqueValue, invalidID);
  XCTAssertEqual(self.dimensionVec2ValueEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.spacingValue.opaqueValue, invalidID);
  XCTAssertEqual(self.spacingValueWholes.opaqueValue, invalidID);
  XCTAssertEqual(self.spacingValueEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.spacingVec2Value.opaqueValue, invalidID);
  XCTAssertEqual(self.spacingVec2ValueWholes.opaqueValue, invalidID);
  XCTAssertEqual(self.spacingVec2ValueEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.unstructuredValueDictionary.opaqueValue, invalidID);
  XCTAssertEqual(self.unstructuredValueDictionaryEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZW.opaqueValue, invalidID);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZWWholes.opaqueValue, invalidID);
  XCTAssertEqual(self.unstructuredValueArray.opaqueValue, invalidID);
  XCTAssertEqual(self.unstructuredValueArrayEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.unstructuredValueArrayNumbers.opaqueValue, invalidID);
  XCTAssertEqual(self.unstructuredValueArrayNumbersWholes.opaqueValue, invalidID);
  XCTAssertEqual(self.unstructuredValueNumberFloat.opaqueValue, invalidID);
  XCTAssertEqual(self.unstructuredValueNumberFloatWholes.opaqueValue, weirdlyConvertedNumberToID);
  XCTAssertEqual(self.unstructuredValueNumberInteger.opaqueValue, weirdlyConvertedNumberToID);
  XCTAssertEqual(self.unstructuredValueNumberEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.unstructuredValueString.opaqueValue, invalidID);
  XCTAssertEqual(self.unstructuredValueStringFloat.opaqueValue, invalidID);
  XCTAssertEqual(self.unstructuredValueStringFloatWholes.opaqueValue, invalidID);
  XCTAssertEqual(self.unstructuredValueStringInteger.opaqueValue, invalidID);
  XCTAssertEqual(self.unstructuredValueStringEmpty.opaqueValue, invalidID);
  XCTAssertEqual(self.unstructuredValueNull.opaqueValue, invalidID);
}

- (void)test_identifierValue
{
  const DEIdentifier invalidID = DEIdentifierInvalid;

  XCTAssertEqual(self.floatValue.identifierValue, invalidID);
  XCTAssertEqual(self.floatValueWholes.identifierValue, invalidID);
  XCTAssertEqual(self.floatValueEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.floatVec2Value.identifierValue, invalidID);
  XCTAssertEqual(self.floatVec2ValueWholes.identifierValue, invalidID);
  XCTAssertEqual(self.floatVec2ValueEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.floatVec3Value.identifierValue, invalidID);
  XCTAssertEqual(self.floatVec3ValueWholes.identifierValue, invalidID);
  XCTAssertEqual(self.floatVec3ValueEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.floatVec4Value.identifierValue, invalidID);
  XCTAssertEqual(self.floatVec4ValueWholes.identifierValue, invalidID);
  XCTAssertEqual(self.floatVec4ValueEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.integerValue.identifierValue, invalidID);
  XCTAssertEqual(self.integerValueEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.boolValueTrue.identifierValue, invalidID);
  XCTAssertEqual(self.boolValueFalse.identifierValue, invalidID);
  XCTAssertEqual(self.imageValue.identifierValue, invalidID);
  XCTAssertEqual(self.imageValueEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.videoValue.identifierValue, invalidID);
  XCTAssertEqual(self.videoValueEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.soundValue.identifierValue, invalidID);
  XCTAssertEqual(self.soundValueEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.dataFileValue.identifierValue, invalidID);
  XCTAssertEqual(self.dataFileValueEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.scriptValue.identifierValue, invalidID);
  XCTAssertEqual(self.scriptValueEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.keyframeValue.identifierValue, invalidID);
  XCTAssertEqual(self.keyframeValueEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.photoLibraryAssetValue.identifierValue, invalidID);
  XCTAssertEqual(self.photoLibraryAssetValueEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.sparkEffectValue.identifierValue, invalidID);
  XCTAssertEqual(self.sparkEffectValueEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.lottieAnimationValue.identifierValue, invalidID);
  XCTAssertEqual(self.lottieAnimationValueEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.stringValue.identifierValue, invalidID);
  XCTAssertEqual(self.stringValueEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.stringValueNumberZero.identifierValue, invalidID);
  XCTAssertEqual(self.stringValueNumberOne.identifierValue, invalidID);
  XCTAssertEqual(self.stringValueTenPercent.identifierValue, invalidID);
  XCTAssertEqual(self.stringValuePercentSignOnly.identifierValue, invalidID);
  XCTAssertEqual(self.pathValue.identifierValue, invalidID);
  XCTAssertEqual(self.pathValueEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.patchIndexPathValue.identifierValue, kValidID);
  XCTAssertEqual(self.patchIndexPathValueWithChild.identifierValue, kValidChildID);
  XCTAssertEqual(self.patchIndexPathValueEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.textAttributesValue.identifierValue, invalidID);
  XCTAssertEqual(self.textAttributesValueEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.dimensionValue.identifierValue, invalidID);
  XCTAssertEqual(self.dimensionValueWholes.identifierValue, invalidID);
  XCTAssertEqual(self.dimensionValueEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.dimensionVec2Value.identifierValue, invalidID);
  XCTAssertEqual(self.dimensionVec2ValueWholes.identifierValue, invalidID);
  XCTAssertEqual(self.dimensionVec2ValueEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.spacingValue.identifierValue, invalidID);
  XCTAssertEqual(self.spacingValueWholes.identifierValue, invalidID);
  XCTAssertEqual(self.spacingValueEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.spacingVec2Value.identifierValue, invalidID);
  XCTAssertEqual(self.spacingVec2ValueWholes.identifierValue, invalidID);
  XCTAssertEqual(self.spacingVec2ValueEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.unstructuredValueDictionary.identifierValue, invalidID);
  XCTAssertEqual(self.unstructuredValueDictionaryEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZW.identifierValue, invalidID);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZWWholes.identifierValue, invalidID);
  XCTAssertEqual(self.unstructuredValueArray.identifierValue, invalidID);
  XCTAssertEqual(self.unstructuredValueArrayEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.unstructuredValueArrayNumbers.identifierValue, invalidID);
  XCTAssertEqual(self.unstructuredValueArrayNumbersWholes.identifierValue, invalidID);
  XCTAssertEqual(self.unstructuredValueNumberFloat.identifierValue, invalidID);
  XCTAssertEqual(self.unstructuredValueNumberFloatWholes.identifierValue, 1);
  XCTAssertEqual(self.unstructuredValueNumberInteger.identifierValue, 1);
  XCTAssertEqual(self.unstructuredValueNumberEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.unstructuredValueString.identifierValue, invalidID);
  XCTAssertEqual(self.unstructuredValueStringFloat.identifierValue, invalidID);
  XCTAssertEqual(self.unstructuredValueStringFloatWholes.identifierValue, invalidID);
  XCTAssertEqual(self.unstructuredValueStringInteger.identifierValue, invalidID);
  XCTAssertEqual(self.unstructuredValueStringEmpty.identifierValue, invalidID);
  XCTAssertEqual(self.unstructuredValueNull.identifierValue, invalidID);
}

- (void)test_identifierLegacyValue
{
  const DEIdentifier invalidID = DEIdentifierInvalid;

  XCTAssertEqual(self.floatValue.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.floatValueWholes.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.floatValueEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.floatVec2Value.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.floatVec2ValueWholes.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.floatVec2ValueEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.floatVec3Value.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.floatVec3ValueWholes.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.floatVec3ValueEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.floatVec4Value.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.floatVec4ValueWholes.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.floatVec4ValueEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.integerValue.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.integerValueEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.boolValueTrue.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.boolValueFalse.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.imageValue.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.imageValueEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.videoValue.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.videoValueEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.soundValue.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.soundValueEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.dataFileValue.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.dataFileValueEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.scriptValue.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.scriptValueEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.keyframeValue.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.keyframeValueEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.photoLibraryAssetValue.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.photoLibraryAssetValueEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.sparkEffectValue.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.sparkEffectValueEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.lottieAnimationValue.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.lottieAnimationValueEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.stringValue.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.stringValueEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.stringValueNumberZero.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.stringValueNumberOne.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.stringValueTenPercent.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.stringValuePercentSignOnly.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.pathValue.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.pathValueEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.patchIndexPathValue.identifierLegacyValue, kValidID);
  XCTAssertEqual(self.patchIndexPathValueWithChild.identifierLegacyValue,
                 DIdentifierComponentMapToInstance(kValidID, 0, kValidChildID));
  XCTAssertEqual(self.patchIndexPathValueEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.textAttributesValue.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.textAttributesValueEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.dimensionValue.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.dimensionValueWholes.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.dimensionValueEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.dimensionVec2Value.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.dimensionVec2ValueWholes.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.dimensionVec2ValueEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.spacingValue.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.spacingValueWholes.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.spacingValueEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.spacingVec2Value.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.spacingVec2ValueWholes.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.spacingVec2ValueEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.unstructuredValueDictionary.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.unstructuredValueDictionaryEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZW.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZWWholes.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.unstructuredValueArray.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.unstructuredValueArrayEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.unstructuredValueArrayNumbers.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.unstructuredValueArrayNumbersWholes.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.unstructuredValueNumberFloat.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.unstructuredValueNumberFloatWholes.identifierLegacyValue, 1);
  XCTAssertEqual(self.unstructuredValueNumberInteger.identifierLegacyValue, 1);
  XCTAssertEqual(self.unstructuredValueNumberEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.unstructuredValueString.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.unstructuredValueStringFloat.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.unstructuredValueStringFloatWholes.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.unstructuredValueStringInteger.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.unstructuredValueStringEmpty.identifierLegacyValue, invalidID);
  XCTAssertEqual(self.unstructuredValueNull.identifierLegacyValue, invalidID);
}

- (void)test_dimensionValue
{
  const auto dimension = diamond::engine::DimensionMake(0.1);
  const auto dimensionWhole = diamond::engine::DimensionMake(1.0);
  const auto dimensionEmpty = diamond::engine::Dimension();
  const auto dimensionTenPercent = diamond::engine::DimensionMakePercentage(10.0 / 100.0);

  XCTAssertEqual(self.floatValue.dimensionValue, dimension);
  XCTAssertEqual(self.floatValueWholes.dimensionValue, dimensionWhole);
  XCTAssertEqual(self.floatValueEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.floatVec2Value.dimensionValue, dimension);
  XCTAssertEqual(self.floatVec2ValueWholes.dimensionValue, dimensionWhole);
  XCTAssertEqual(self.floatVec2ValueEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.floatVec3Value.dimensionValue, dimension);
  XCTAssertEqual(self.floatVec3ValueWholes.dimensionValue, dimensionWhole);
  XCTAssertEqual(self.floatVec3ValueEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.floatVec4Value.dimensionValue, dimension);
  XCTAssertEqual(self.floatVec4ValueWholes.dimensionValue, dimensionWhole);
  XCTAssertEqual(self.floatVec4ValueEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.integerValue.dimensionValue, dimensionWhole);
  XCTAssertEqual(self.integerValueEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.boolValueTrue.dimensionValue, dimensionWhole);
  XCTAssertEqual(self.boolValueFalse.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.imageValue.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.imageValueEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.videoValue.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.videoValueEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.soundValue.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.soundValueEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.dataFileValue.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.dataFileValueEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.scriptValue.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.scriptValueEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.keyframeValue.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.keyframeValueEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.photoLibraryAssetValue.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.photoLibraryAssetValueEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.sparkEffectValue.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.sparkEffectValueEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.lottieAnimationValue.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.lottieAnimationValueEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.stringValue.dimensionValue, dimensionWhole);
  XCTAssertEqual(self.stringValueEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.stringValueNumberZero.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.stringValueNumberOne.dimensionValue, dimensionWhole);
  XCTAssertEqual(self.stringValueTenPercent.dimensionValue, dimensionTenPercent);
  XCTAssertEqual(self.stringValuePercentSignOnly.dimensionValue, dimensionWhole);
  XCTAssertEqual(self.pathValue.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.pathValueEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.patchIndexPathValue.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.patchIndexPathValueWithChild.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.patchIndexPathValueEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.textAttributesValue.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.textAttributesValueEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.dimensionValue.dimensionValue, dimension);
  XCTAssertEqual(self.dimensionValueWholes.dimensionValue, dimensionWhole);
  XCTAssertEqual(self.dimensionValueEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.dimensionVec2Value.dimensionValue, dimension);
  XCTAssertEqual(self.dimensionVec2ValueWholes.dimensionValue, dimensionWhole);
  XCTAssertEqual(self.dimensionVec2ValueEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.spacingValue.dimensionValue, dimension);
  XCTAssertEqual(self.spacingValueWholes.dimensionValue, dimensionWhole);
  XCTAssertEqual(self.spacingValueEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.spacingVec2Value.dimensionValue, dimension);
  XCTAssertEqual(self.spacingVec2ValueWholes.dimensionValue, dimensionWhole);
  XCTAssertEqual(self.spacingVec2ValueEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.unstructuredValueDictionary.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.unstructuredValueDictionaryEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZW.dimensionValue, dimension);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZWWholes.dimensionValue, dimensionWhole);
  XCTAssertEqual(self.unstructuredValueArray.dimensionValue, dimensionWhole);
  XCTAssertEqual(self.unstructuredValueArrayEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.unstructuredValueArrayNumbers.dimensionValue, dimension);
  XCTAssertEqual(self.unstructuredValueArrayNumbersWholes.dimensionValue, dimensionWhole);
  XCTAssertEqual(self.unstructuredValueNumberFloat.dimensionValue, dimension);
  XCTAssertEqual(self.unstructuredValueNumberFloatWholes.dimensionValue, dimensionWhole);
  XCTAssertEqual(self.unstructuredValueNumberInteger.dimensionValue, dimensionWhole);
  XCTAssertEqual(self.unstructuredValueNumberEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.unstructuredValueString.dimensionValue, dimensionWhole);
  XCTAssertEqual(self.unstructuredValueStringFloat.dimensionValue, dimension);
  XCTAssertEqual(self.unstructuredValueStringFloatWholes.dimensionValue, dimensionWhole);
  XCTAssertEqual(self.unstructuredValueStringInteger.dimensionValue, dimensionWhole);
  XCTAssertEqual(self.unstructuredValueStringEmpty.dimensionValue, dimensionEmpty);
  XCTAssertEqual(self.unstructuredValueNull.dimensionValue, dimensionEmpty);
}

- (void)test_dimensionVec2Value
{
  using diamond::engine::DimensionMake;
  using diamond::engine::DimensionMakePercentage;
  const auto dimensionVec2 = diamond::engine::DimensionVec2(DimensionMake(0.1), DimensionMake(0.2));
  const auto dimensionVec2FilledUp = diamond::engine::DimensionVec2(DimensionMake(0.1), DimensionMake(0.1));
  const auto dimensionVec2Wholes = diamond::engine::DimensionVec2(DimensionMake(1.0), DimensionMake(2.0));
  const auto dimensionVec2WholesFilledUp = diamond::engine::DimensionVec2(DimensionMake(1.0), DimensionMake(1.0));
  const auto dimensionVec2Empty = diamond::engine::DimensionVec2();

  const auto dimensionVec2TenPercent =
    diamond::engine::DimensionVec2(DimensionMakePercentage(10.0 / 100.0), DimensionMakePercentage(10.0 / 100.0));

  XCTAssertEqual(self.floatValue.dimensionVec2Value, dimensionVec2FilledUp);
  XCTAssertEqual(self.floatValueWholes.dimensionVec2Value, dimensionVec2WholesFilledUp);
  XCTAssertEqual(self.floatValueEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.floatVec2Value.dimensionVec2Value, dimensionVec2);
  XCTAssertEqual(self.floatVec2ValueWholes.dimensionVec2Value, dimensionVec2Wholes);
  XCTAssertEqual(self.floatVec2ValueEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.floatVec3Value.dimensionVec2Value, dimensionVec2);
  XCTAssertEqual(self.floatVec3ValueWholes.dimensionVec2Value, dimensionVec2Wholes);
  XCTAssertEqual(self.floatVec3ValueEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.floatVec4Value.dimensionVec2Value, dimensionVec2);
  XCTAssertEqual(self.floatVec4ValueWholes.dimensionVec2Value, dimensionVec2Wholes);
  XCTAssertEqual(self.floatVec4ValueEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.integerValue.dimensionVec2Value, dimensionVec2WholesFilledUp);
  XCTAssertEqual(self.integerValueEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.boolValueTrue.dimensionVec2Value, dimensionVec2WholesFilledUp);
  XCTAssertEqual(self.boolValueFalse.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.imageValue.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.imageValueEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.videoValue.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.videoValueEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.soundValue.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.soundValueEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.dataFileValue.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.dataFileValueEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.scriptValue.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.scriptValueEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.keyframeValue.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.keyframeValueEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.photoLibraryAssetValue.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.photoLibraryAssetValueEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.sparkEffectValue.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.sparkEffectValueEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.lottieAnimationValue.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.lottieAnimationValueEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.stringValue.dimensionVec2Value, dimensionVec2WholesFilledUp);
  XCTAssertEqual(self.stringValueEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.stringValueNumberZero.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.stringValueNumberOne.dimensionVec2Value, dimensionVec2WholesFilledUp);
  XCTAssertEqual(self.stringValueTenPercent.dimensionVec2Value, dimensionVec2TenPercent);
  XCTAssertEqual(self.stringValuePercentSignOnly.dimensionVec2Value, dimensionVec2WholesFilledUp);
  XCTAssertEqual(self.pathValue.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.pathValueEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.patchIndexPathValue.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.patchIndexPathValueWithChild.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.patchIndexPathValueEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.textAttributesValue.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.textAttributesValueEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.dimensionValue.dimensionVec2Value, dimensionVec2FilledUp);
  XCTAssertEqual(self.dimensionValueWholes.dimensionVec2Value, dimensionVec2WholesFilledUp);
  XCTAssertEqual(self.dimensionValueEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.dimensionVec2Value.dimensionVec2Value, dimensionVec2);
  XCTAssertEqual(self.dimensionVec2ValueWholes.dimensionVec2Value, dimensionVec2Wholes);
  XCTAssertEqual(self.dimensionVec2ValueEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.spacingValue.dimensionVec2Value, dimensionVec2FilledUp);
  XCTAssertEqual(self.spacingValueWholes.dimensionVec2Value, dimensionVec2WholesFilledUp);
  XCTAssertEqual(self.spacingValueEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.spacingVec2Value.dimensionVec2Value, dimensionVec2);
  XCTAssertEqual(self.spacingVec2ValueWholes.dimensionVec2Value, dimensionVec2Wholes);
  XCTAssertEqual(self.spacingVec2ValueEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.unstructuredValueDictionary.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.unstructuredValueDictionaryEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZW.dimensionVec2Value, dimensionVec2);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZWWholes.dimensionVec2Value, dimensionVec2Wholes);
  XCTAssertEqual(self.unstructuredValueArray.dimensionVec2Value, dimensionVec2WholesFilledUp);
  XCTAssertEqual(self.unstructuredValueArrayEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.unstructuredValueArrayNumbers.dimensionVec2Value, dimensionVec2);
  XCTAssertEqual(self.unstructuredValueArrayNumbersWholes.dimensionVec2Value, dimensionVec2Wholes);
  XCTAssertEqual(self.unstructuredValueNumberFloat.dimensionVec2Value, dimensionVec2FilledUp);
  XCTAssertEqual(self.unstructuredValueNumberFloatWholes.dimensionVec2Value, dimensionVec2WholesFilledUp);
  XCTAssertEqual(self.unstructuredValueNumberInteger.dimensionVec2Value, dimensionVec2WholesFilledUp);
  XCTAssertEqual(self.unstructuredValueNumberEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.unstructuredValueString.dimensionVec2Value, dimensionVec2WholesFilledUp);
  XCTAssertEqual(self.unstructuredValueStringFloat.dimensionVec2Value, dimensionVec2FilledUp);
  XCTAssertEqual(self.unstructuredValueStringFloatWholes.dimensionVec2Value, dimensionVec2WholesFilledUp);
  XCTAssertEqual(self.unstructuredValueStringInteger.dimensionVec2Value, dimensionVec2WholesFilledUp);
  XCTAssertEqual(self.unstructuredValueStringEmpty.dimensionVec2Value, dimensionVec2Empty);
  XCTAssertEqual(self.unstructuredValueNull.dimensionVec2Value, dimensionVec2Empty);
}

- (void)test_spacingValue
{
  const auto spacing = diamond::engine::SpacingMake(0.1);
  const auto spacingWhole = diamond::engine::SpacingMake(1.0);
  const auto spacingEmpty = diamond::engine::Spacing();

  XCTAssertEqual(self.floatValue.spacingValue, spacing);
  XCTAssertEqual(self.floatValueWholes.spacingValue, spacingWhole);
  XCTAssertEqual(self.floatValueEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.floatVec2Value.spacingValue, spacing);
  XCTAssertEqual(self.floatVec2ValueWholes.spacingValue, spacingWhole);
  XCTAssertEqual(self.floatVec2ValueEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.floatVec3Value.spacingValue, spacing);
  XCTAssertEqual(self.floatVec3ValueWholes.spacingValue, spacingWhole);
  XCTAssertEqual(self.floatVec3ValueEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.floatVec4Value.spacingValue, spacing);
  XCTAssertEqual(self.floatVec4ValueWholes.spacingValue, spacingWhole);
  XCTAssertEqual(self.floatVec4ValueEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.integerValue.spacingValue, spacingWhole);
  XCTAssertEqual(self.integerValueEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.boolValueTrue.spacingValue, spacingWhole);
  XCTAssertEqual(self.boolValueFalse.spacingValue, spacingEmpty);
  XCTAssertEqual(self.imageValue.spacingValue, spacingEmpty);
  XCTAssertEqual(self.imageValueEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.videoValue.spacingValue, spacingEmpty);
  XCTAssertEqual(self.videoValueEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.soundValue.spacingValue, spacingEmpty);
  XCTAssertEqual(self.soundValueEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.dataFileValue.spacingValue, spacingEmpty);
  XCTAssertEqual(self.dataFileValueEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.scriptValue.spacingValue, spacingEmpty);
  XCTAssertEqual(self.scriptValueEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.keyframeValue.spacingValue, spacingEmpty);
  XCTAssertEqual(self.keyframeValueEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.photoLibraryAssetValue.spacingValue, spacingEmpty);
  XCTAssertEqual(self.photoLibraryAssetValueEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.sparkEffectValue.spacingValue, spacingEmpty);
  XCTAssertEqual(self.sparkEffectValueEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.lottieAnimationValue.spacingValue, spacingEmpty);
  XCTAssertEqual(self.lottieAnimationValueEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.stringValue.spacingValue, spacingEmpty);
  XCTAssertEqual(self.stringValueEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.stringValueNumberZero.spacingValue, spacingEmpty);
  XCTAssertEqual(self.stringValueNumberOne.spacingValue, spacingEmpty);
  XCTAssertEqual(self.stringValueTenPercent.spacingValue, spacingEmpty);
  XCTAssertEqual(self.stringValuePercentSignOnly.spacingValue, spacingEmpty);
  XCTAssertEqual(self.pathValue.spacingValue, spacingEmpty);
  XCTAssertEqual(self.pathValueEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.patchIndexPathValue.spacingValue, spacingEmpty);
  XCTAssertEqual(self.patchIndexPathValueWithChild.spacingValue, spacingEmpty);
  XCTAssertEqual(self.patchIndexPathValueEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.textAttributesValue.spacingValue, spacingEmpty);
  XCTAssertEqual(self.textAttributesValueEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.dimensionValue.spacingValue, spacing);
  XCTAssertEqual(self.dimensionValueWholes.spacingValue, spacingWhole);
  XCTAssertEqual(self.dimensionValueEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.dimensionVec2Value.spacingValue, spacing);
  XCTAssertEqual(self.dimensionVec2ValueWholes.spacingValue, spacingWhole);
  XCTAssertEqual(self.dimensionVec2ValueEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.spacingValue.spacingValue, spacing);
  XCTAssertEqual(self.spacingValueWholes.spacingValue, spacingWhole);
  XCTAssertEqual(self.spacingValueEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.spacingVec2Value.spacingValue, spacing);
  XCTAssertEqual(self.spacingVec2ValueWholes.spacingValue, spacingWhole);
  XCTAssertEqual(self.spacingVec2ValueEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.unstructuredValueDictionary.spacingValue, spacingEmpty);
  XCTAssertEqual(self.unstructuredValueDictionaryEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZW.spacingValue, spacing);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZWWholes.spacingValue, spacingWhole);
  XCTAssertEqual(self.unstructuredValueArray.spacingValue, spacingWhole);
  XCTAssertEqual(self.unstructuredValueArrayEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.unstructuredValueArrayNumbers.spacingValue, spacing);
  XCTAssertEqual(self.unstructuredValueArrayNumbersWholes.spacingValue, spacingWhole);
  XCTAssertEqual(self.unstructuredValueNumberFloat.spacingValue, spacing);
  XCTAssertEqual(self.unstructuredValueNumberFloatWholes.spacingValue, spacingWhole);
  XCTAssertEqual(self.unstructuredValueNumberInteger.spacingValue, spacingWhole);
  XCTAssertEqual(self.unstructuredValueNumberEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.unstructuredValueString.spacingValue, spacingWhole);
  XCTAssertEqual(self.unstructuredValueStringFloat.spacingValue, spacing);
  XCTAssertEqual(self.unstructuredValueStringFloatWholes.spacingValue, spacingWhole);
  XCTAssertEqual(self.unstructuredValueStringInteger.spacingValue, spacingWhole);
  XCTAssertEqual(self.unstructuredValueStringEmpty.spacingValue, spacingEmpty);
  XCTAssertEqual(self.unstructuredValueNull.spacingValue, spacingEmpty);
}

- (void)test_spacingVec2Value
{
  using diamond::engine::SpacingMake;
  const auto spacingVec2 = diamond::engine::SpacingVec2(SpacingMake(0.1), SpacingMake(0.2));
  const auto spacingVec2FilledUp = diamond::engine::SpacingVec2(SpacingMake(0.1), SpacingMake(0.1));
  const auto spacingVec2Wholes = diamond::engine::SpacingVec2(SpacingMake(1.0), SpacingMake(2.0));
  const auto spacingVec2WholesFilledUp = diamond::engine::SpacingVec2(SpacingMake(1.0), SpacingMake(1.0));
  const auto spacingVec2Empty = diamond::engine::SpacingVec2();

  XCTAssertEqual(self.floatValue.spacingVec2Value, spacingVec2FilledUp);
  XCTAssertEqual(self.floatValueWholes.spacingVec2Value, spacingVec2WholesFilledUp);
  XCTAssertEqual(self.floatValueEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.floatVec2Value.spacingVec2Value, spacingVec2);
  XCTAssertEqual(self.floatVec2ValueWholes.spacingVec2Value, spacingVec2Wholes);
  XCTAssertEqual(self.floatVec2ValueEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.floatVec3Value.spacingVec2Value, spacingVec2);
  XCTAssertEqual(self.floatVec3ValueWholes.spacingVec2Value, spacingVec2Wholes);
  XCTAssertEqual(self.floatVec3ValueEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.floatVec4Value.spacingVec2Value, spacingVec2);
  XCTAssertEqual(self.floatVec4ValueWholes.spacingVec2Value, spacingVec2Wholes);
  XCTAssertEqual(self.floatVec4ValueEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.integerValue.spacingVec2Value, spacingVec2WholesFilledUp);
  XCTAssertEqual(self.integerValueEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.boolValueTrue.spacingVec2Value, spacingVec2WholesFilledUp);
  XCTAssertEqual(self.boolValueFalse.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.imageValue.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.imageValueEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.videoValue.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.videoValueEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.soundValue.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.soundValueEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.dataFileValue.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.dataFileValueEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.scriptValue.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.scriptValueEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.keyframeValue.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.keyframeValueEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.photoLibraryAssetValue.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.photoLibraryAssetValueEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.sparkEffectValue.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.sparkEffectValueEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.lottieAnimationValue.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.lottieAnimationValueEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.stringValue.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.stringValueEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.stringValueNumberZero.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.stringValueNumberOne.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.stringValueTenPercent.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.stringValuePercentSignOnly.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.pathValue.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.pathValueEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.patchIndexPathValue.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.patchIndexPathValueWithChild.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.patchIndexPathValueEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.textAttributesValue.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.textAttributesValueEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.dimensionValue.spacingVec2Value, spacingVec2FilledUp);
  XCTAssertEqual(self.dimensionValueWholes.spacingVec2Value, spacingVec2WholesFilledUp);
  XCTAssertEqual(self.dimensionValueEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.dimensionVec2Value.spacingVec2Value, spacingVec2);
  XCTAssertEqual(self.dimensionVec2ValueWholes.spacingVec2Value, spacingVec2Wholes);
  XCTAssertEqual(self.dimensionVec2ValueEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.spacingValue.spacingVec2Value, spacingVec2FilledUp);
  XCTAssertEqual(self.spacingValueWholes.spacingVec2Value, spacingVec2WholesFilledUp);
  XCTAssertEqual(self.spacingValueEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.spacingVec2Value.spacingVec2Value, spacingVec2);
  XCTAssertEqual(self.spacingVec2ValueWholes.spacingVec2Value, spacingVec2Wholes);
  XCTAssertEqual(self.spacingVec2ValueEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.unstructuredValueDictionary.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.unstructuredValueDictionaryEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZW.spacingVec2Value, spacingVec2);
  XCTAssertEqual(self.unstructuredValueDictionaryXYZWWholes.spacingVec2Value, spacingVec2Wholes);
  XCTAssertEqual(self.unstructuredValueArray.spacingVec2Value, spacingVec2WholesFilledUp);
  XCTAssertEqual(self.unstructuredValueArrayEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.unstructuredValueArrayNumbers.spacingVec2Value, spacingVec2);
  XCTAssertEqual(self.unstructuredValueArrayNumbersWholes.spacingVec2Value, spacingVec2Wholes);
  XCTAssertEqual(self.unstructuredValueNumberFloat.spacingVec2Value, spacingVec2FilledUp);
  XCTAssertEqual(self.unstructuredValueNumberFloatWholes.spacingVec2Value, spacingVec2WholesFilledUp);
  XCTAssertEqual(self.unstructuredValueNumberInteger.spacingVec2Value, spacingVec2WholesFilledUp);
  XCTAssertEqual(self.unstructuredValueNumberEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.unstructuredValueString.spacingVec2Value, spacingVec2WholesFilledUp);
  XCTAssertEqual(self.unstructuredValueStringFloat.spacingVec2Value, spacingVec2FilledUp);
  XCTAssertEqual(self.unstructuredValueStringFloatWholes.spacingVec2Value, spacingVec2WholesFilledUp);
  XCTAssertEqual(self.unstructuredValueStringInteger.spacingVec2Value, spacingVec2WholesFilledUp);
  XCTAssertEqual(self.unstructuredValueStringEmpty.spacingVec2Value, spacingVec2Empty);
  XCTAssertEqual(self.unstructuredValueNull.spacingVec2Value, spacingVec2Empty);
}

- (void)test_pathValue
{
  XCTAssertNil(self.floatValue.pathValue);
  XCTAssertNil(self.floatValueWholes.pathValue);
  XCTAssertNil(self.floatValueEmpty.pathValue);
  XCTAssertNil(self.floatVec2Value.pathValue);
  XCTAssertNil(self.floatVec2ValueWholes.pathValue);
  XCTAssertNil(self.floatVec2ValueEmpty.pathValue);
  XCTAssertNil(self.floatVec3Value.pathValue);
  XCTAssertNil(self.floatVec3ValueWholes.pathValue);
  XCTAssertNil(self.floatVec3ValueEmpty.pathValue);
  XCTAssertNil(self.floatVec4Value.pathValue);
  XCTAssertNil(self.floatVec4ValueWholes.pathValue);
  XCTAssertNil(self.floatVec4ValueEmpty.pathValue);
  XCTAssertNil(self.integerValue.pathValue);
  XCTAssertNil(self.integerValueEmpty.pathValue);
  XCTAssertNil(self.boolValueTrue.pathValue);
  XCTAssertNil(self.boolValueFalse.pathValue);
  XCTAssertNil(self.imageValue.pathValue);
  XCTAssertNil(self.imageValueEmpty.pathValue);
  XCTAssertNil(self.videoValue.pathValue);
  XCTAssertNil(self.videoValueEmpty.pathValue);
  XCTAssertNil(self.soundValue.pathValue);
  XCTAssertNil(self.soundValueEmpty.pathValue);
  XCTAssertNil(self.dataFileValue.pathValue);
  XCTAssertNil(self.dataFileValueEmpty.pathValue);
  XCTAssertNil(self.scriptValue.pathValue);
  XCTAssertNil(self.scriptValueEmpty.pathValue);
  XCTAssertNil(self.keyframeValue.pathValue);
  XCTAssertNil(self.keyframeValueEmpty.pathValue);
  XCTAssertNil(self.photoLibraryAssetValue.pathValue);
  XCTAssertNil(self.photoLibraryAssetValueEmpty.pathValue);
  XCTAssertNil(self.sparkEffectValue.pathValue);
  XCTAssertNil(self.sparkEffectValueEmpty.pathValue);
  XCTAssertNil(self.lottieAnimationValue.pathValue);
  XCTAssertNil(self.lottieAnimationValueEmpty.pathValue);
  XCTAssertNil(self.stringValue.pathValue);
  XCTAssertNil(self.stringValueEmpty.pathValue);
  XCTAssertNil(self.stringValueNumberZero.pathValue);
  XCTAssertNil(self.stringValueNumberOne.pathValue);
  XCTAssertNil(self.stringValueTenPercent.pathValue);
  XCTAssertNil(self.stringValuePercentSignOnly.pathValue);
  XCTAssertNotNil(self.pathValue.pathValue);
  XCTAssertNotNil(self.pathValueEmpty.pathValue);
  XCTAssertNil(self.patchIndexPathValue.pathValue);
  XCTAssertNil(self.patchIndexPathValueWithChild.pathValue);
  XCTAssertNil(self.patchIndexPathValueEmpty.pathValue);
  XCTAssertNil(self.textAttributesValue.pathValue);
  XCTAssertNil(self.textAttributesValueEmpty.pathValue);
  XCTAssertNil(self.dimensionValue.pathValue);
  XCTAssertNil(self.dimensionValueWholes.pathValue);
  XCTAssertNil(self.dimensionValueEmpty.pathValue);
  XCTAssertNil(self.dimensionVec2Value.pathValue);
  XCTAssertNil(self.dimensionVec2ValueWholes.pathValue);
  XCTAssertNil(self.dimensionVec2ValueEmpty.pathValue);
  XCTAssertNil(self.spacingValue.pathValue);
  XCTAssertNil(self.spacingValueWholes.pathValue);
  XCTAssertNil(self.spacingValueEmpty.pathValue);
  XCTAssertNil(self.spacingVec2Value.pathValue);
  XCTAssertNil(self.spacingVec2ValueWholes.pathValue);
  XCTAssertNil(self.spacingVec2ValueEmpty.pathValue);
  XCTAssertNil(self.unstructuredValueDictionary.pathValue);
  XCTAssertNil(self.unstructuredValueDictionaryEmpty.pathValue);
  XCTAssertNil(self.unstructuredValueDictionaryXYZW.pathValue);
  XCTAssertNil(self.unstructuredValueDictionaryXYZWWholes.pathValue);
  XCTAssertNil(self.unstructuredValueArray.pathValue);
  XCTAssertNil(self.unstructuredValueArrayEmpty.pathValue);
  XCTAssertNil(self.unstructuredValueArrayNumbers.pathValue);
  XCTAssertNil(self.unstructuredValueArrayNumbersWholes.pathValue);
  XCTAssertNil(self.unstructuredValueNumberFloat.pathValue);
  XCTAssertNil(self.unstructuredValueNumberFloatWholes.pathValue);
  XCTAssertNil(self.unstructuredValueNumberInteger.pathValue);
  XCTAssertNil(self.unstructuredValueNumberEmpty.pathValue);
  XCTAssertNil(self.unstructuredValueString.pathValue);
  XCTAssertNil(self.unstructuredValueStringFloat.pathValue);
  XCTAssertNil(self.unstructuredValueStringFloatWholes.pathValue);
  XCTAssertNil(self.unstructuredValueStringInteger.pathValue);
  XCTAssertNil(self.unstructuredValueStringEmpty.pathValue);
  XCTAssertNil(self.unstructuredValueNull.pathValue);
}

- (void)test_patchIndexPathValue
{
  XCTAssertNil(self.floatValue.patchIndexPathValue);
  XCTAssertNil(self.floatValueWholes.patchIndexPathValue);
  XCTAssertNil(self.floatValueEmpty.patchIndexPathValue);
  XCTAssertNil(self.floatVec2Value.patchIndexPathValue);
  XCTAssertNil(self.floatVec2ValueWholes.patchIndexPathValue);
  XCTAssertNil(self.floatVec2ValueEmpty.patchIndexPathValue);
  XCTAssertNil(self.floatVec3Value.patchIndexPathValue);
  XCTAssertNil(self.floatVec3ValueWholes.patchIndexPathValue);
  XCTAssertNil(self.floatVec3ValueEmpty.patchIndexPathValue);
  XCTAssertNil(self.floatVec4Value.patchIndexPathValue);
  XCTAssertNil(self.floatVec4ValueWholes.patchIndexPathValue);
  XCTAssertNil(self.floatVec4ValueEmpty.patchIndexPathValue);
  XCTAssertNil(self.integerValue.patchIndexPathValue);
  XCTAssertNil(self.integerValueEmpty.patchIndexPathValue);
  XCTAssertNil(self.boolValueTrue.patchIndexPathValue);
  XCTAssertNil(self.boolValueFalse.patchIndexPathValue);
  XCTAssertNil(self.imageValue.patchIndexPathValue);
  XCTAssertNil(self.imageValueEmpty.patchIndexPathValue);
  XCTAssertNil(self.videoValue.patchIndexPathValue);
  XCTAssertNil(self.videoValueEmpty.patchIndexPathValue);
  XCTAssertNil(self.soundValue.patchIndexPathValue);
  XCTAssertNil(self.soundValueEmpty.patchIndexPathValue);
  XCTAssertNil(self.dataFileValue.patchIndexPathValue);
  XCTAssertNil(self.dataFileValueEmpty.patchIndexPathValue);
  XCTAssertNil(self.scriptValue.patchIndexPathValue);
  XCTAssertNil(self.scriptValueEmpty.patchIndexPathValue);
  XCTAssertNil(self.keyframeValue.patchIndexPathValue);
  XCTAssertNil(self.keyframeValueEmpty.patchIndexPathValue);
  XCTAssertNil(self.photoLibraryAssetValue.patchIndexPathValue);
  XCTAssertNil(self.photoLibraryAssetValueEmpty.patchIndexPathValue);
  XCTAssertNil(self.sparkEffectValue.patchIndexPathValue);
  XCTAssertNil(self.sparkEffectValueEmpty.patchIndexPathValue);
  XCTAssertNil(self.lottieAnimationValue.patchIndexPathValue);
  XCTAssertNil(self.lottieAnimationValueEmpty.patchIndexPathValue);
  XCTAssertNil(self.stringValue.patchIndexPathValue);
  XCTAssertNil(self.stringValueEmpty.patchIndexPathValue);
  XCTAssertNil(self.stringValueNumberZero.patchIndexPathValue);
  XCTAssertNil(self.stringValueNumberOne.patchIndexPathValue);
  XCTAssertNil(self.stringValueTenPercent.patchIndexPathValue);
  XCTAssertNil(self.stringValuePercentSignOnly.patchIndexPathValue);
  XCTAssertNil(self.pathValue.patchIndexPathValue);
  XCTAssertNil(self.pathValueEmpty.patchIndexPathValue);
  XCTAssertNotNil(self.patchIndexPathValue.patchIndexPathValue);
  XCTAssertNotNil(self.patchIndexPathValueWithChild.patchIndexPathValue);
  XCTAssertNotNil(self.patchIndexPathValueEmpty.patchIndexPathValue);
  XCTAssertNil(self.textAttributesValue.patchIndexPathValue);
  XCTAssertNil(self.textAttributesValueEmpty.patchIndexPathValue);
  XCTAssertNil(self.dimensionValue.patchIndexPathValue);
  XCTAssertNil(self.dimensionValueWholes.patchIndexPathValue);
  XCTAssertNil(self.dimensionValueEmpty.patchIndexPathValue);
  XCTAssertNil(self.dimensionVec2Value.patchIndexPathValue);
  XCTAssertNil(self.dimensionVec2ValueWholes.patchIndexPathValue);
  XCTAssertNil(self.dimensionVec2ValueEmpty.patchIndexPathValue);
  XCTAssertNil(self.spacingValue.patchIndexPathValue);
  XCTAssertNil(self.spacingValueWholes.patchIndexPathValue);
  XCTAssertNil(self.spacingValueEmpty.patchIndexPathValue);
  XCTAssertNil(self.spacingVec2Value.patchIndexPathValue);
  XCTAssertNil(self.spacingVec2ValueWholes.patchIndexPathValue);
  XCTAssertNil(self.spacingVec2ValueEmpty.patchIndexPathValue);
  XCTAssertNil(self.unstructuredValueDictionary.patchIndexPathValue);
  XCTAssertNil(self.unstructuredValueDictionaryEmpty.patchIndexPathValue);
  XCTAssertNil(self.unstructuredValueDictionaryXYZW.patchIndexPathValue);
  XCTAssertNil(self.unstructuredValueDictionaryXYZWWholes.patchIndexPathValue);
  XCTAssertNil(self.unstructuredValueArray.patchIndexPathValue);
  XCTAssertNil(self.unstructuredValueArrayEmpty.patchIndexPathValue);
  XCTAssertNil(self.unstructuredValueArrayNumbers.patchIndexPathValue);
  XCTAssertNil(self.unstructuredValueArrayNumbersWholes.patchIndexPathValue);
  XCTAssertNil(self.unstructuredValueNumberFloat.patchIndexPathValue);
  XCTAssertNil(self.unstructuredValueNumberFloatWholes.patchIndexPathValue);
  XCTAssertNil(self.unstructuredValueNumberInteger.patchIndexPathValue);
  XCTAssertNil(self.unstructuredValueNumberEmpty.patchIndexPathValue);
  XCTAssertNil(self.unstructuredValueString.patchIndexPathValue);
  XCTAssertNil(self.unstructuredValueStringFloat.patchIndexPathValue);
  XCTAssertNil(self.unstructuredValueStringFloatWholes.patchIndexPathValue);
  XCTAssertNil(self.unstructuredValueStringInteger.patchIndexPathValue);
  XCTAssertNil(self.unstructuredValueStringEmpty.patchIndexPathValue);
  XCTAssertNil(self.unstructuredValueNull.patchIndexPathValue);
}

- (void)test_textAttributesValue
{
  XCTAssertNil(self.floatValue.textAttributesValue);
  XCTAssertNil(self.floatValueWholes.textAttributesValue);
  XCTAssertNil(self.floatValueEmpty.textAttributesValue);
  XCTAssertNil(self.floatVec2Value.textAttributesValue);
  XCTAssertNil(self.floatVec2ValueWholes.textAttributesValue);
  XCTAssertNil(self.floatVec2ValueEmpty.textAttributesValue);
  XCTAssertNil(self.floatVec3Value.textAttributesValue);
  XCTAssertNil(self.floatVec3ValueWholes.textAttributesValue);
  XCTAssertNil(self.floatVec3ValueEmpty.textAttributesValue);
  XCTAssertNil(self.floatVec4Value.textAttributesValue);
  XCTAssertNil(self.floatVec4ValueWholes.textAttributesValue);
  XCTAssertNil(self.floatVec4ValueEmpty.textAttributesValue);
  XCTAssertNil(self.integerValue.textAttributesValue);
  XCTAssertNil(self.integerValueEmpty.textAttributesValue);
  XCTAssertNil(self.boolValueTrue.textAttributesValue);
  XCTAssertNil(self.boolValueFalse.textAttributesValue);
  XCTAssertNil(self.imageValue.textAttributesValue);
  XCTAssertNil(self.imageValueEmpty.textAttributesValue);
  XCTAssertNil(self.videoValue.textAttributesValue);
  XCTAssertNil(self.videoValueEmpty.textAttributesValue);
  XCTAssertNil(self.soundValue.textAttributesValue);
  XCTAssertNil(self.soundValueEmpty.textAttributesValue);
  XCTAssertNil(self.dataFileValue.textAttributesValue);
  XCTAssertNil(self.dataFileValueEmpty.textAttributesValue);
  XCTAssertNil(self.scriptValue.textAttributesValue);
  XCTAssertNil(self.scriptValueEmpty.textAttributesValue);
  XCTAssertNil(self.keyframeValue.textAttributesValue);
  XCTAssertNil(self.keyframeValueEmpty.textAttributesValue);
  XCTAssertNil(self.photoLibraryAssetValue.textAttributesValue);
  XCTAssertNil(self.photoLibraryAssetValueEmpty.textAttributesValue);
  XCTAssertNil(self.sparkEffectValue.textAttributesValue);
  XCTAssertNil(self.sparkEffectValueEmpty.textAttributesValue);
  XCTAssertNil(self.lottieAnimationValue.textAttributesValue);
  XCTAssertNil(self.lottieAnimationValueEmpty.textAttributesValue);
  XCTAssertNil(self.stringValue.textAttributesValue);
  XCTAssertNil(self.stringValueEmpty.textAttributesValue);
  XCTAssertNil(self.stringValueNumberZero.textAttributesValue);
  XCTAssertNil(self.stringValueNumberOne.textAttributesValue);
  XCTAssertNil(self.stringValueTenPercent.textAttributesValue);
  XCTAssertNil(self.stringValuePercentSignOnly.textAttributesValue);
  XCTAssertNil(self.pathValue.textAttributesValue);
  XCTAssertNil(self.pathValueEmpty.textAttributesValue);
  XCTAssertNil(self.patchIndexPathValue.textAttributesValue);
  XCTAssertNil(self.patchIndexPathValueWithChild.textAttributesValue);
  XCTAssertNil(self.patchIndexPathValueEmpty.textAttributesValue);
  XCTAssertNotNil(self.textAttributesValue.textAttributesValue);
  XCTAssertNotNil(self.textAttributesValueEmpty.textAttributesValue);
  XCTAssertNil(self.dimensionValue.textAttributesValue);
  XCTAssertNil(self.dimensionValueWholes.textAttributesValue);
  XCTAssertNil(self.dimensionValueEmpty.textAttributesValue);
  XCTAssertNil(self.dimensionVec2Value.textAttributesValue);
  XCTAssertNil(self.dimensionVec2ValueWholes.textAttributesValue);
  XCTAssertNil(self.dimensionVec2ValueEmpty.textAttributesValue);
  XCTAssertNil(self.spacingValue.textAttributesValue);
  XCTAssertNil(self.spacingValueWholes.textAttributesValue);
  XCTAssertNil(self.spacingValueEmpty.textAttributesValue);
  XCTAssertNil(self.spacingVec2Value.textAttributesValue);
  XCTAssertNil(self.spacingVec2ValueWholes.textAttributesValue);
  XCTAssertNil(self.spacingVec2ValueEmpty.textAttributesValue);
  XCTAssertNil(self.unstructuredValueDictionary.textAttributesValue);
  XCTAssertNil(self.unstructuredValueDictionaryEmpty.textAttributesValue);
  XCTAssertNil(self.unstructuredValueDictionaryXYZW.textAttributesValue);
  XCTAssertNil(self.unstructuredValueDictionaryXYZWWholes.textAttributesValue);
  XCTAssertNil(self.unstructuredValueArray.textAttributesValue);
  XCTAssertNil(self.unstructuredValueArrayEmpty.textAttributesValue);
  XCTAssertNil(self.unstructuredValueArrayNumbers.textAttributesValue);
  XCTAssertNil(self.unstructuredValueArrayNumbersWholes.textAttributesValue);
  XCTAssertNil(self.unstructuredValueNumberFloat.textAttributesValue);
  XCTAssertNil(self.unstructuredValueNumberFloatWholes.textAttributesValue);
  XCTAssertNil(self.unstructuredValueNumberInteger.textAttributesValue);
  XCTAssertNil(self.unstructuredValueNumberEmpty.textAttributesValue);
  XCTAssertNil(self.unstructuredValueString.textAttributesValue);
  XCTAssertNil(self.unstructuredValueStringFloat.textAttributesValue);
  XCTAssertNil(self.unstructuredValueStringFloatWholes.textAttributesValue);
  XCTAssertNil(self.unstructuredValueStringInteger.textAttributesValue);
  XCTAssertNil(self.unstructuredValueStringEmpty.textAttributesValue);
  XCTAssertNil(self.unstructuredValueNull.textAttributesValue);
}

- (void)test_stringValue
{
  XCTAssertEqualObjects(self.floatValue.stringValue, @"0.1");
  XCTAssertEqualObjects(self.floatValueWholes.stringValue, @"1");
  XCTAssertEqualObjects(self.floatValueEmpty.stringValue, @"0");
  XCTAssertEqualObjects(self.floatVec2Value.stringValue, @"X:0.1 Y:0.2");
  XCTAssertEqualObjects(self.floatVec2ValueWholes.stringValue, @"X:1 Y:2");
  XCTAssertEqualObjects(self.floatVec2ValueEmpty.stringValue, @"X:0 Y:0");
  XCTAssertEqualObjects(self.floatVec3Value.stringValue, @"X:0.1 Y:0.2 Z:0.3");
  XCTAssertEqualObjects(self.floatVec3ValueWholes.stringValue, @"X:1 Y:2 Z:3");
  XCTAssertEqualObjects(self.floatVec3ValueEmpty.stringValue, @"X:0 Y:0"); // NOTE: Does not have a third component
  XCTAssertEqualObjects(self.floatVec4Value.stringValue, @"X:0.1 Y:0.2 Z:0.3 W:0.4");
  XCTAssertEqualObjects(self.floatVec4ValueWholes.stringValue, @"X:1 Y:2 Z:3 W:4");
  XCTAssertEqualObjects(self.floatVec4ValueEmpty.stringValue,
                        @"X:0 Y:0"); // NOTE: Does not have a third/fourth component
  XCTAssertEqualObjects(self.integerValue.stringValue, @"1");
  XCTAssertEqualObjects(self.integerValueEmpty.stringValue, @"0");
  XCTAssertEqualObjects(self.boolValueTrue.stringValue, @"1");
  XCTAssertEqualObjects(self.boolValueFalse.stringValue, @"0");
  XCTAssertEqualObjects(self.imageValue.stringValue, @"image(1234567890)");
  XCTAssertEqualObjects(self.imageValueEmpty.stringValue, @"image(0)");
  XCTAssertEqualObjects(self.videoValue.stringValue, @"video(1234567890)");
  XCTAssertEqualObjects(self.videoValueEmpty.stringValue, @"video(0)");
  XCTAssertEqualObjects(self.soundValue.stringValue, @"sound(1234567890)");
  XCTAssertEqualObjects(self.soundValueEmpty.stringValue, @"sound(0)");
  XCTAssertEqualObjects(self.dataFileValue.stringValue, @"data file(1234567890)");
  XCTAssertEqualObjects(self.dataFileValueEmpty.stringValue, @"data file(0)");
  XCTAssertEqualObjects(self.scriptValue.stringValue, @"script(1234567890)");
  XCTAssertEqualObjects(self.scriptValueEmpty.stringValue, @"script(0)");
  XCTAssertEqualObjects(self.keyframeValue.stringValue, @"keyframes (1234567890)");
  XCTAssertEqualObjects(self.keyframeValueEmpty.stringValue, @"keyframes (0)");
  NSString *photoLibraryAssetStringValue = self.photoLibraryAssetValue.stringValue;
  XCTAssertEqualObjects(photoLibraryAssetStringValue, @"photo library asset (1234567890)");
  NSString *photoLibraryAssetEmptyStringValue = self.photoLibraryAssetValueEmpty.stringValue;
  XCTAssertEqualObjects(photoLibraryAssetEmptyStringValue, @"photo library asset (0)");
  XCTAssertEqualObjects(self.sparkEffectValue.stringValue, @"spark effect asset (1234567890)");
  XCTAssertEqualObjects(self.sparkEffectValueEmpty.stringValue, @"spark effect asset (0)");
  XCTAssertEqualObjects(self.lottieAnimationValue.stringValue, @"lottie animation asset (1234567890)");
  XCTAssertEqualObjects(self.lottieAnimationValueEmpty.stringValue, @"lottie animation asset (0)");
  XCTAssertEqualObjects(self.stringValue.stringValue, @"test");
  XCTAssertEqualObjects(self.stringValueEmpty.stringValue, @"");
  XCTAssertEqualObjects(self.stringValueNumberZero.stringValue, @"0");
  XCTAssertEqualObjects(self.stringValueNumberOne.stringValue, @"1");
  XCTAssertEqualObjects(self.stringValueTenPercent.stringValue, @"10%");
  XCTAssertEqualObjects(self.stringValuePercentSignOnly.stringValue, @"%");
  XCTAssertEqualObjects(self.pathValue.stringValue, @"path...");
  XCTAssertEqualObjects(self.pathValueEmpty.stringValue, @"path...");
  XCTAssertEqualObjects(self.patchIndexPathValue.stringValue, @"patch index path...");
  XCTAssertEqualObjects(self.patchIndexPathValueWithChild.stringValue, @"patch index path...");
  XCTAssertEqualObjects(self.patchIndexPathValueEmpty.stringValue, @"patch index path...");
  XCTAssertEqualObjects(self.textAttributesValue.stringValue, @"text attributes...");
  XCTAssertEqualObjects(self.textAttributesValueEmpty.stringValue, @"text attributes...");
  XCTAssertEqualObjects(self.dimensionValue.stringValue, @"Dimension: Type:FIXED Value:0.1");
  XCTAssertEqualObjects(self.dimensionValueWholes.stringValue, @"Dimension: Type:FIXED Value:1");
  XCTAssertEqualObjects(self.dimensionValueEmpty.stringValue, @"Dimension: Type:FIXED Value:0");
  XCTAssertEqualObjects(self.dimensionVec2Value.stringValue,
                        @"DimensionVec2: X:Dimension: Type:FIXED Value:0.1 Y:Dimension: Type:FIXED Value:0.2");
  XCTAssertEqualObjects(self.dimensionVec2ValueWholes.stringValue,
                        @"DimensionVec2: X:Dimension: Type:FIXED Value:1 Y:Dimension: Type:FIXED Value:2");
  XCTAssertEqualObjects(self.dimensionVec2ValueEmpty.stringValue,
                        @"DimensionVec2: X:Dimension: Type:FIXED Value:0 Y:Dimension: Type:FIXED Value:0");
  XCTAssertEqualObjects(self.spacingValue.stringValue, @"Spacing: Type:FIXED Value:0.1");
  XCTAssertEqualObjects(self.spacingValueWholes.stringValue, @"Spacing: Type:FIXED Value:1");
  XCTAssertEqualObjects(self.spacingValueEmpty.stringValue, @"Spacing: Type:FIXED Value:0");
  XCTAssertEqualObjects(self.spacingVec2Value.stringValue,
                        @"SpacingVec2: X:Spacing: Type:FIXED Value:0.1 Y:Spacing: Type:FIXED Value:0.2");
  XCTAssertEqualObjects(self.spacingVec2ValueWholes.stringValue,
                        @"SpacingVec2: X:Spacing: Type:FIXED Value:1 Y:Spacing: Type:FIXED Value:2");
  XCTAssertEqualObjects(self.spacingVec2ValueEmpty.stringValue,
                        @"SpacingVec2: X:Spacing: Type:FIXED Value:0 Y:Spacing: Type:FIXED Value:0");
  XCTAssertEqualObjects(self.unstructuredValueDictionary.stringValue, @"unstructured...");
  XCTAssertEqualObjects(self.unstructuredValueDictionaryEmpty.stringValue, @"unstructured...");
  XCTAssertEqualObjects(self.unstructuredValueDictionaryXYZW.stringValue, @"unstructured...");
  XCTAssertEqualObjects(self.unstructuredValueDictionaryXYZWWholes.stringValue, @"unstructured...");
  XCTAssertEqualObjects(self.unstructuredValueArray.stringValue, @"unstructured...");
  XCTAssertEqualObjects(self.unstructuredValueArrayEmpty.stringValue, @"unstructured...");
  XCTAssertEqualObjects(self.unstructuredValueArrayNumbers.stringValue, @"unstructured...");
  XCTAssertEqualObjects(self.unstructuredValueArrayNumbersWholes.stringValue, @"unstructured...");
  XCTAssertEqualObjects(self.unstructuredValueNumberFloat.stringValue, @"unstructured...");
  XCTAssertEqualObjects(self.unstructuredValueNumberFloatWholes.stringValue, @"unstructured...");
  XCTAssertEqualObjects(self.unstructuredValueNumberInteger.stringValue, @"unstructured...");
  XCTAssertEqualObjects(self.unstructuredValueNumberEmpty.stringValue, @"unstructured...");
  XCTAssertEqualObjects(self.unstructuredValueString.stringValue, @"test");
  XCTAssertEqualObjects(self.unstructuredValueStringFloat.stringValue, @"0.1");
  XCTAssertEqualObjects(self.unstructuredValueStringFloatWholes.stringValue, @"1.0");
  XCTAssertEqualObjects(self.unstructuredValueStringInteger.stringValue, @"1");
  XCTAssertEqualObjects(self.unstructuredValueStringEmpty.stringValue, @"");
  XCTAssertEqualObjects(self.unstructuredValueNull.stringValue, @"unstructured...");
}

- (void)test_unstructuredValue
{
  XCTAssertNil(self.floatValue.unstructured);
  XCTAssertNil(self.floatValueWholes.unstructured);
  XCTAssertNil(self.floatValueEmpty.unstructured);
  XCTAssertNil(self.floatVec2Value.unstructured);
  XCTAssertNil(self.floatVec2ValueWholes.unstructured);
  XCTAssertNil(self.floatVec2ValueEmpty.unstructured);
  XCTAssertNil(self.floatVec3Value.unstructured);
  XCTAssertNil(self.floatVec3ValueWholes.unstructured);
  XCTAssertNil(self.floatVec3ValueEmpty.unstructured);
  XCTAssertNil(self.floatVec4Value.unstructured);
  XCTAssertNil(self.floatVec4ValueWholes.unstructured);
  XCTAssertNil(self.floatVec4ValueEmpty.unstructured);
  XCTAssertNil(self.integerValue.unstructured);
  XCTAssertNil(self.integerValueEmpty.unstructured);
  XCTAssertNil(self.boolValueTrue.unstructured);
  XCTAssertNil(self.boolValueFalse.unstructured);
  XCTAssertNil(self.imageValue.unstructured);
  XCTAssertNil(self.imageValueEmpty.unstructured);
  XCTAssertNil(self.videoValue.unstructured);
  XCTAssertNil(self.videoValueEmpty.unstructured);
  XCTAssertNil(self.soundValue.unstructured);
  XCTAssertNil(self.soundValueEmpty.unstructured);
  XCTAssertNil(self.dataFileValue.unstructured);
  XCTAssertNil(self.dataFileValueEmpty.unstructured);
  XCTAssertNil(self.scriptValue.unstructured);
  XCTAssertNil(self.scriptValueEmpty.unstructured);
  XCTAssertNil(self.keyframeValue.unstructured);
  XCTAssertNil(self.keyframeValueEmpty.unstructured);
  XCTAssertNil(self.photoLibraryAssetValue.unstructured);
  XCTAssertNil(self.photoLibraryAssetValueEmpty.unstructured);
  XCTAssertNil(self.sparkEffectValue.unstructured);
  XCTAssertNil(self.sparkEffectValueEmpty.unstructured);
  XCTAssertNil(self.lottieAnimationValue.unstructured);
  XCTAssertNil(self.lottieAnimationValueEmpty.unstructured);
  XCTAssertEqualObjects(self.stringValue.unstructured, @"test");
  XCTAssertEqualObjects(self.stringValueEmpty.unstructured, @"");
  XCTAssertEqualObjects(self.stringValueNumberZero.unstructured, @"0");
  XCTAssertEqualObjects(self.stringValueNumberOne.unstructured, @"1");
  XCTAssertEqualObjects(self.stringValueTenPercent.unstructured, @"10%");
  XCTAssertEqualObjects(self.stringValuePercentSignOnly.unstructured, @"%");
  XCTAssertEqualObjects(self.pathValue.unstructured, (@{@"path" : @[ @{@"type" : @"closePath"} ]}));
  XCTAssertEqualObjects(self.pathValueEmpty.unstructured, [NSNull null]);
  XCTAssertNil(self.patchIndexPathValue.unstructured);
  XCTAssertNil(self.patchIndexPathValueWithChild.unstructured);
  XCTAssertNil(self.patchIndexPathValueEmpty.unstructured);
  XCTAssertEqualObjects(self.textAttributesValue.unstructured, (@[ @{
                          @"characterSpacing" : @-10000,
                          @"font" : @"FontName",
                          @"fontSize" : @14,
                          @"lineHeight" : @0,
                          @"paragraphSpacing" : @0,
                          @"range" : @ {@"length" : @2, @"location" : @0}
                        } ]));
  XCTAssertEqualObjects(self.textAttributesValueEmpty.unstructured, [NSNull null]);
  XCTAssertNil(self.dimensionValue.unstructured);
  XCTAssertNil(self.dimensionValueWholes.unstructured);
  XCTAssertNil(self.dimensionValueEmpty.unstructured);
  XCTAssertNil(self.dimensionVec2Value.unstructured);
  XCTAssertNil(self.dimensionVec2ValueWholes.unstructured);
  XCTAssertNil(self.dimensionVec2ValueEmpty.unstructured);
  XCTAssertNil(self.spacingValue.unstructured);
  XCTAssertNil(self.spacingValueWholes.unstructured);
  XCTAssertNil(self.spacingValueEmpty.unstructured);
  XCTAssertNil(self.spacingVec2Value.unstructured);
  XCTAssertNil(self.spacingVec2ValueWholes.unstructured);
  XCTAssertNil(self.spacingVec2ValueEmpty.unstructured);
  XCTAssertEqualObjects(self.unstructuredValueDictionary.unstructured, (@{@"key" : @"value"}));
  XCTAssertEqualObjects(self.unstructuredValueDictionaryEmpty.unstructured, @{});
  XCTAssertEqualObjects(self.unstructuredValueDictionaryXYZW.unstructured,
                        (@{@"X" : @0.1, @"Y" : @0.2, @"Z" : @0.3, @"W" : @(0.4)}));
  XCTAssertEqualObjects(self.unstructuredValueDictionaryXYZWWholes.unstructured,
                        (@{@"X" : @1.0, @"Y" : @2.0, @"Z" : @3.0, @"W" : @(4.0)}));
  XCTAssertEqualObjects(self.unstructuredValueArray.unstructured, (@[ @"apple", @"banana", @"carrot" ]));
  XCTAssertEqualObjects(self.unstructuredValueArrayEmpty.unstructured, @[]);
  XCTAssertEqualObjects(self.unstructuredValueArrayNumbers.unstructured, (@[ @(0.1), @(0.2), @(0.3), @(0.4) ]));
  XCTAssertEqualObjects(self.unstructuredValueArrayNumbersWholes.unstructured, (@[ @(1.0), @(2.0), @(3.0), @(4.0) ]));
  XCTAssertEqualObjects(self.unstructuredValueNumberFloat.unstructured, @0.1);
  XCTAssertEqualObjects(self.unstructuredValueNumberFloatWholes.unstructured, @1.0);
  XCTAssertEqualObjects(self.unstructuredValueNumberInteger.unstructured, @1);
  XCTAssertEqualObjects(self.unstructuredValueNumberEmpty.unstructured, @0);
  XCTAssertEqualObjects(self.unstructuredValueString.unstructured, @"test");
  XCTAssertEqualObjects(self.unstructuredValueStringFloat.unstructured, @"0.1");
  XCTAssertEqualObjects(self.unstructuredValueStringFloatWholes.unstructured, @"1.0");
  XCTAssertEqualObjects(self.unstructuredValueStringInteger.unstructured, @"1");
  XCTAssertEqualObjects(self.unstructuredValueStringEmpty.unstructured, @"");
  XCTAssertNil(self.unstructuredValueNull.unstructured);
}

- (void)test_colorValue
{
  // NOTE: RGBA are meant to be [0.,1.] but we sometimes pass values greater than 1. for consistency with underlying API.
  NSColor *const colorZeros = [NSColor colorWithDeviceRed:0.0 green:0.0 blue:0.0 alpha:0.0];
  NSColor *const colorFilledUp = [NSColor colorWithDeviceRed:0.1 green:0.1 blue:0.1 alpha:0.1];
  NSColor *const colorFilledUpWholes = [NSColor colorWithDeviceRed:1.0 green:1.0 blue:1.0 alpha:1.0];
  NSColor *const colorFilledUpWholesTransparent = [NSColor colorWithDeviceRed:1.0 green:1.0 blue:1.0 alpha:0.0];
  NSColor *const colorFilledDownTwo = [NSColor colorWithDeviceRed:0.1 green:0.2 blue:0.0 alpha:0.0];
  NSColor *const colorFilledDownTwoWholes = [NSColor colorWithDeviceRed:1.0 green:2.0 blue:0.0 alpha:0.0];
  NSColor *const colorFilled = [NSColor colorWithDeviceRed:0.1 green:0.2 blue:0.3 alpha:0.4];
  NSColor *const colorFilledWholes = [NSColor colorWithDeviceRed:1.0 green:2.0 blue:3.0 alpha:4.0];

  XCTAssertEqualObjects(self.floatValue.colorValue, colorFilledUp);
  XCTAssertEqualObjects(self.floatValueWholes.colorValue, colorFilledUpWholes);
  XCTAssertEqualObjects(self.floatValueEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.floatVec2Value.colorValue, colorFilledDownTwo);
  XCTAssertEqualObjects(self.floatVec2ValueWholes.colorValue, colorFilledDownTwoWholes);
  XCTAssertEqualObjects(self.floatVec2ValueEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.floatVec3Value.colorValue, [NSColor colorWithDeviceRed:0.1 green:0.2 blue:0.3 alpha:0.0]);
  XCTAssertEqualObjects(self.floatVec3ValueWholes.colorValue,
                        [NSColor colorWithDeviceRed:1.0 green:2.0 blue:3.0 alpha:0.0]);
  XCTAssertEqualObjects(self.floatVec3ValueEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.floatVec4Value.colorValue, colorFilled);
  XCTAssertEqualObjects(self.floatVec4ValueWholes.colorValue, colorFilledWholes);
  XCTAssertEqualObjects(self.floatVec4ValueEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.integerValue.colorValue, colorFilledUpWholes);
  XCTAssertEqualObjects(self.integerValueEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.boolValueTrue.colorValue, colorFilledUpWholes);
  XCTAssertEqualObjects(self.boolValueFalse.colorValue, colorZeros);
  XCTAssertEqualObjects(self.imageValue.colorValue, colorZeros);
  XCTAssertEqualObjects(self.imageValueEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.videoValue.colorValue, colorZeros);
  XCTAssertEqualObjects(self.videoValueEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.soundValue.colorValue, colorZeros);
  XCTAssertEqualObjects(self.soundValueEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.dataFileValue.colorValue, colorZeros);
  XCTAssertEqualObjects(self.dataFileValueEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.scriptValue.colorValue, colorZeros);
  XCTAssertEqualObjects(self.scriptValueEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.keyframeValue.colorValue, colorZeros);
  XCTAssertEqualObjects(self.keyframeValueEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.photoLibraryAssetValue.colorValue, colorZeros);
  XCTAssertEqualObjects(self.photoLibraryAssetValueEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.sparkEffectValue.colorValue, colorZeros);
  XCTAssertEqualObjects(self.sparkEffectValueEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.lottieAnimationValue.colorValue, colorZeros);
  XCTAssertEqualObjects(self.lottieAnimationValueEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.stringValue.colorValue, colorFilledWholes);
  XCTAssertEqualObjects(self.stringValueEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.stringValueNumberZero.colorValue, colorZeros);
  XCTAssertEqualObjects(self.stringValueNumberOne.colorValue, colorFilledUpWholes);
  XCTAssertEqualObjects(self.stringValueTenPercent.colorValue, colorFilledUp);
  XCTAssertEqualObjects(self.stringValuePercentSignOnly.colorValue, colorFilledUpWholes);
  XCTAssertEqualObjects(self.pathValue.colorValue, colorZeros);
  XCTAssertEqualObjects(self.pathValueEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.patchIndexPathValue.colorValue, colorZeros);
  XCTAssertEqualObjects(self.patchIndexPathValueWithChild.colorValue, colorZeros);
  XCTAssertEqualObjects(self.patchIndexPathValueEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.textAttributesValue.colorValue, colorZeros);
  XCTAssertEqualObjects(self.textAttributesValueEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.dimensionValue.colorValue, colorFilledUp);
  XCTAssertEqualObjects(self.dimensionValueWholes.colorValue, colorFilledUpWholes);
  XCTAssertEqualObjects(self.dimensionValueEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.dimensionVec2Value.colorValue, colorFilledDownTwo);
  XCTAssertEqualObjects(self.dimensionVec2ValueWholes.colorValue, colorFilledDownTwoWholes);
  XCTAssertEqualObjects(self.dimensionVec2ValueEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.spacingValue.colorValue, colorFilledUp);
  XCTAssertEqualObjects(self.spacingValueWholes.colorValue, colorFilledUpWholes);
  XCTAssertEqualObjects(self.spacingValueEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.spacingVec2Value.colorValue, colorFilledDownTwo);
  XCTAssertEqualObjects(self.spacingVec2ValueWholes.colorValue, colorFilledDownTwoWholes);
  XCTAssertEqualObjects(self.spacingVec2ValueEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.unstructuredValueDictionary.colorValue, colorZeros);
  XCTAssertEqualObjects(self.unstructuredValueDictionaryEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.unstructuredValueDictionaryXYZW.colorValue, colorFilled);
  XCTAssertEqualObjects(self.unstructuredValueDictionaryXYZWWholes.colorValue, colorFilledWholes);
  XCTAssertEqualObjects(self.unstructuredValueArray.colorValue, colorFilledUpWholesTransparent);
  XCTAssertEqualObjects(self.unstructuredValueArrayEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.unstructuredValueArrayNumbers.colorValue, colorFilled);
  XCTAssertEqualObjects(self.unstructuredValueArrayNumbersWholes.colorValue, colorFilledWholes);
  XCTAssertEqualObjects(self.unstructuredValueNumberFloat.colorValue, colorFilledUp);
  XCTAssertEqualObjects(self.unstructuredValueNumberFloatWholes.colorValue, colorFilledWholes);
  XCTAssertEqualObjects(self.unstructuredValueNumberInteger.colorValue, colorFilledWholes);
  XCTAssertEqualObjects(self.unstructuredValueNumberEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.unstructuredValueString.colorValue, colorFilledWholes);
  XCTAssertEqualObjects(self.unstructuredValueStringFloat.colorValue, colorFilledUp);
  XCTAssertEqualObjects(self.unstructuredValueStringFloatWholes.colorValue, colorFilledWholes);
  XCTAssertEqualObjects(self.unstructuredValueStringInteger.colorValue, colorFilledUpWholes);
  XCTAssertEqualObjects(self.unstructuredValueStringEmpty.colorValue, colorZeros);
  XCTAssertEqualObjects(self.unstructuredValueNull.colorValue, colorZeros);
}


#pragma mark - Source Port ID

- (void)test_withSourcePortID
{
  const DEIdentifier sourcePortIDA = 123456789;
  const DEIdentifier sourcePortIDB = 987654321;

  for (DEValue *originalValue in self.allTestValues) {
    // Check original value
    DEValue *previousValue = originalValue;
    XCTAssertEqual(previousValue.sourcePortID, 0, @"Previus value should have no source port set initially.");

    // Update with source port id
    DEValue *updatedValue = [previousValue valueWithSourcePortID:sourcePortIDA];
    XCTAssertEqual(updatedValue.sourcePortID, sourcePortIDA, @"Updated value should have source port identifier set.");
    XCTAssertEqualObjects(updatedValue,
                          previousValue,
                          @"Updated value should be considered equal to previous value as source port not checked.");
    XCTAssertNotEqual(updatedValue,
                      previousValue,
                      @"Updated value should not be the same object as previous value as source port changed.");
    previousValue = updatedValue;

    // Update with same source port id
    updatedValue = [previousValue valueWithSourcePortID:sourcePortIDA];
    XCTAssertEqual(updatedValue.sourcePortID, sourcePortIDA, @"Updated value should have source port identifier set.");
    XCTAssertEqualObjects(updatedValue,
                          previousValue,
                          @"Updated value should be considered equal to previous value as source port not checked.");
    XCTAssertEqual(updatedValue,
                   previousValue,
                   @"Updated value should be the same object as previous value as source port not changed.");
    previousValue = updatedValue;

    // Update with another source port id
    updatedValue = [previousValue valueWithSourcePortID:sourcePortIDB];
    XCTAssertEqual(updatedValue.sourcePortID, sourcePortIDB, @"Updated value should have source port identifier set.");
    XCTAssertEqualObjects(updatedValue,
                          previousValue,
                          @"Updated value should be considered equal to previous value as source port not checked.");
    XCTAssertNotEqual(updatedValue,
                      previousValue,
                      @"Updated value should not be the same object as previous value as source port changed.");
    previousValue = updatedValue;
  }
}

#pragma mark - Wire

- (void)test_fromWireValue
{
  using diamond::engine::Value;

  // Confirm no source port id when none set
  {
    const Value wireValue = Value(0.1);
    DEValue *const value = [DEValue valueWithWireValue:wireValue];
    XCTAssertEqual(value.sourcePortID, 0);
  }

  // Confirm custom source port id when set
  {
    const DEIdentifier customSourcePortID = 12345;
    Value wireValue = Value(0.1);
    wireValue.setSourcePortIDIfNotSet(customSourcePortID);
    DEValue *const value = [DEValue valueWithWireValue:wireValue];
    XCTAssertEqual(value.sourcePortID, customSourcePortID);
  }
}

- (void)test_toWireValue
{
  using diamond::engine::Value;

  // Confirm no source port id when none set
  {
    DEValue *const value = [DEValue valueWithFloat:0.1];
    const Value wireValue = value.wireValue;
    XCTAssertEqual(wireValue.sourcePortID(), 0);
  }

  // Confirm custom source port id when set
  {
    const DEIdentifier customSourcePortID = 12345;
    DEValue *value = [[DEValue valueWithFloat:0.1] valueWithSourcePortID:customSourcePortID];
    const Value wireValue = value.wireValue;
    XCTAssertEqual(wireValue.sourcePortID(), customSourcePortID);
  }
}

#pragma mark - Test Value Methods

- (DEValue *)floatValue
{
  return [DEValue valueWithFloat:0.1];
}

- (DEValue *)floatValueWholes
{
  return [DEValue valueWithFloat:1.0];
}

- (DEValue *)floatValueEmpty
{
  return [DEValue valueWithFloat:0.0];
}

- (DEValue *)floatVec2Value
{
  return [DEValue valueWithFloatVec2:{0.1, 0.2}];
}

- (DEValue *)floatVec2ValueWholes
{
  return [DEValue valueWithFloatVec2:{1.0, 2.0}];
}

- (DEValue *)floatVec2ValueEmpty
{
  return [DEValue valueWithFloatVec2:{0.0, 0.0}];
}

- (DEValue *)floatVec3Value
{
  return [DEValue valueWithFloatVec3:{0.1, 0.2, 0.3}];
}

- (DEValue *)floatVec3ValueWholes
{
  return [DEValue valueWithFloatVec3:{1.0, 2.0, 3.0}];
}

- (DEValue *)floatVec3ValueEmpty
{
  return [DEValue valueWithFloatVec3:{0.0, 0.0, 0.0}];
}

- (DEValue *)floatVec4Value
{
  return [DEValue valueWithFloatVec4:{0.1, 0.2, 0.3, 0.4}];
}

- (DEValue *)floatVec4ValueWholes
{
  return [DEValue valueWithFloatVec4:{1.0, 2.0, 3.0, 4.0}];
}

- (DEValue *)floatVec4ValueEmpty
{
  return [DEValue valueWithFloatVec4:{0.0, 0.0, 0.0, 0.0}];
}

- (DEValue *)integerValue
{
  return [DEValue valueWithInteger:1];
}

- (DEValue *)integerValueEmpty
{
  return [DEValue valueWithInteger:0];
}

- (DEValue *)boolValueTrue
{
  return [DEValue valueWithBool:YES];
}

- (DEValue *)boolValueFalse
{
  return [DEValue valueWithBool:NO];
}

- (DEValue *)imageValue
{
  return [DEValue valueWithImage:kValidID];
}

- (DEValue *)imageValueEmpty
{
  return [DEValue valueWithImage:0];
}

- (DEValue *)videoValue
{
  return [DEValue valueWithVideo:kValidID];
}

- (DEValue *)videoValueEmpty
{
  return [DEValue valueWithVideo:0];
}

- (DEValue *)soundValue
{
  return [DEValue valueWithSound:kValidID];
}

- (DEValue *)soundValueEmpty
{
  return [DEValue valueWithSound:0];
}

- (DEValue *)dataFileValue
{
  return [DEValue valueWithDataFileForOpaque:kValidID];
}

- (DEValue *)dataFileValueEmpty
{
  return [DEValue valueWithDataFileForOpaque:0];
}

- (DEValue *)scriptValue
{
  return [DEValue valueWithScriptForOpaque:kValidID];
}

- (DEValue *)scriptValueEmpty
{
  return [DEValue valueWithScriptForOpaque:0];
}

- (DEValue *)keyframeValue
{
  return [DEValue valueWithKeyframes:kValidID];
}

- (DEValue *)keyframeValueEmpty
{
  return [DEValue valueWithKeyframes:0];
}

- (DEValue *)photoLibraryAssetValue
{
  return [DEValue valueWithPhotoLibraryAsset:kValidID];
}

- (DEValue *)photoLibraryAssetValueEmpty
{
  return [DEValue valueWithPhotoLibraryAsset:0];
}

- (DEValue *)sparkEffectValue
{
  return [DEValue valueWithSparkEffect:kValidID];
}

- (DEValue *)sparkEffectValueEmpty
{
  return [DEValue valueWithSparkEffect:0];
}

- (DEValue *)lottieAnimationValue
{
  return [DEValue valueWithLottieAnimation:kValidID];
}

- (DEValue *)lottieAnimationValueEmpty
{
  return [DEValue valueWithLottieAnimation:0];
}

- (DEValue *)stringValue
{
  return [DEValue valueWithString:@"test"];
}

- (DEValue *)stringValueEmpty
{
  return [DEValue valueWithString:@""];
}

- (DEValue *)stringValueNumberZero
{
  return [DEValue valueWithString:@"0"];
}

- (DEValue *)stringValueNumberOne
{
  return [DEValue valueWithString:@"1"];
}

- (DEValue *)stringValueTenPercent
{
  return [DEValue valueWithString:@"10%"];
}

- (DEValue *)stringValuePercentSignOnly
{
  return [DEValue valueWithString:@"%"];
}

- (DEValue *)pathValue
{
  auto path = diamond::engine::Path {};
  path.elements.push_back({.instruction = diamond::engine::PathInstruction::Close});
  DEPathModel *pathModel = [DEPathModel modelWithEnginePath:path];
  return [DEValue valueWithPath:pathModel];
}

- (DEValue *)pathValueEmpty
{
  const auto path = diamond::engine::Path {};
  DEPathModel *pathModel = [DEPathModel modelWithEnginePath:path];
  return [DEValue valueWithPath:pathModel];
}

- (DEValue *)patchIndexPathValue
{
  const auto patchIndexPath = diamond::engine::PatchIndexPath(kValidID, 1);
  DEPatchIndexPathModel *patchIndexPathModel = [DEPatchIndexPathModel modelWithEnginePatchIndexPath:patchIndexPath];
  return [DEValue valueWithPatchIndexPath:patchIndexPathModel];
}

- (DEValue *)patchIndexPathValueWithChild
{
  const auto patchIndexPath = diamond::engine::PatchIndexPath(kValidID, 1).child(kValidChildID, 1);
  DEPatchIndexPathModel *patchIndexPathModel = [DEPatchIndexPathModel modelWithEnginePatchIndexPath:patchIndexPath];
  return [DEValue valueWithPatchIndexPath:patchIndexPathModel];
}

- (DEValue *)patchIndexPathValueEmpty
{
  const auto &patchIndexPath = diamond::engine::emptyPatchIndexPath();
  DEPatchIndexPathModel *patchIndexPathModel = [DEPatchIndexPathModel modelWithEnginePatchIndexPath:patchIndexPath];
  return [DEValue valueWithPatchIndexPath:patchIndexPathModel];
}

- (DEValue *)textAttributesValue
{
  const auto textAttributes = diamond::engine::TextAttributes {
    .length = 2,
    .attributes =
      {
        diamond::engine::TextAttribute {
          .range = diamond::Range(0, 2),
          .fontName = "FontName",
        },
      },
  };
  DETextAttributesModel *textAttributesModel = [DETextAttributesModel modelWithEngineTextAttributes:textAttributes];
  return [DEValue valueWithTextAttributes:textAttributesModel];
}

- (DEValue *)textAttributesValueEmpty
{
  const auto textAttributes = diamond::engine::TextAttributes {};
  DETextAttributesModel *textAttributesModel = [DETextAttributesModel modelWithEngineTextAttributes:textAttributes];
  return [DEValue valueWithTextAttributes:textAttributesModel];
}

- (DEValue *)dimensionValue
{
  const auto dimension = diamond::engine::DimensionMake(0.1);
  return [DEValue valueWithDimension:dimension];
}

- (DEValue *)dimensionValueWholes
{
  const auto dimension = diamond::engine::DimensionMake(1.0);
  return [DEValue valueWithDimension:dimension];
}

- (DEValue *)dimensionValueEmpty
{
  const auto dimension = diamond::engine::Dimension();
  return [DEValue valueWithDimension:dimension];
}

- (DEValue *)dimensionVec2Value
{
  const auto dimensionX = diamond::engine::DimensionMake(0.1);
  const auto dimensionY = diamond::engine::DimensionMake(0.2);
  const auto dimensionVec2 = diamond::engine::DimensionVec2(dimensionX, dimensionY);
  return [DEValue valueWithDimensionVec2:dimensionVec2];
}

- (DEValue *)dimensionVec2ValueWholes
{
  const auto dimensionX = diamond::engine::DimensionMake(1.0);
  const auto dimensionY = diamond::engine::DimensionMake(2.0);
  const auto dimensionVec2 = diamond::engine::DimensionVec2(dimensionX, dimensionY);
  return [DEValue valueWithDimensionVec2:dimensionVec2];
}

- (DEValue *)dimensionVec2ValueEmpty
{
  const auto dimension = diamond::engine::Dimension();
  const auto dimensionVec2 = diamond::engine::DimensionVec2(dimension, dimension);
  return [DEValue valueWithDimensionVec2:dimensionVec2];
}

- (DEValue *)spacingValue
{
  const auto spacing = diamond::engine::SpacingMake(0.1);
  return [DEValue valueWithSpacing:spacing];
}

- (DEValue *)spacingValueWholes
{
  const auto spacing = diamond::engine::SpacingMake(1.0);
  return [DEValue valueWithSpacing:spacing];
}

- (DEValue *)spacingValueEmpty
{
  const auto spacing = diamond::engine::Spacing();
  return [DEValue valueWithSpacing:spacing];
}

- (DEValue *)spacingVec2Value
{
  const auto spacingX = diamond::engine::SpacingMake(0.1);
  const auto spacingY = diamond::engine::SpacingMake(0.2);
  const auto spacingVec2 = diamond::engine::SpacingVec2(spacingX, spacingY);
  return [DEValue valueWithSpacingVec2:spacingVec2];
}

- (DEValue *)spacingVec2ValueWholes
{
  const auto spacingX = diamond::engine::SpacingMake(1.0);
  const auto spacingY = diamond::engine::SpacingMake(2.0);
  const auto spacingVec2 = diamond::engine::SpacingVec2(spacingX, spacingY);
  return [DEValue valueWithSpacingVec2:spacingVec2];
}

- (DEValue *)spacingVec2ValueEmpty
{
  const auto spacing = diamond::engine::Spacing();
  const auto spacingVec2 = diamond::engine::SpacingVec2(spacing, spacing);
  return [DEValue valueWithSpacingVec2:spacingVec2];
}

- (DEValue *)unstructuredValueDictionary
{
  return [DEValue valueWithUnstructured:@{@"key" : @"value"}];
}

- (DEValue *)unstructuredValueDictionaryEmpty
{
  return [DEValue valueWithUnstructured:@{}];
}

- (DEValue *)unstructuredValueDictionaryXYZW
{
  return [DEValue valueWithUnstructured:@{
    @"X" : @0.1,
    @"Y" : @0.2,
    @"Z" : @0.3,
    @"W" : @0.4,
  }];
}

- (DEValue *)unstructuredValueDictionaryXYZWWholes
{
  return [DEValue valueWithUnstructured:@{
    @"X" : @1.0,
    @"Y" : @2.0,
    @"Z" : @3.0,
    @"W" : @4.0,
  }];
}

- (DEValue *)unstructuredValueArray
{
  return [DEValue valueWithUnstructured:@[ @"apple", @"banana", @"carrot" ]];
}

- (DEValue *)unstructuredValueArrayEmpty
{
  return [DEValue valueWithUnstructured:@[]];
}

- (DEValue *)unstructuredValueArrayNumbers
{
  return [DEValue valueWithUnstructured:@[ @0.1, @0.2, @0.3, @0.4 ]];
}

- (DEValue *)unstructuredValueArrayNumbersWholes
{
  return [DEValue valueWithUnstructured:@[ @1.0, @2.0, @3.0, @4.0 ]];
}

- (DEValue *)unstructuredValueNumberFloat
{
  return [DEValue valueWithUnstructured:@.1];
}

- (DEValue *)unstructuredValueNumberFloatWholes
{
  return [DEValue valueWithUnstructured:@1.0];
}

- (DEValue *)unstructuredValueNumberInteger
{
  return [DEValue valueWithUnstructured:@1];
}

- (DEValue *)unstructuredValueNumberEmpty
{
  return [DEValue valueWithUnstructured:@0];
}

- (DEValue *)unstructuredValueString
{
  return [DEValue valueWithUnstructured:@"test"];
}

- (DEValue *)unstructuredValueStringFloat
{
  return [DEValue valueWithUnstructured:@"0.1"];
}

- (DEValue *)unstructuredValueStringFloatWholes
{
  return [DEValue valueWithUnstructured:@"1.0"];
}

- (DEValue *)unstructuredValueStringInteger
{
  return [DEValue valueWithUnstructured:@"1"];
}

- (DEValue *)unstructuredValueStringEmpty
{
  return [DEValue valueWithUnstructured:@""];
}

- (DEValue *)unstructuredValueNull
{
  return [DEValue valueWithUnstructured:nil];
}

- (NSArray<DEValue *> *)allTestValues
{
  return @[
    self.floatValue,
    self.floatValueWholes,
    self.floatValueEmpty,
    self.floatVec2Value,
    self.floatVec2ValueWholes,
    self.floatVec2ValueEmpty,
    self.floatVec3Value,
    self.floatVec3ValueWholes,
    self.floatVec3ValueEmpty,
    self.floatVec4Value,
    self.floatVec4ValueWholes,
    self.floatVec4ValueEmpty,
    self.integerValue,
    self.integerValueEmpty,
    self.boolValueTrue,
    self.boolValueFalse,
    self.imageValue,
    self.imageValueEmpty,
    self.videoValue,
    self.videoValueEmpty,
    self.soundValue,
    self.soundValueEmpty,
    self.dataFileValue,
    self.dataFileValueEmpty,
    self.scriptValue,
    self.scriptValueEmpty,
    self.keyframeValue,
    self.keyframeValueEmpty,
    self.photoLibraryAssetValue,
    self.photoLibraryAssetValueEmpty,
    self.sparkEffectValue,
    self.sparkEffectValueEmpty,
    self.lottieAnimationValue,
    self.lottieAnimationValueEmpty,
    self.stringValue,
    self.stringValueEmpty,
    self.stringValueNumberZero,
    self.stringValueNumberOne,
    self.stringValueTenPercent,
    self.pathValue,
    self.pathValueEmpty,
    self.patchIndexPathValue,
    self.patchIndexPathValueWithChild,
    self.patchIndexPathValueEmpty,
    self.textAttributesValue,
    self.textAttributesValueEmpty,
    self.dimensionValue,
    self.dimensionValueWholes,
    self.dimensionValueEmpty,
    self.dimensionVec2Value,
    self.dimensionVec2ValueWholes,
    self.dimensionVec2ValueEmpty,
    self.spacingValue,
    self.spacingValueWholes,
    self.spacingValueEmpty,
    self.spacingVec2Value,
    self.spacingVec2ValueWholes,
    self.spacingVec2ValueEmpty,
    self.unstructuredValueDictionary,
    self.unstructuredValueDictionaryEmpty,
    self.unstructuredValueDictionaryXYZW,
    self.unstructuredValueDictionaryXYZWWholes,
    self.unstructuredValueArray,
    self.unstructuredValueArrayEmpty,
    self.unstructuredValueArrayNumbers,
    self.unstructuredValueArrayNumbersWholes,
    self.unstructuredValueNumberFloat,
    self.unstructuredValueNumberFloatWholes,
    self.unstructuredValueNumberInteger,
    self.unstructuredValueNumberEmpty,
    self.unstructuredValueString,
    self.unstructuredValueStringFloat,
    self.unstructuredValueStringFloatWholes,
    self.unstructuredValueStringInteger,
    self.unstructuredValueStringEmpty,
    self.unstructuredValueNull,
  ];
}

@end
